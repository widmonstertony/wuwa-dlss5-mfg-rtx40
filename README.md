# Wuthering Waves (鸣潮) — DLSS 5 (Pre-SR) + RTX 40 Series 4× MFG

Automated installer, tuned `OptiScaler.ini` preset, proxy DLL switcher, log checker, and one-click clean uninstaller for running **DLSS 5 Neural Rendering (Pre-SR)** simultaneously with **RTX 40 Series (Ada Lovelace) 4× Multi-Frame Generation (MFG)** in **Wuthering Waves (鸣潮)**.

Built on top of upstream [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) (`NR-v0.10.17` / `OptiScaler-NR-PreSR-MFG v0.10.17`). **No proprietary NVIDIA DLLs or large binaries are hosted in this repository**—the installer fetches the official upstream release archive directly at install time.

> [!CAUTION]
> **Anti-Cheat / Account Ban Risk Warning (反作弊与封号风险提示)**
> Wuthering Waves uses Tencent **AntiCheatExpert (ACE)** kernel-level anti-cheat (`ACE-BASE.sys` / `ACE-CORE.sys`).
> Injecting unsigned proxy DLLs (`dxgi.dll` / `winmm.dll`), loading modified `nvngx_dlssnr.dll`, and patching `nvngx_dlssg.dll` architecture checks in memory (`MfgUnlock`) carry a **real, non-zero risk of anti-cheat interception, crashes, or account ban**.
> - This project does **not** disable, tamper with, or bypass ACE.
> - Use strictly at your own risk (preferably on a secondary test account).

---

## Requirements

- **GPU**: NVIDIA GeForce **RTX 40 Series** (Ada Lovelace, e.g. RTX 4070 / 4080 / 4090 / 4090 Laptop 16GB)
- **Driver**: NVIDIA Game Ready Driver **616.64+** (tested on **621.47**)
- **Game**: Wuthering Waves PC client (DX12, native `nvngx_dlss.dll` 310.5+ and `nvngx_dlssg.dll` 310.6+)
- **OS**: Windows 10 / 11 (64-bit)

## Key Preset Highlights (`config/OptiScaler.ini`)

Only 12 targeted settings are changed from upstream `NR-v0.10.17`:

| Section | Setting | Purpose |
| --- | --- | --- |
| `[DLSSG]` | `MfgUnlock=true`, `MfgUnlocker=ada`, `AdaBlackwellKernels=true` | Enables RTX 40 Ada MFG unlocker + Blackwell (`sm_120` → `sm_89`) PTX kernel retargeting for smooth frame pacing |
| `[DLSSG]` | `AdaMfgMaxFrames=3`, `OverrideInterpolationCount=3` | Unlocks up to **4×** MFG and applies **4×** automatically when DLSS Frame Generation is enabled in-game |
| `[DlssNr]` | `Enabled=true`, `RunBeforeSR=true`, `Passes=1`, `Preset=2` | Enables **DLSS 5 Neural Rendering** in **Pre-SR** mode (runs before Super Resolution, much lower 4K VRAM/GPU cost) with the optimized 310.9.16 FP8 model (`Crazy Cuckoo Small FP8`) |
| `[Hooks]` | `UseNtdllHooks=false` | Wuthering Waves / UE4 stability fix |
| `[ProcessFilter]` | `TargetProcessName=Client-Win64-Shipping.exe` | Restricts injection strictly to the game executable—never hooks ACE helper processes or crash reporters |
| `[Hotfix]` | `PreferDedicatedGpu=true` | Hybrid-GPU laptop safety (ensures discrete RTX 40 GPU is always selected) |
| `[Menu]` | `ShowFps=true`, `FpsOverlayType=2` | Shows detailed FPS overlay on launch for instant verification (`PageUp` toggles, `PageDown` cycles) |

---

## Quick Start

1. **Close Wuthering Waves completely.**
2. Double-click **`1_Install.bat`** (or run `powershell -ExecutionPolicy Bypass -File scripts\install.ps1`).
   - Automatically requests UAC elevation if the game is installed under `Program Files`.
   - Auto-detects `Wuthering Waves Game\Client\Binaries\Win64` (or prompts for the path).
   - Downloads `dlss-unlocked-standalone-NR-v0.10.17.zip` from upstream GitHub into `.cache/` (or pass `-ArchivePath` to reuse a local copy).
   - Deploys `dxgi.dll`, `OptiScaler.ini`, `nvngx.dll_dlssnr.dll`, `nvngx_dlssnr.dll`, and `OptiScaler\` (excluding unnecessary RTX 20/30 `sr`/`rr` and Capcom `REPatch` folders) without overwriting any stock game files.
3. Launch Wuthering Waves and in **Graphics Settings**:
   - Enable **DLSS Super Resolution** (at 3840×2400 on 16GB VRAM, **Balanced** or **Performance** is recommended so base FPS stays ≥ 40–50 before 4× MFG).
   - Enable **DLSS Frame Generation**.
4. Press **`Insert`** in-game to open the OptiScaler menu and confirm:
   - **DLSS Multi-Frame Generation (MFG)** → RTX 40 Ada unlock active, **4×**.
   - **DLSS Neural Rendering (DLSS 5)** → **Enabled** + **RunBeforeSR (Pre-SR)**.
5. After launching once, run **`4_Check_Log.bat`** to verify `OptiScaler.log`.

## Utilities Included

- `1_Install.bat` — Download upstream package (if not cached), deploy files, apply WuWa preset, verify install.
- `2_Switch_Proxy_DLL.bat` — Switch proxy DLL between `dxgi.dll`, `winmm.dll`, and `version.dll` if `Insert` does not open or conflicts with overlays.
- `3_Uninstall_Restore.bat` — One-click removal of all installed files, `OptiScaler\`, and `OptiScaler.log` to restore a 100% stock game directory.
- `4_Check_Log.bat` — Filter `OptiScaler.log` for `DLSS FG unlocker`, `MfgUnlock`, `DLSS-NR`, warnings, and errors.

## Troubleshooting

- **`Insert` key does nothing**: Close the game and run `2_Switch_Proxy_DLL.bat` to switch from `dxgi.dll` to `winmm.dll`.
- **Freeze with audio still playing at 3×/4×, or `Failed to unhook DLSS: 1E7` in log**: In `OptiScaler.ini` under `[NvApi]`, set `DisableOTA=true` and/or `DisableFlipMetering=true`.
- **High latency on 120Hz monitor with 4× MFG**: Remember 120Hz ÷ 4 = 30 FPS base render rate if capped at 120Hz; try 3× (`OverrideInterpolationCount=2`) or lower DLSS SR preset to keep base FPS responsive.

## Credits & Upstream Projects

- [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) & [`ShyVortex/OptiScaler-NR-PreSR-MFG`](https://github.com/ShyVortex/OptiScaler-NR-PreSR-MFG)
- [`optiscaler/OptiScaler`](https://github.com/optiscaler/OptiScaler)
- [`wilsjo2/OptiScaler-DLSSNR-PreSR-Multipass`](https://github.com/wilsjo2/OptiScaler-DLSSNR-PreSR-Multipass)
- [`Dagherbou/OptiScaler_DLSSNR`](https://github.com/Dagherbou/OptiScaler_DLSSNR)
- [`dashdogy/RTX40MFG-Unlock`](https://github.com/dashdogy/RTX40MFG-Unlock)
