param(
    [string]$GameDir = "",
    [string]$ArchivePath = ""
)

# Legacy / Experimental OptiScaler Pre-SR + RTX 40 4x MFG installer.
# Kept for reference when testing 4x Multi-Frame Generation via ShyVortex/dlss-unlocked.
# For the verified launcher-safe DLSS 5 setup, use scripts\install.ps1 (1_Install.bat).

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
if ($ArchivePath) { $fwd += "-ArchivePath `"$ArchivePath`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$repoRoot = Split-Path $PSScriptRoot -Parent
$cacheDir = Join-Path $repoRoot ".cache"
$upstreamTag = "NR-v0.10.17"
$archiveName = "dlss-unlocked-standalone-$upstreamTag.zip"
$archiveUrl = "https://github.com/ShyVortex/dlss-unlocked/releases/download/$upstreamTag/$archiveName"

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
Assert-WuWaClosed

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - [Experimental] OptiScaler + 4x MFG" -ForegroundColor Cyan
Write-Host " Target: $targetDir" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$zipFile = $null
$searchPaths = @(
    $ArchivePath,
    (Join-Path $cacheDir $archiveName),
    (Join-Path "$env:USERPROFILE\Downloads" $archiveName),
    "D:\Downloads\$archiveName"
) | Where-Object { $_ -and (Test-Path $_) }

if ($searchPaths.Count -gt 0) {
    $zipFile = $searchPaths[0]
    Write-Host "[Cache] Using existing archive: $zipFile" -ForegroundColor Green
} else {
    New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
    $zipFile = Join-Path $cacheDir $archiveName
    Write-Host "[Download] Fetching $archiveName from ShyVortex/dlss-unlocked..." -ForegroundColor Cyan
    & curl.exe -fL --retry 3 --connect-timeout 20 -o $zipFile $archiveUrl
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zipFile)) {
        throw "Failed to download $archiveUrl"
    }
}

$extractDir = Join-Path $cacheDir "extracted-$upstreamTag"
if (Test-Path $extractDir) { Remove-Item -Path $extractDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
& tar.exe -xf $zipFile -C $extractDir

foreach ($f in @("dxgi.dll", "nvngx.dll_dlssnr.dll", "nvngx_dlssnr.dll")) {
    Copy-Item -Path (Join-Path $extractDir $f) -Destination (Join-Path $targetDir $f) -Force
}
Copy-Item -Path (Join-Path $repoRoot "config\OptiScaler.ini") -Destination (Join-Path $targetDir "OptiScaler.ini") -Force
robocopy (Join-Path $extractDir "OptiScaler") (Join-Path $targetDir "OptiScaler") /MIR /XD "sr" "rr" /NFL /NDL /NJH /NJS /NC /NS | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }
Remove-Item -Path $extractDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "[DONE] Experimental OptiScaler + 4x MFG installed." -ForegroundColor Green
