param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
Assert-WuWaClosed

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - One-Click Uninstall & Clean Restore" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$filesToRemove = @(
    "dxgi.dll",
    "winmm.dll",
    "version.dll",
    "d3d12.dll",
    "renodx-dlss5.addon64",
    "renodx-dlss.addon64",
    "nvngx_dlssnr.dll",
    "nvngx.dll_dlssnr.dll",
    "ReShade.ini",
    "ReShade.log",
    "OptiScaler.ini",
    "OptiScaler.log"
)

foreach ($f in $filesToRemove) {
    $p = Join-Path $targetDir $f
    if (Test-Path $p) {
        Remove-Item -Path $p -Force
        Write-Host "[Removed] $f" -ForegroundColor Green
    }
}

Get-ChildItem -Path $targetDir -Filter "dlss5-lab-overlay*.addon64" -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item -Path $_.FullName -Force
    Write-Host "[Removed] $($_.Name)" -ForegroundColor Green
}

foreach ($dirName in @("MFG-Unlocker", "OptiScaler")) {
    $d = Join-Path $targetDir $dirName
    if (Test-Path $d) {
        Remove-Item -Path $d -Recurse -Force
        Write-Host "[Removed] $dirName\ folder" -ForegroundColor Green
    }
}

$gameRoot = Split-Path (Split-Path (Split-Path $targetDir -Parent) -Parent) -Parent
$backupDir = Join-Path $gameRoot "_DLSS5_Backup"
if (Test-Path $backupDir) {
    Remove-Item -Path $backupDir -Recurse -Force
    Write-Host "[Removed] _DLSS5_Backup\ folder" -ForegroundColor Green
}

Write-Host ""
Write-Host "[DONE] Wuthering Waves restored to 100% stock state!" -ForegroundColor Green
