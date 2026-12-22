$script:ReShadeVersion = "6.9.1"
$script:ReShadeExeName = "ReShade_Setup_6.9.1_Addon.exe"
$script:ReShadeUrl = "https://reshade.me/downloads/ReShade_Setup_6.9.1_Addon.exe"
$script:ReShadeExeSha256 = "bbc176d567b1c4f68b91f1362fb24f3f607104a494f431d99427c2d819551f5a"
$script:ReShade64DllSha256 = "df86e94e6ed75c8cc19866a33064ca6467e6122f8bcdb595f8d234241540852b"

function Ensure-Admin {
    param([string]$ScriptPath, [string[]]$ForwardArgs)
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host "[Info] Requesting Administrator privileges (UAC)..." -ForegroundColor Yellow
        $argStr = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
        if ($ForwardArgs -and $ForwardArgs.Count -gt 0) {
            $argStr += " " + ($ForwardArgs -join " ")
        }
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argStr -Wait
        exit 0
    }
}

function Assert-WuWaClosed {
    $running = Get-Process -Name "Client-Win64-Shipping", "Wuthering Waves" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Host "[WARNING] Wuthering Waves is currently running:" -ForegroundColor Yellow
        $running | Format-Table Name, Id -AutoSize
        Write-Host "Please exit Wuthering Waves completely first, then re-run." -ForegroundColor Yellow
        exit 1
    }
}

function Find-WuWaWin64Dir {
    param([string]$ExplicitDir)
    if ($ExplicitDir -and (Test-Path (Join-Path $ExplicitDir "Client-Win64-Shipping.exe"))) {
        return $ExplicitDir
    }
    $subPaths = @(
        "Program Files\KuroGames Launcher\Wuthering Waves Game\Client\Binaries\Win64",
        "Wuthering Waves\Wuthering Waves Game\Client\Binaries\Win64",
        "Wuthering Waves Game\Client\Binaries\Win64",
        "Games\Wuthering Waves\Wuthering Waves Game\Client\Binaries\Win64",
        "Program Files (x86)\Steam\steamapps\common\Wuthering Waves\Client\Binaries\Win64"
    )
    foreach ($drive in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in $subPaths) {
            $candidate = Join-Path $drive.Root $sub
            if (Test-Path (Join-Path $candidate "Client-Win64-Shipping.exe")) {
                return $candidate
            }
        }
    }
    while ($true) {
        $inputDir = Read-Host "Enter path to Wuthering Waves Client\Binaries\Win64 folder (containing Client-Win64-Shipping.exe)"
        $inputDir = $inputDir.Trim('"')
        if (Test-Path (Join-Path $inputDir "Client-Win64-Shipping.exe")) {
            return $inputDir
        }
        Write-Host "[ERROR] Client-Win64-Shipping.exe not found in: $inputDir" -ForegroundColor Red
    }
}

function Assert-FileSha256 {
    param(
        [string]$Path,
        [string]$ExpectedSha256,
        [string]$Label
    )
    $actual = (Get-FileHash -Path $Path -Algorithm SHA256).Hash.ToLower()
    if ($actual -ne $ExpectedSha256.ToLower()) {
        throw "SHA-256 mismatch for $Label! Expected $ExpectedSha256, got $actual"
    }
}

function Get-VerifiedReShade691Dll {
    param([string]$CacheDir)

    New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
    $extractDir = Join-Path $CacheDir "reshade-$script:ReShadeVersion"
    $cachedDll = Join-Path $extractDir "ReShade64.dll"

    if (Test-Path $cachedDll) {
        try {
            Assert-FileSha256 -Path $cachedDll -ExpectedSha256 $script:ReShade64DllSha256 -Label "ReShade64.dll"
            Write-Host "[Cache] Using verified ReShade $script:ReShadeVersion Add-on DLL: $cachedDll" -ForegroundColor Green
            return $cachedDll
        } catch {
            Remove-Item -Path $cachedDll -Force -ErrorAction SilentlyContinue
        }
    }

    $localExeCandidates = @(
        (Join-Path $CacheDir $script:ReShadeExeName),
        "$env:LOCALAPPDATA\DLSS5-Feeder\downloads\$script:ReShadeExeName",
        "$env:USERPROFILE\Downloads\$script:ReShadeExeName"
    ) | Where-Object { $_ -and (Test-Path $_) }

    $setupExe = $null
    foreach ($cand in $localExeCandidates) {
        try {
            Assert-FileSha256 -Path $cand -ExpectedSha256 $script:ReShadeExeSha256 -Label $script:ReShadeExeName
            $setupExe = $cand
            Write-Host "[Cache] Using verified $script:ReShadeExeName`: $setupExe" -ForegroundColor Green
            break
        } catch {
            continue
        }
    }

    if (-not $setupExe) {
        $setupExe = Join-Path $CacheDir $script:ReShadeExeName
        Write-Host "[Download] Fetching $script:ReShadeExeName from reshade.me..." -ForegroundColor Cyan
        & curl.exe -fL --retry 3 --connect-timeout 20 -sS -o $setupExe $script:ReShadeUrl
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $setupExe)) {
            throw "Failed to download $script:ReShadeUrl"
        }
        Assert-FileSha256 -Path $setupExe -ExpectedSha256 $script:ReShadeExeSha256 -Label $script:ReShadeExeName
        Write-Host "[OK] Verified $script:ReShadeExeName SHA-256." -ForegroundColor Green
    }

    if (Test-Path $extractDir) { Remove-Item -Path $extractDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
    & tar.exe -xf $setupExe -C $extractDir ReShade64.dll
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $cachedDll)) {
        throw "Failed to extract ReShade64.dll from $setupExe"
    }
    Assert-FileSha256 -Path $cachedDll -ExpectedSha256 $script:ReShade64DllSha256 -Label "ReShade64.dll"
    Write-Host "[OK] Extracted and verified ReShade $script:ReShadeVersion Add-on (ReShade64.dll)." -ForegroundColor Green
    return $cachedDll
}
