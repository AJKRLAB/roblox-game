# Builds the Roblox place from source using pinned Rojo.
# Usage: powershell -ExecutionPolicy Bypass -File scripts/build.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$rojo = Join-Path $root 'tools\bin\rojo.exe'
if (-not (Test-Path -LiteralPath $rojo)) {
    & (Join-Path $PSScriptRoot 'bootstrap-tools.ps1')
}
$project = Join-Path $root 'default.project.json'
$outDir = Join-Path $root 'build'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$out = Join-Path $outDir 'BALL_HUNT.rbxlx'
Push-Location $root
try {
    & $rojo build $project -o $out
    if ($LASTEXITCODE -ne 0) { throw "Rojo build failed with exit code $LASTEXITCODE" }
    $item = Get-Item -LiteralPath $out
    Write-Host "[build] $($item.FullName) ($($item.Length) bytes)"
} finally {
    Pop-Location
}
