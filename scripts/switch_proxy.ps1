param([string]$GameDir = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir
$running = Get-Process -Name "Client-Win64-Shipping", "Wuthering Waves" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[WARNING] Please close Wuthering Waves first before switching proxy DLL." -ForegroundColor Yellow
    exit 1
}

$candidates = @("dxgi.dll", "winmm.dll", "version.dll")
$current = $null
foreach ($c in $candidates) {
    if (Test-Path (Join-Path $targetDir $c)) { $current = $c; break }
}

if (-not $current) {
    Write-Host "[ERROR] No OptiScaler proxy DLL found in $targetDir. Run 1_Install.bat first." -ForegroundColor Red
    exit 1
}

Write-Host "Current proxy DLL: $current" -ForegroundColor Cyan
Write-Host "  1) dxgi.dll     (Default)"
Write-Host "  2) winmm.dll    (Fallback for ACE / overlay conflicts)"
Write-Host "  3) version.dll  (Fallback if ReShade uses dxgi.dll)"
$choice = Read-Host "Enter 1, 2, or 3"

$newName = switch ($choice) {
    "1" { "dxgi.dll" }
    "2" { "winmm.dll" }
    "3" { "version.dll" }
    default { Write-Host "Invalid selection, aborted." -ForegroundColor Yellow; exit 1 }
}

if ($newName -eq $current) {
    Write-Host "Already using $current." -ForegroundColor Green
    exit 0
}

Rename-Item -Path (Join-Path $targetDir $current) -NewName $newName -Force
Write-Host "[OK] Renamed $current -> $newName" -ForegroundColor Green
