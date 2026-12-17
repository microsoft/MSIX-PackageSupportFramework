<#
.SYNOPSIS
    Regression test for Format.xsl.

.DESCRIPTION
    Converts xml files with msxsl.exe and Format.xsl and checks the result:
    - When a *.json file of the same name exists, the output must match it. The comparison is on
      the parsed JSON, so whitespace and key order don't matter but values and types do
      (true and "true" are different).
    - When a *.error.txt file of the same name exists, the conversion must fail with that message.

    By default this checks every case in the TestCases folder and every config xml/json pair under
    tests\scenarios. Pass -Path to check other xml files instead.

.OUTPUTS
    Exit code 0 when every case passes, 1 otherwise.
#>
param(
    [string[]]$Path
)

$ErrorActionPreference = 'Stop'

$converterDir = $PSScriptRoot
$msxsl = Join-Path $converterDir 'msxsl.exe'
$xsl = Join-Path $converterDir 'Format.xsl'

if (-not $Path)
{
    $Path = @(Get-ChildItem (Join-Path $converterDir 'TestCases') -Filter *.xml | ForEach-Object FullName)
    $Path += @(Get-ChildItem (Join-Path $converterDir '..\tests\scenarios') -Recurse -Filter config*.xml |
        Where-Object { Test-Path ([System.IO.Path]::ChangeExtension($_.FullName, '.json')) } |
        ForEach-Object FullName)
}

# Sort object keys recursively so that key order doesn't affect the comparison.
function ConvertTo-Canonical($value)
{
    if ($null -eq $value) { return $null }
    if ($value -is [System.Management.Automation.PSCustomObject])
    {
        $sorted = [ordered]@{}
        foreach ($name in ($value.PSObject.Properties.Name | Sort-Object))
        {
            $sorted[$name] = ConvertTo-Canonical $value.$name
        }
        return [pscustomobject]$sorted
    }
    if ($value -is [System.Collections.IEnumerable] -and $value -isnot [string])
    {
        return ,@($value | ForEach-Object { ConvertTo-Canonical $_ })
    }
    return $value
}

# Reads UTF-8 unless the file has a byte order mark, in both Windows PowerShell 5.1 and PowerShell 7.
# (Get-Content in 5.1 reads files without a byte order mark as ANSI.)
function Read-Text([string]$path)
{
    [System.IO.File]::ReadAllText($path)
}

function Get-CanonicalJson([string]$text)
{
    ConvertTo-Canonical ($text | ConvertFrom-Json) | ConvertTo-Json -Depth 100 -Compress
}

$failed = 0
foreach ($xmlFile in $Path)
{
    $name = $xmlFile
    $actualFile = Join-Path ([System.IO.Path]::GetTempPath()) ("psf-xml2json-" + [guid]::NewGuid() + '.json')

    try
    {
        $xmlFile = (Resolve-Path $xmlFile).Path
        $name = Resolve-Path $xmlFile -Relative
        $expectedFile = [System.IO.Path]::ChangeExtension($xmlFile, '.json')
        $expectedErrorFile = [System.IO.Path]::ChangeExtension($xmlFile, '.error.txt')

        # Windows PowerShell 5.1 turns a native command's stderr into error records, which would stop the
        # script here under $ErrorActionPreference = 'Stop', so collect them as plain text instead.
        $msxslOutput = & {
            $ErrorActionPreference = 'Continue'
            & $msxsl $xmlFile $xsl -o $actualFile 2>&1 | ForEach-Object { "$_" }
        } | Out-String

        if (Test-Path $expectedErrorFile)
        {
            $expectedError = (Read-Text $expectedErrorFile).Trim()
            if ($LASTEXITCODE -eq 0) { throw "expected the conversion to fail with: $expectedError" }
            if (-not $msxslOutput.Contains($expectedError)) { throw "expected error: $expectedError`n  actual output: $($msxslOutput.Trim())" }
            Write-Host "PASS  $name"
            continue
        }

        if ($LASTEXITCODE -ne 0) { throw "msxsl.exe exited with $LASTEXITCODE`n  $($msxslOutput.Trim())" }

        try
        {
            $actual = Get-CanonicalJson (Read-Text $actualFile)
        }
        catch
        {
            throw "output is not valid JSON: $($_.Exception.Message)`n$(Read-Text $actualFile)"
        }
        $expected = Get-CanonicalJson (Read-Text $expectedFile)

        if ($actual -ceq $expected)
        {
            Write-Host "PASS  $name"
        }
        else
        {
            $failed++
            Write-Host "FAIL  $name" -ForegroundColor Red
            Write-Host "  expected: $expected"
            Write-Host "  actual:   $actual"
        }
    }
    catch
    {
        $failed++
        Write-Host "FAIL  $name" -ForegroundColor Red
        Write-Host "  $($_.Exception.Message)"
    }
    finally
    {
        Remove-Item $actualFile -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "$($Path.Count - $failed) of $($Path.Count) passed"
exit [int]($failed -ne 0)
