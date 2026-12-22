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

$optiDir = Join-Path $targetDir "OptiScaler"
if (Test-Path $optiDir) {
    Remove-Item -Path $optiDir -Recurse -Force
    Write-Host "[Removed] OptiScaler\ folder" -ForegroundColor Green
}

# If DLSS 5 Swapper previously backed up stock files in _DLSS5_Backup, restore them cleanly
$gameRoot = Split-Path (Split-Path (Split-Path $targetDir -Parent) -Parent) -Parent
$backupDir = Join-Path $gameRoot "_DLSS5_Backup"
$manifestPath = Join-Path $backupDir "manifest.json"
if (Test-Path $manifestPath) {
    try {
        $manifest = Get-Content -Path $manifestPath -Raw | ConvertFrom-Json
        foreach ($rep in $manifest.replaced) {
            $orig = Join-Path $backupDir (Join-Path $manifest.backupPrefix $rep.rel)
            $dest = Join-Path $gameRoot $rep.rel
            if (Test-Path $orig) {
                Copy-Item -Path $orig -Destination $dest -Force
                Write-Host "[Restored] $($rep.rel) (v$($rep.oldVersion))" -ForegroundColor Green
            }
        }
        Remove-Item -Path $backupDir -Recurse -Force
        Write-Host "[Removed] _DLSS5_Backup\ folder" -ForegroundColor Green
    } catch {
        Write-Host "[WARNING] Could not auto-restore _DLSS5_Backup: $_" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "[DONE] Wuthering Waves restored to stock state!" -ForegroundColor Green
