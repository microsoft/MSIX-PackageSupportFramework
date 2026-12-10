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

        $msxslOutput = & $msxsl $xmlFile $xsl -o $actualFile 2>&1 | Out-String

        if (Test-Path $expectedErrorFile)
        {
            $expectedError = (Get-Content $expectedErrorFile -Raw).Trim()
            if ($LASTEXITCODE -eq 0) { throw "expected the conversion to fail with: $expectedError" }
            if (-not $msxslOutput.Contains($expectedError)) { throw "expected error: $expectedError`n  actual output: $($msxslOutput.Trim())" }
            Write-Host "PASS  $name"
            continue
        }

        if ($LASTEXITCODE -ne 0) { throw "msxsl.exe exited with $LASTEXITCODE`n  $($msxslOutput.Trim())" }

        try
        {
            $actual = Get-CanonicalJson (Get-Content $actualFile -Raw)
        }
        catch
        {
            throw "output is not valid JSON: $($_.Exception.Message)`n$(Get-Content $actualFile -Raw)"
        }
        $expected = Get-CanonicalJson (Get-Content $expectedFile -Raw)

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
