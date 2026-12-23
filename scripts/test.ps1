# Runs syntax checks and all Lune automated tests.
# Usage: powershell -ExecutionPolicy Bypass -File scripts/test.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$lune = Join-Path $root 'tools\bin\lune.exe'
if (-not (Test-Path -LiteralPath $lune)) {
    & (Join-Path $PSScriptRoot 'bootstrap-tools.ps1')
}
Push-Location $root
try {
    & $lune run tests/run
    if ($LASTEXITCODE -ne 0) { throw "Lune tests failed with exit code $LASTEXITCODE" }
} finally {
    Pop-Location
}
