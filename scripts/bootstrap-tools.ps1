# Fetches pinned, git-ignored CLI tools into tools/bin.
# Usage: powershell -ExecutionPolicy Bypass -File scripts/bootstrap-tools.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $root 'tools\bin'
$cache = Join-Path $root 'tools\cache'
New-Item -ItemType Directory -Force -Path $bin, $cache | Out-Null

$tools = @(
    @{
        Name = 'rojo'
        Version = '7.8.1'
        Url = 'https://github.com/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-windows-x86_64.zip'
        Exe = 'rojo.exe'
    },
    @{
        Name = 'lune'
        Version = '0.11.2'
        Url = 'https://github.com/lune-org/lune/releases/download/v0.11.2/lune-0.11.2-windows-x86_64.zip'
        Exe = 'lune.exe'
    }
)

foreach ($t in $tools) {
    $dest = Join-Path $bin $t.Exe
    if (Test-Path -LiteralPath $dest) {
        Write-Host "[ok] $($t.Name) already present at $dest"
        continue
    }
    $zip = Join-Path $cache "$($t.Name)-$($t.Version).zip"
    if (-not (Test-Path -LiteralPath $zip)) {
        Write-Host "[get] $($t.Name) $($t.Version) <- $($t.Url)"
        Invoke-WebRequest -Uri $t.Url -OutFile $zip -UseBasicParsing
    }
    $extract = Join-Path $cache "$($t.Name)-$($t.Version)"
    if (Test-Path -LiteralPath $extract) { Remove-Item -LiteralPath $extract -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force
    $found = Get-ChildItem -LiteralPath $extract -Recurse -Filter $t.Exe | Select-Object -First 1
    if (-not $found) { throw "Could not find $($t.Exe) inside $zip" }
    Copy-Item -LiteralPath $found.FullName -Destination $dest -Force
    Write-Host "[ok] installed $dest"
}

& (Join-Path $bin 'rojo.exe') --version
& (Join-Path $bin 'lune.exe') --version
