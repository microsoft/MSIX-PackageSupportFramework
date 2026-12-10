<#
.SYNOPSIS
    Regression test for Format.xsl.

.DESCRIPTION
    Converts every *.xml file in the TestCases folder with msxsl.exe and Format.xsl, then
    compares the result with the *.json file of the same name. The comparison is on the
    parsed JSON, so whitespace and key order don't matter but values and types do
    (true and "true" are different).

    Pass -Path to check other xml/json pairs instead, for example the scenario configs:
        .\Test-XmlToJson.ps1 -Path ..\tests\scenarios\FileSystemTest\config.xml

.OUTPUTS
    Exit code 0 when every case matches, 1 otherwise.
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
    $Path = Get-ChildItem (Join-Path $converterDir 'TestCases') -Filter *.xml | ForEach-Object FullName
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
    $xmlFile = (Resolve-Path $xmlFile).Path
    $expectedFile = [System.IO.Path]::ChangeExtension($xmlFile, '.json')
    $name = Split-Path $xmlFile -Leaf
    $actualFile = Join-Path ([System.IO.Path]::GetTempPath()) ("psf-xml2json-" + [guid]::NewGuid() + '.json')

    try
    {
        & $msxsl $xmlFile $xsl -o $actualFile
        if ($LASTEXITCODE -ne 0) { throw "msxsl.exe exited with $LASTEXITCODE" }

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
