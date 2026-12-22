param(
    [string]$GameDir = "",
    [string]$DlssNrPath = "",
    [ValidateSet("winmm.dll", "version.dll", "d3d12.dll")]
    [string]$MfgProxyName = "winmm.dll",
    [switch]$SkipMfg,
    [switch]$ResetConfig
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
if ($DlssNrPath) { $fwd += "-DlssNrPath `"$DlssNrPath`"" }
if ($MfgProxyName -ne "winmm.dll") { $fwd += "-MfgProxyName `"$MfgProxyName`"" }
if ($SkipMfg) { $fwd += "-SkipMfg" }
if ($ResetConfig) { $fwd += "-ResetConfig" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$repoRoot = Split-Path $PSScriptRoot -Parent
$cacheDir = Join-Path $repoRoot ".cache"
$localDir = Join-Path $repoRoot "local"
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir

Write-Host "=========================================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - Standalone DLSS 5 + RTX 40 4x MFG Installer" -ForegroundColor Cyan
Write-Host " Stack : ReShade $script:ReShadeVersion + RenoDX v$script:RenoDxVersion + MFG Unlocker $script:MfgVersion" -ForegroundColor Cyan
Write-Host " Mode  : 100% Standalone (No DLSS 5 Swapper / Zero Stock DLL Overwrite)" -ForegroundColor Cyan
Write-Host " Target: $targetDir" -ForegroundColor Cyan
Write-Host "=========================================================================" -ForegroundColor Cyan

Assert-WuWaClosed

# 1. ReShade 6.9.1 Add-on (dxgi.dll)
$reshadeDll = Get-VerifiedReShade691Dll -CacheDir $cacheDir

# 2. RenoDX DLSS 5 v6.5.3 (renodx-dlss5.addon64)
$renodxAddon = Get-VerifiedRenoDxAddon -CacheDir $cacheDir

# 3. NVIDIA DLSS 5 Neural Rendering runtime (nvngx_dlssnr.dll)
#    Uses explicit -DlssNrPath, local\nvngx_dlssnr.dll, or existing file in Win64;
#    otherwise downloads signed NVIDIA nvngx_dlssnr.dll 310.9.16 automatically (100% standalone).
$nrCandidates = @(
    $DlssNrPath,
    (Join-Path $localDir "nvngx_dlssnr.dll"),
    (Join-Path $targetDir "nvngx_dlssnr.dll")
) | Where-Object { $_ -and (Test-Path $_) }

$nrFile = $null
if ($nrCandidates.Count -gt 0) {
    $nrFile = $nrCandidates[0]
    Write-Host "[Runtime] Using local nvngx_dlssnr.dll: $nrFile" -ForegroundColor Green
} else {
    $nrFile = Get-VerifiedDlssNrDll -CacheDir $cacheDir
}

# 4. Universal MFG Unlocker v1.8.1 (RTX 40 4x Multi-Frame Generation)
$mfgDll = $null
if (-not $SkipMfg) {
    $mfgDll = Get-VerifiedMfgUnlockerDll -CacheDir $cacheDir
}

# 5. Clean conflicting legacy OptiScaler / DLSS 5 Swapper overlay leftovers
foreach ($old in @("OptiScaler.ini", "OptiScaler.log", "nvngx.dll_dlssnr.dll", "winmm.dll", "version.dll", "d3d12.dll")) {
    $p = Join-Path $targetDir $old
    if (Test-Path $p) {
        Remove-Item -Path $p -Force
        Write-Host "[Cleanup] Removed old proxy/legacy file: $old" -ForegroundColor Yellow
    }
}
Get-ChildItem -Path $targetDir -Filter "dlss5-lab-overlay*.addon64" -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item -Path $_.FullName -Force
    Write-Host "[Cleanup] Removed DLSS 5 Swapper overlay: $($_.Name)" -ForegroundColor Yellow
}
$oldOptiDir = Join-Path $targetDir "OptiScaler"
if (Test-Path $oldOptiDir) {
    Remove-Item -Path $oldOptiDir -Recurse -Force
    Write-Host "[Cleanup] Removed legacy OptiScaler\ directory" -ForegroundColor Yellow
}

# Clean DLSS 5 Swapper _DLSS5_Backup folder if present (stock files are untouched)
$gameRoot = Split-Path (Split-Path (Split-Path $targetDir -Parent) -Parent) -Parent
$swapperBackup = Join-Path $gameRoot "_DLSS5_Backup"
if (Test-Path $swapperBackup) {
    Remove-Item -Path $swapperBackup -Recurse -Force
    Write-Host "[Cleanup] Removed DLSS 5 Swapper _DLSS5_Backup\ folder" -ForegroundColor Yellow
}

# 6. Deploy standalone files into Client\Binaries\Win64 (ZERO stock game files modified!)
Write-Host "[Deploy] dxgi.dll (ReShade $script:ReShadeVersion Add-on)"
Copy-Item -Path $reshadeDll -Destination (Join-Path $targetDir "dxgi.dll") -Force

Write-Host "[Deploy] renodx-dlss5.addon64 (RenoDX DLSS 5 v$script:RenoDxVersion)"
Copy-Item -Path $renodxAddon -Destination (Join-Path $targetDir "renodx-dlss5.addon64") -Force

$destNr = Join-Path $targetDir "nvngx_dlssnr.dll"
$nrSamePath = (Test-Path $destNr) -and ((Resolve-Path $nrFile).Path -eq (Resolve-Path $destNr).Path)
if (-not $nrSamePath) {
    Write-Host "[Deploy] nvngx_dlssnr.dll"
    Copy-Item -Path $nrFile -Destination $destNr -Force
} else {
    Write-Host "[Keep] nvngx_dlssnr.dll already in place"
}

$destIni = Join-Path $targetDir "ReShade.ini"
if ($ResetConfig -or -not (Test-Path $destIni)) {
    Write-Host "[Deploy] config\ReShade.ini (RenoDX DLSS 5 baseline preset)"
    Copy-Item -Path (Join-Path $repoRoot "config\ReShade.ini") -Destination $destIni -Force
} else {
    Write-Host "[Keep] Existing ReShade.ini preserved (pass -ResetConfig to overwrite)"
}

if (-not $SkipMfg) {
    Write-Host "[Deploy] $MfgProxyName (Universal MFG Unlocker $script:MfgVersion -> 4x MFG)"
    Copy-Item -Path $mfgDll -Destination (Join-Path $targetDir $MfgProxyName) -Force

    $mfgConfigDir = Join-Path $targetDir "MFG-Unlocker"
    New-Item -ItemType Directory -Force -Path $mfgConfigDir | Out-Null
    $mfgConfigDest = Join-Path $mfgConfigDir "RTXMFG-Universal.json"
    if ($ResetConfig -or -not (Test-Path $mfgConfigDest)) {
        Write-Host "[Deploy] MFG-Unlocker\RTXMFG-Universal.json (4x Fixed MFG preset)"
        Copy-Item -Path (Join-Path $repoRoot "config\RTXMFG-Universal.json") -Destination $mfgConfigDest -Force
    } else {
        Write-Host "[Keep] Existing MFG-Unlocker\RTXMFG-Universal.json preserved"
    }

    # Enable NVIDIA Driver DLSS-FG Latest Override (0x10E41E03=1) so RTX 40 loads signed OTA nvngx_dlssg 310.9.16+
    Enable-WuWaNvidiaDlssFgOverride
}

Write-Host ""
Write-Host "[Verify] Installed files in $targetDir`:" -ForegroundColor Green
$verifyList = @("dxgi.dll", "renodx-dlss5.addon64", "nvngx_dlssnr.dll", "ReShade.ini")
if (-not $SkipMfg) { $verifyList += $MfgProxyName }
foreach ($f in $verifyList) {
    $item = Get-Item (Join-Path $targetDir $f)
    $ver = if ($item.VersionInfo.FileVersion) { "v$($item.VersionInfo.FileVersion)" } else { "" }
    Write-Host ("  OK  {0,-24} {1,12:N0} bytes  {2}" -f $item.Name, $item.Length, $ver) -ForegroundColor Green
}
if (-not $SkipMfg) {
    $cfgItem = Get-Item (Join-Path $targetDir "MFG-Unlocker\RTXMFG-Universal.json")
    Write-Host ("  OK  {0,-24} {1,12:N0} bytes  (4x MFG)" -f "MFG-Unlocker\RTXMFG-Universal.json", $cfgItem.Length) -ForegroundColor Green
}

Write-Host ""
Write-Host "[DONE] Standalone Wuthering Waves DLSS 5 + 4x MFG installed!" -ForegroundColor Green
Write-Host "  - Zero stock DLLs modified (no KuroGames Launcher self-repair)."
Write-Host "  - In-game Graphics Settings: enable DLSS Super Resolution + DLSS Frame Generation."
Write-Host "  - [F7]        : ReShade / RenoDX DLSS 5 menu (laptop-friendly; NRPreUpscale=1 enabled by default)"
Write-Host "  - [F6]        : Toggle DLSS 5 Neural Rendering live"
Write-Host "  - [Backspace] : Universal MFG Unlocker menu (pre-configured to 4x MFG; RenoDX DLSS 5 auto-coexists)"
Write-Host "  - Run 4_Check_Log.bat after launch to verify both DLSS 5 and 4x MFG status."
