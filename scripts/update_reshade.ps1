param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$repoRoot = Split-Path $PSScriptRoot -Parent
$cacheDir = Join-Path $repoRoot ".cache"
$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - Update ReShade to $script:ReShadeVersion Add-on" -ForegroundColor Cyan
Write-Host " Target: $targetDir" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

Assert-WuWaClosed

$dxgiPath = Join-Path $targetDir "dxgi.dll"
if (Test-Path $dxgiPath) {
    $curVer = (Get-Item $dxgiPath).VersionInfo.FileVersion
    Write-Host "[Info] Current dxgi.dll version: $curVer" -ForegroundColor Cyan
}

$reshadeDll = Get-VerifiedReShade691Dll -CacheDir $cacheDir
Copy-Item -Path $reshadeDll -Destination $dxgiPath -Force

$updated = Get-Item $dxgiPath
Write-Host ""
Write-Host "[DONE] Updated dxgi.dll -> ReShade $($updated.VersionInfo.FileVersion) ($($updated.Length) bytes)" -ForegroundColor Green
Write-Host "       renodx-dlss5.addon64, nvngx_dlssnr.dll, ReShade.ini, and overlays were preserved." -ForegroundColor Green
