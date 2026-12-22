param(
    [string]$GameDir = "",
    [string]$DlssNrPath = "",
    [switch]$SkipOverlay,
    [switch]$ResetConfig
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$fwd = @()
if ($GameDir) { $fwd += "-GameDir `"$GameDir`"" }
if ($DlssNrPath) { $fwd += "-DlssNrPath `"$DlssNrPath`"" }
if ($SkipOverlay) { $fwd += "-SkipOverlay" }
if ($ResetConfig) { $fwd += "-ResetConfig" }
Ensure-Admin -ScriptPath $PSCommandPath -ForwardArgs $fwd

$repoRoot = Split-Path $PSScriptRoot -Parent
$cacheDir = Join-Path $repoRoot ".cache"
$localDir = Join-Path $repoRoot "local"
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null

# Pinned RenoDX DLSS 5 Generic v6.5.3 (same consumer used by DLSS5-Swapper-Chinese v2.0.6)
$renodxVersion = "6.5.3"
$renodxZipName = "renodx-dlss5_6.5.3.zip"
$renodxZipUrl = "https://github.com/RankFTW/rhi-repo/releases/download/renodx-dlss5-6.5.3/renodx-dlss5_6.5.3.zip"
$renodxZipSha = "553b1619b9e5ddfbcb4ebc7f2f3bffff9256a48a25b988f4817f5c63f4caa1de"
$renodxAddonSha = "342341f669f1d64e0c70c8593a07a2fab5075e073dfae97c331c9a6776260a0a"

$targetDir = Find-WuWaWin64Dir -ExplicitDir $GameDir

Write-Host "=====================================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - DLSS 5 (ReShade 6.9.1 + RenoDX v6.5.3) Installer" -ForegroundColor Cyan
Write-Host " Mode  : Zero Stock DLL Overwrite (Launcher-Repair Safe)" -ForegroundColor Cyan
Write-Host " Target: $targetDir" -ForegroundColor Cyan
Write-Host "=====================================================================" -ForegroundColor Cyan

Assert-WuWaClosed

# 1. Verify & prepare ReShade 6.9.1 Add-on (ReShade64.dll -> dxgi.dll)
$reshadeDll = Get-VerifiedReShade691Dll -CacheDir $cacheDir

# 2. Locate or fetch RenoDX DLSS 5 v6.5.3 (renodx-dlss5.addon64)
$swapperDirs = @(
    "$env:LOCALAPPDATA\Programs\DLSS 5 Swapper",
    "$env:LOCALAPPDATA\Programs\dlss5-swapper"
) | Where-Object { Test-Path $_ }

$renodxAddon = $null
foreach ($sd in $swapperDirs) {
    $cand = Join-Path $sd "resources\payload\renodx-dlss5.addon64"
    if (Test-Path $cand) {
        try {
            Assert-FileSha256 -Path $cand -ExpectedSha256 $renodxAddonSha -Label "renodx-dlss5.addon64"
            $renodxAddon = $cand
            Write-Host "[Cache] Using verified renodx-dlss5.addon64 from DLSS 5 Swapper." -ForegroundColor Green
            break
        } catch { continue }
    }
}

if (-not $renodxAddon) {
    $renodxExtract = Join-Path $cacheDir "renodx-$renodxVersion"
    $cachedAddon = Join-Path $renodxExtract "renodx-dlss5.addon64"
    if (Test-Path $cachedAddon) {
        try {
            Assert-FileSha256 -Path $cachedAddon -ExpectedSha256 $renodxAddonSha -Label "renodx-dlss5.addon64"
            $renodxAddon = $cachedAddon
        } catch { Remove-Item -Path $cachedAddon -Force -ErrorAction SilentlyContinue }
    }
    if (-not $renodxAddon) {
        $renodxZip = Join-Path $cacheDir $renodxZipName
        if (-not (Test-Path $renodxZip)) {
            Write-Host "[Download] Fetching $renodxZipName from RankFTW/rhi-repo..." -ForegroundColor Cyan
            & curl.exe -fL --retry 3 --connect-timeout 20 -sS -o $renodxZip $renodxZipUrl
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path $renodxZip)) {
                throw "Failed to download $renodxZipUrl"
            }
        }
        Assert-FileSha256 -Path $renodxZip -ExpectedSha256 $renodxZipSha -Label $renodxZipName
        if (Test-Path $renodxExtract) { Remove-Item -Path $renodxExtract -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $renodxExtract | Out-Null
        & tar.exe -xf $renodxZip -C $renodxExtract
        $found = Get-ChildItem -Path $renodxExtract -Recurse -Filter "renodx-dlss5.addon64" | Select-Object -First 1
        if (-not $found) { throw "renodx-dlss5.addon64 not found inside $renodxZipName" }
        Assert-FileSha256 -Path $found.FullName -ExpectedSha256 $renodxAddonSha -Label "renodx-dlss5.addon64"
        $renodxAddon = $found.FullName
        Write-Host "[OK] Verified renodx-dlss5.addon64 ($renodxVersion)." -ForegroundColor Green
    }
}

# 3. Locate NVIDIA DLSS 5 Neural Rendering runtime (nvngx_dlssnr.dll)
$nrCandidates = @(
    $DlssNrPath,
    (Join-Path $localDir "nvngx_dlssnr.dll"),
    (Join-Path $targetDir "nvngx_dlssnr.dll")
)
foreach ($sd in $swapperDirs) {
    $nrCandidates += (Join-Path $sd "resources\payload\streamline\nvngx_dlssnr.dll")
    $nrCandidates += (Join-Path $sd "resources\payload\nvngx_dlssnr.dll")
}
$nrFile = $nrCandidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $nrFile) {
    Write-Host "[ERROR] nvngx_dlssnr.dll not found!" -ForegroundColor Red
    Write-Host "  NVIDIA proprietary DLLs are not hosted in this repository." -ForegroundColor Yellow
    Write-Host "  Either:" -ForegroundColor Yellow
    Write-Host "    1) Install DLSS5-Swapper-Chinese (https://github.com/hezhixin15/DLSS5-Swapper-Chinese/releases), OR" -ForegroundColor Yellow
    Write-Host "    2) Place nvngx_dlssnr.dll (310.8+) into: $localDir\nvngx_dlssnr.dll" -ForegroundColor Yellow
    exit 1
}
Write-Host "[Runtime] Using nvngx_dlssnr.dll: $nrFile" -ForegroundColor Green

# 4. Clean any conflicting legacy OptiScaler leftovers in Win64
foreach ($old in @("OptiScaler.ini", "OptiScaler.log", "nvngx.dll_dlssnr.dll", "winmm.dll", "version.dll")) {
    $p = Join-Path $targetDir $old
    if (Test-Path $p) {
        Remove-Item -Path $p -Force
        Write-Host "[Cleanup] Removed legacy file: $old" -ForegroundColor Yellow
    }
}
$oldOptiDir = Join-Path $targetDir "OptiScaler"
if (Test-Path $oldOptiDir) {
    Remove-Item -Path $oldOptiDir -Recurse -Force
    Write-Host "[Cleanup] Removed legacy OptiScaler\ directory" -ForegroundColor Yellow
}

# 5. Deploy files into Client\Binaries\Win64 (ZERO stock game files overwritten!)
Write-Host "[Deploy] dxgi.dll (ReShade $script:ReShadeVersion Add-on)"
Copy-Item -Path $reshadeDll -Destination (Join-Path $targetDir "dxgi.dll") -Force

Write-Host "[Deploy] renodx-dlss5.addon64 (RenoDX DLSS 5 v$renodxVersion)"
Copy-Item -Path $renodxAddon -Destination (Join-Path $targetDir "renodx-dlss5.addon64") -Force

$destNr = Join-Path $targetDir "nvngx_dlssnr.dll"
if ((Resolve-Path $nrFile).Path -ne (Resolve-Path $destNr -ErrorAction SilentlyContinue).Path) {
    Write-Host "[Deploy] nvngx_dlssnr.dll"
    Copy-Item -Path $nrFile -Destination $destNr -Force
} else {
    Write-Host "[Keep] nvngx_dlssnr.dll already in place"
}

# Optional: Chinese F8 overlay from installed DLSS5-Swapper-Chinese
if (-not $SkipOverlay) {
    foreach ($sd in $swapperDirs) {
        $overlaySrc = Join-Path $sd "resources\overlay\dlss5-lab-overlay.addon64"
        if (Test-Path $overlaySrc) {
            $existingOverlay = Get-ChildItem -Path $targetDir -Filter "dlss5-lab-overlay*.addon64" -ErrorAction SilentlyContinue
            if (-not $existingOverlay) {
                Write-Host "[Deploy] dlss5-lab-overlay.addon64 (DLSS 5 Swapper Chinese F8 Overlay)"
                Copy-Item -Path $overlaySrc -Destination (Join-Path $targetDir "dlss5-lab-overlay.addon64") -Force
            } else {
                Write-Host "[Keep] Existing overlay add-on kept: $($existingOverlay[0].Name)"
            }
            break
        }
    }
}

# Deploy baseline ReShade.ini only if missing (or when -ResetConfig is specified)
$destIni = Join-Path $targetDir "ReShade.ini"
if ($ResetConfig -or -not (Test-Path $destIni)) {
    Write-Host "[Deploy] config\ReShade.ini (RenoDX DLSS 5 baseline preset)"
    Copy-Item -Path (Join-Path $repoRoot "config\ReShade.ini") -Destination $destIni -Force
} else {
    Write-Host "[Keep] Existing ReShade.ini preserved (pass -ResetConfig to overwrite)"
}

Write-Host ""
Write-Host "[Verify] Deployed files in $targetDir`:" -ForegroundColor Green
foreach ($f in @("dxgi.dll", "renodx-dlss5.addon64", "nvngx_dlssnr.dll", "ReShade.ini")) {
    $item = Get-Item (Join-Path $targetDir $f)
    $ver = if ($item.VersionInfo.FileVersion) { "v$($item.VersionInfo.FileVersion)" } else { "" }
    Write-Host ("  OK  {0,-24} {1,12:N0} bytes  {2}" -f $item.Name, $item.Length, $ver) -ForegroundColor Green
}

Write-Host ""
Write-Host "[DONE] Wuthering Waves DLSS 5 installed (stock nvngx_dlss.dll untouched)!" -ForegroundColor Green
Write-Host "  - Launch Wuthering Waves normally via KuroGames Launcher (no self-repair triggered)."
Write-Host "  - Enable DLSS Super Resolution in-game."
Write-Host "  - Press [Home] for ReShade / RenoDX DLSS 5 menu, [F6] to toggle NR, [F8] for Chinese overlay (if DLSS 5 Swapper is open)."
Write-Host "  - Tip for higher 4K FPS: set NRPreUpscale=1 in ReShade.ini or toggle Pre-Upscale in the RenoDX menu."
Write-Host "  - Run 4_Check_Log.bat after launch to verify ReShade.log."
