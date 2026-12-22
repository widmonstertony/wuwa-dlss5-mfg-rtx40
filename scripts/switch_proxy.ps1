param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
Assert-WuWaClosed

$candidates = @("winmm.dll", "version.dll", "d3d12.dll")
$current = $null
foreach ($c in $candidates) {
    if (Test-Path (Join-Path $targetDir $c)) { $current = $c; break }
}

if (-not $current) {
    Write-Host "[ERROR] No MFG Unlocker proxy DLL found in $targetDir. Run 1_Install.bat first." -ForegroundColor Red
    exit 1
}

Write-Host "Current MFG Unlocker proxy DLL: $current (ReShade uses dxgi.dll)" -ForegroundColor Cyan
Write-Host "  1) winmm.dll    (Default - statically imported early via libScePad.dll)"
Write-Host "  2) version.dll  (Fallback - imported by ReShade & nvngx_dlssnr.dll)"
Write-Host "  3) d3d12.dll    (Fallback - directly imported by Client-Win64-Shipping.exe)"
$choice = Read-Host "Enter 1, 2, or 3"

$newName = switch ($choice) {
    "1" { "winmm.dll" }
    "2" { "version.dll" }
    "3" { "d3d12.dll" }
    default { Write-Host "Invalid selection, aborted." -ForegroundColor Yellow; exit 1 }
}

if ($newName -eq $current) {
    Write-Host "Already using $current." -ForegroundColor Green
    exit 0
}

Rename-Item -Path (Join-Path $targetDir $current) -NewName $newName -Force
Write-Host "[OK] Renamed MFG Unlocker proxy: $current -> $newName" -ForegroundColor Green
