param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
$running = Get-Process -Name "Client-Win64-Shipping", "Wuthering Waves" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[WARNING] Please close Wuthering Waves completely before uninstalling." -ForegroundColor Yellow
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - One-Click Uninstall & Clean Restore" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

foreach ($f in @("dxgi.dll", "winmm.dll", "version.dll", "OptiScaler.ini", "OptiScaler.log", "nvngx.dll_dlssnr.dll", "nvngx_dlssnr.dll")) {
    $p = Join-Path $targetDir $f
    if (Test-Path $p) {
        Remove-Item -Path $p -Force
        Write-Host "[Removed] $f" -ForegroundColor Green
    }
}

$optiDir = Join-Path $targetDir "OptiScaler"
if (Test-Path $optiDir) {
    Remove-Item -Path $optiDir -Recurse -Force
    Write-Host "[Removed] OptiScaler\ folder" -ForegroundColor Green
}

Write-Host ""
Write-Host "[DONE] Wuthering Waves restored to stock state!" -ForegroundColor Green
