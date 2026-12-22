$script:ReShadeVersion = "6.9.1"
$script:ReShadeExeName = "ReShade_Setup_6.9.1_Addon.exe"
$script:ReShadeUrl = "https://reshade.me/downloads/ReShade_Setup_6.9.1_Addon.exe"
$script:ReShadeExeSha256 = "bbc176d567b1c4f68b91f1362fb24f3f607104a494f431d99427c2d819551f5a"
$script:ReShade64DllSha256 = "df86e94e6ed75c8cc19866a33064ca6467e6122f8bcdb595f8d234241540852b"

$script:RenoDxVersion = "6.5.3"
$script:RenoDxZipName = "renodx-dlss5_6.5.3.zip"
$script:RenoDxZipUrl = "https://github.com/RankFTW/rhi-repo/releases/download/renodx-dlss5-6.5.3/renodx-dlss5_6.5.3.zip"
$script:RenoDxZipSha256 = "553b1619b9e5ddfbcb4ebc7f2f3bffff9256a48a25b988f4817f5c63f4caa1de"
$script:RenoDxAddonSha256 = "342341f669f1d64e0c70c8593a07a2fab5075e073dfae97c331c9a6776260a0a"

$script:DlssNrVersion = "310.9.16"
$script:DlssNrZipName = "nvngx_dlssnr_310.9.16-nvidia.zip"
$script:DlssNrZipUrl = "https://github.com/RankFTW/rhi-repo/releases/download/dlssnr-310.9.16-nvidia/nvngx_dlssnr_310.9.16-nvidia.zip"
$script:DlssNrZipSha256 = "5277355f0578d36f2a25413d8c7ff4c6f9966cea5bad714305f23b20173e09f6"
$script:DlssNrDllSha256 = "2bc19bc09a7b89dd44f73e2ac0108fcc586e2154bdd0830f242f4f040e28789f"

$script:MfgVersion = "v1.8.1"
$script:MfgZipName = "MFGUnlocker-v1.8.1.zip"
$script:MfgZipUrl = "https://github.com/dashdogy/MFG-Unlocker/releases/download/v1.8.1/MFGUnlocker-v1.8.1.zip"
$script:MfgZipSha256 = "76c935760981f9870f63d5d0295ae75d4eeb69c97ccc6bdfc32fcdfab414fd1a"
$script:MfgDllSha256 = "9e2173a119684b0352f3390cd762905239ffcc23ad52b1011949700c5d1e8fa7"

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

function Get-PinnedZipFile {
    param(
        [string]$CacheDir,
        [string]$ZipName,
        [string]$Url,
        [string]$ExpectedZipSha256,
        [string]$ExtractSubDir,
        [string]$TargetFileName,
        [string]$ExpectedFileSha256,
        [string]$Label
    )
    New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
    $extractDir = Join-Path $CacheDir $ExtractSubDir
    $existing = if (Test-Path $extractDir) {
        Get-ChildItem -Path $extractDir -Recurse -Filter $TargetFileName -ErrorAction SilentlyContinue | Select-Object -First 1
    } else { $null }

    if ($existing) {
        try {
            Assert-FileSha256 -Path $existing.FullName -ExpectedSha256 $ExpectedFileSha256 -Label $Label
            Write-Host "[Cache] Using verified $Label`: $($existing.FullName)" -ForegroundColor Green
            return $existing.FullName
        } catch {
            Remove-Item -Path $existing.FullName -Force -ErrorAction SilentlyContinue
        }
    }

    $zipPath = Join-Path $CacheDir $ZipName
    $needDownload = $true
    if (Test-Path $zipPath) {
        try {
            Assert-FileSha256 -Path $zipPath -ExpectedSha256 $ExpectedZipSha256 -Label $ZipName
            $needDownload = $false
            Write-Host "[Cache] Using verified archive: $zipPath" -ForegroundColor Green
        } catch {
            Remove-Item -Path $zipPath -Force -ErrorAction SilentlyContinue
        }
    }
    if ($needDownload) {
        Write-Host "[Download] Fetching $ZipName..." -ForegroundColor Cyan
        & curl.exe -fL --retry 3 --connect-timeout 20 -sS -o $zipPath $Url
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zipPath)) {
            throw "Failed to download $Url"
        }
        Assert-FileSha256 -Path $zipPath -ExpectedSha256 $ExpectedZipSha256 -Label $ZipName
        Write-Host "[OK] Verified $ZipName SHA-256." -ForegroundColor Green
    }

    if (Test-Path $extractDir) { Remove-Item -Path $extractDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
    & tar.exe -xf $zipPath -C $extractDir
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to extract $zipPath"
    }
    $found = Get-ChildItem -Path $extractDir -Recurse -Filter $TargetFileName | Select-Object -First 1
    if (-not $found) {
        throw "$TargetFileName not found inside $ZipName"
    }
    Assert-FileSha256 -Path $found.FullName -ExpectedSha256 $ExpectedFileSha256 -Label $Label
    Write-Host "[OK] Extracted and verified $Label." -ForegroundColor Green
    return $found.FullName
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

function Get-VerifiedMfgUnlockerDll {
    param([string]$CacheDir)
    return Get-PinnedZipFile `
        -CacheDir $CacheDir `
        -ZipName $script:MfgZipName `
        -Url $script:MfgZipUrl `
        -ExpectedZipSha256 $script:MfgZipSha256 `
        -ExtractSubDir "mfg-$script:MfgVersion" `
        -TargetFileName "MFGUnlocker.dll" `
        -ExpectedFileSha256 $script:MfgDllSha256 `
        -Label "Universal MFG Unlocker $script:MfgVersion (MFGUnlocker.dll)"
}

function Get-VerifiedRenoDxAddon {
    param([string]$CacheDir)
    return Get-PinnedZipFile `
        -CacheDir $CacheDir `
        -ZipName $script:RenoDxZipName `
        -Url $script:RenoDxZipUrl `
        -ExpectedZipSha256 $script:RenoDxZipSha256 `
        -ExtractSubDir "renodx-$script:RenoDxVersion" `
        -TargetFileName "renodx-dlss5.addon64" `
        -ExpectedFileSha256 $script:RenoDxAddonSha256 `
        -Label "RenoDX DLSS 5 v$script:RenoDxVersion (renodx-dlss5.addon64)"
}

function Get-VerifiedDlssNrDll {
    param([string]$CacheDir)
    return Get-PinnedZipFile `
        -CacheDir $CacheDir `
        -ZipName $script:DlssNrZipName `
        -Url $script:DlssNrZipUrl `
        -ExpectedZipSha256 $script:DlssNrZipSha256 `
        -ExtractSubDir "dlssnr-$script:DlssNrVersion" `
        -TargetFileName "nvngx_dlssnr.dll" `
        -ExpectedFileSha256 $script:DlssNrDllSha256 `
        -Label "NVIDIA DLSS-NR $script:DlssNrVersion (nvngx_dlssnr.dll)"
}

function Enable-WuWaNvidiaDlssFgOverride {
    # Enables NVIDIA Driver DRS setting 0x10E41E03 ("Enable DLSS-FG override" = 1 / Latest)
    # on the "Wuthering Waves" profile so NVIDIA loads signed OTA nvngx_dlssg 310.9.16+
    # instead of the game's bundled 310.6.0.0 (required for RTX 40 4x MFG without overwriting stock DLLs).
    $code = @'
using System;
using System.Runtime.InteropServices;

public class WuWaNvDrsHelper {
    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr QueryInterface(uint id);

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int InitDel();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int CreateSessionDel(out IntPtr session);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int DestroySessionDel(IntPtr session);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int LoadSettingsDel(IntPtr session);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SaveSettingsDel(IntPtr session);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int FindProfileByNameDel(IntPtr session, [MarshalAs(UnmanagedType.LPWStr)] string profileName, out IntPtr profile);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] private delegate int SetSettingDel(IntPtr session, IntPtr profile, ref NVDRS_SETTING setting);

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct NVDRS_SETTING {
        public uint version;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 2048)] public string settingName;
        public uint settingId;
        public uint settingType;
        public uint settingLocation;
        public uint isCurrentPredefined;
        public uint isPredefinedValid;
        public uint predefinedDword;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 4096)] public byte[] predefinedPad;
        public uint currentDword;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 4096)] public byte[] currentPad;
    }

    private static T GetFn<T>(uint id) where T : class {
        IntPtr p = QueryInterface(id);
        if (p == IntPtr.Zero) throw new Exception("Missing NVAPI id 0x" + id.ToString("X"));
        return (T)(object)Marshal.GetDelegateForFunctionPointer(p, typeof(T));
    }

    public static bool EnableDlssFgLatest(string profileName) {
        if (GetFn<InitDel>(0x0150E828)() != 0) return false;
        var createSession = GetFn<CreateSessionDel>(0x0694D52E);
        var destroySession = GetFn<DestroySessionDel>(0xDAD9CFF8);
        var loadSettings = GetFn<LoadSettingsDel>(0x375DBD6B);
        var saveSettings = GetFn<SaveSettingsDel>(0xFCBC7E14);
        var findProfile = GetFn<FindProfileByNameDel>(0x7E4A9A0B);
        var setSetting = GetFn<SetSettingDel>(0x577DD202);

        IntPtr session;
        if (createSession(out session) != 0) return false;
        try {
            if (loadSettings(session) != 0) return false;
            IntPtr profile;
            if (findProfile(session, profileName, out profile) != 0) return false;
            var s = new NVDRS_SETTING();
            s.version = (uint)(Marshal.SizeOf(typeof(NVDRS_SETTING)) | (1 << 16));
            s.settingId = 0x10E41E03; // Enable DLSS-FG override (Latest)
            s.settingType = 0;
            s.predefinedPad = new byte[4096];
            s.currentPad = new byte[4096];
            s.currentDword = 1;
            return setSetting(session, profile, ref s) == 0 && saveSettings(session) == 0;
        } finally {
            destroySession(session);
        }
    }
}
'@
    try {
        if (-not ("WuWaNvDrsHelper" -as [type])) {
            Add-Type -TypeDefinition $code
        }
        $ok = [WuWaNvDrsHelper]::EnableDlssFgLatest("Wuthering Waves")
        if ($ok) {
            Write-Host "[NVIDIA DRS] Enabled DLSS-FG Override = Latest (0x10E41E03=1) on Wuthering Waves profile." -ForegroundColor Green
            Write-Host "             Driver will load signed OTA nvngx_dlssg 310.9.16+ (unlocks RTX 40 4x MFG without touching stock DLLs)." -ForegroundColor Green
        } else {
            Write-Host "[WARNING] Could not set NVIDIA DRS 0x10E41E03 automatically. Enable 'DLSS Override - Frame Generation: Latest' in NVIDIA App." -ForegroundColor Yellow
        }
    } catch {
        Write-Host "[WARNING] NVIDIA DRS call skipped ($_). Enable 'DLSS Override - Frame Generation: Latest' in NVIDIA App." -ForegroundColor Yellow
    }
}
