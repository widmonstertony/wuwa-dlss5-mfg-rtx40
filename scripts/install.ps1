param(
    [string]$GameDir = "",
    [string]$ArchivePath = ""
)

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

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Wuthering Waves - DLSS 5 (Pre-SR) + 4x MFG Installer" -ForegroundColor Cyan
Write-Host " Target: $targetDir" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$running = Get-Process -Name "Client-Win64-Shipping", "Wuthering Waves" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[WARNING] Wuthering Waves is currently running:" -ForegroundColor Yellow
    $running | Format-Table Name, Id -AutoSize
    Write-Host "Please exit Wuthering Waves completely first, then re-run 1_Install.bat." -ForegroundColor Yellow
    exit 1
}

# Locate or download upstream dlss-unlocked standalone zip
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
    & curl.exe -L --retry 3 --connect-timeout 20 -o $zipFile $archiveUrl
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zipFile)) {
        Write-Host "[ERROR] Failed to download $archiveUrl" -ForegroundColor Red
        exit 1
    }
}

$extractDir = Join-Path $cacheDir "extracted-$upstreamTag"
if (Test-Path $extractDir) { Remove-Item -Path $extractDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $extractDir | Out-Null

Write-Host "[Extract] Extracting upstream archive..." -ForegroundColor Cyan
& tar.exe -xf $zipFile -C $extractDir
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Failed to extract $zipFile" -ForegroundColor Red
    exit 1
}

# Deploy core files (excluding RTX 20/30 sr/rr and Capcom REPatch)
foreach ($f in @("dxgi.dll", "nvngx.dll_dlssnr.dll", "nvngx_dlssnr.dll")) {
    Write-Host "[Copy] $f"
    Copy-Item -Path (Join-Path $extractDir $f) -Destination (Join-Path $targetDir $f) -Force
}

Write-Host "[Copy] config\OptiScaler.ini (WuWa RTX 40 DLSS 5 Pre-SR + 4x MFG preset)"
Copy-Item -Path (Join-Path $repoRoot "config\OptiScaler.ini") -Destination (Join-Path $targetDir "OptiScaler.ini") -Force

Write-Host "[Copy] OptiScaler\ directory (excluding RTX 20/30 sr/rr)..."
robocopy (Join-Path $extractDir "OptiScaler") (Join-Path $targetDir "OptiScaler") /MIR /XD "sr" "rr" /NFL /NDL /NJH /NJS /NC /NS | Out-Null
if ($LASTEXITCODE -ge 8) {
    Write-Host "[ERROR] robocopy failed with exit code $LASTEXITCODE" -ForegroundColor Red
    exit $LASTEXITCODE
}

Remove-Item -Path $extractDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "[Verify] Installed files:" -ForegroundColor Green
foreach ($f in @("dxgi.dll", "OptiScaler.ini", "nvngx.dll_dlssnr.dll", "nvngx_dlssnr.dll")) {
    $item = Get-Item (Join-Path $targetDir $f)
    Write-Host ("  OK  {0,-24} {1,12:N0} bytes" -f $item.Name, $item.Length) -ForegroundColor Green
}
$optiCount = (Get-ChildItem -Path (Join-Path $targetDir "OptiScaler") -Recurse -File).Count
Write-Host ("  OK  OptiScaler\              {0} files" -f $optiCount) -ForegroundColor Green

Write-Host ""
Write-Host "[DONE] Wuthering Waves DLSS 5 + 4x MFG installed!" -ForegroundColor Green
Write-Host "  - Enable DLSS SR + DLSS Frame Generation in-game."
Write-Host "  - Press [Insert] for OptiScaler overlay, [PageUp] for FPS overlay."
Write-Host "  - Run 4_Check_Log.bat after launch to inspect OptiScaler.log."
