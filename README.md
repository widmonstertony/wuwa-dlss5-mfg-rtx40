# Wuthering Waves (鸣潮) — Standalone DLSS 5 + RTX 40 4× MFG

**100% standalone**, launcher-repair-safe installer for running **NVIDIA DLSS 5 Neural Rendering (DLSS-NR)** together with **RTX 40 Series 4× Multi-Frame Generation (MFG)** in **Wuthering Waves (鸣潮)** — **no DLSS 5 Swapper or external GUI manager required**.

All components are downloaded directly from official pinned upstream releases with **SHA-256 verification** at install time. **No proprietary NVIDIA DLLs or third-party binaries are hosted in this repository.**

> [!CAUTION]
> **Anti-Cheat / Account Risk Warning (反作弊与封号风险提示)**
> Wuthering Waves uses Tencent **AntiCheatExpert (ACE)** kernel-level anti-cheat (`ACE-BASE.sys` / `ACE-CORE.sys`).
> Injecting proxy DLLs (`dxgi.dll`, `winmm.dll`), ReShade add-ons (`renodx-dlss5.addon64`), `nvngx_dlssnr.dll`, and Universal MFG Unlocker carries a **real, non-zero risk of anti-cheat interception, crashes, or account enforcement**.
> - This project does **not** disable, tamper with, or bypass ACE.
> - Use strictly at your own risk.

---

## Verified In-Game Proof (RTX 4090 Laptop @ 3840×2400, Driver 621.47)

Captured live running the exact preset shipped in [`config/ReShade.ini`](config/ReShade.ini) (**DLSS 5 Pre-SR, 2 Passes, `NRStyle=2`**) + [`config/RTXMFG-Universal.json`](config/RTXMFG-Universal.json) (**4× Fixed MFG**):

![Wuthering Waves DLSS 5 Pre-SR + 4x MFG In-Game](docs/screenshots/ingame-dlss5-presr.jpg)

Live log verification (`ReShade.log` + `MFG-Unlocker\RTXMFG-*.log`) — **19,431+ frames evaluated (`faulted=0`, 275 MiB NR VRAM)** + **`Applied fixed multiplier: 4x` (`lastStateFrames=4`, 80–93 FPS output, `SafeMaxMultiplier=6`)**:

![Verified DLSS 5 Pre-SR and 4x MFG Telemetry](docs/screenshots/verified-telemetry.png)

---

## Architecture (Standalone, Zero Stock DLL Overwrite)

| File in `Client\Binaries\Win64\` | Component | Role |
| --- | --- | --- |
| `dxgi.dll` | **ReShade 6.9.1.2251** (Full Add-on Support) | Hosts `renodx-dlss5.addon64` without touching any stock game files |
| `renodx-dlss5.addon64` | **RenoDX DLSS 5 Generic v6.5.3** | Drives inline DLSS 5 Neural Rendering (`faulted=0` verified on RTX 4090 Laptop, Driver `621.47`) |
| `nvngx_dlssnr.dll` | **NVIDIA DLSS-NR Runtime** (`310.8+` / `310.9.16`) | Neural Rendering runtime (auto-downloaded & SHA-256 verified, or reused from `local\`) |
| `winmm.dll` | **Universal MFG Unlocker v1.8.1** (`dashdogy/MFG-Unlocker`) | Loaded early via `libScePad.dll` → `winmm.dll`; unlocks **4× / up to 6× MFG** on RTX 40 while **automatically yielding DLSS 5 to RenoDX** (`dlss5::other_mod::eRenoDxDlss5`, zero conflict) |
| `MFG-Unlocker\RTXMFG-Universal.json` | Pre-configured **4× Fixed MFG** control preset | Enables 4× MFG automatically as soon as DLSS Frame Generation is turned ON in-game |
| `ReShade.ini` | RenoDX DLSS 5 laptop-friendly preset | Sets **`F7`** menu hotkey (no `Home` key needed) and **`NRPreUpscale=1`** (runs DLSS 5 before upscaling for 2–4× higher 4K base FPS) |

### Why Stock DLLs Are Left Untouched (and How 4× MFG Works Without Overwriting `nvngx_dlssg.dll`)
KuroGames Launcher validates `LocalGameResources.json` on startup and automatically repairs modified stock DLLs under `Engine\Plugins\Runtime\Nvidia\...`.
- Stock `nvngx_dlssg.dll` bundled with Wuthering Waves is `310.6.0.0` (MFG Unlocker requires `310.7+` on RTX 40).
- Instead of overwriting the game's `nvngx_dlssg.dll`, `1_Install.bat` enables NVIDIA's official driver DRS setting **`Enable DLSS-FG override = Latest` (`0x10E41E03 = 1`)** on the `Wuthering Waves` profile via `nvapi64.dll`. NVIDIA's driver then automatically loads its signed OTA **`nvngx_dlssg 310.9.16+`** from `C:\ProgramData\NVIDIA\NGX\models\dlssg` — **zero stock game files modified, zero launcher self-repair, full RTX 40 4× MFG unlocked!**

---

## Requirements

- **GPU**: NVIDIA GeForce **RTX 40 Series** (Ada Lovelace, verified on RTX 4090 Laptop GPU; also works on RTX 50 / 30 / 20)
- **Driver**: NVIDIA Game Ready Driver **617.14+** (verified on **621.47**)
- **Game**: Wuthering Waves PC client (DX12, native DLSS SR + DLSS Frame Generation enabled in-game)
- **OS**: Windows 10 / 11 (64-bit)

---

## Quick Start

1. **Close Wuthering Waves completely.**
2. Double-click **`1_Install.bat`** (or run `powershell -ExecutionPolicy Bypass -File scripts\install.ps1`).
   - Requests UAC elevation automatically if the game is under `Program Files`.
   - Downloads & SHA-256 verifies **ReShade 6.9.1 Add-on**, **RenoDX DLSS 5 v6.5.3**, **Universal MFG Unlocker v1.8.1**, and (if not already present locally) **NVIDIA `nvngx_dlssnr.dll` 310.9.16**.
   - Deploys everything into `Client\Binaries\Win64\` with **zero stock game file overwrites**.
   - Pre-configures `MFG-Unlocker\RTXMFG-Universal.json` to **4× MFG**.
3. Launch Wuthering Waves normally and in **Graphics Settings**:
   - Enable **DLSS Super Resolution**
   - Enable **DLSS Frame Generation**
4. In-game controls & performance defaults:
   - **`F7`** — Open ReShade / RenoDX DLSS 5 menu (laptop-friendly; replaces `Home`)
   - **`F6`** — Toggle DLSS 5 Neural Rendering on/off live
   - **`Backspace`** — Open Universal MFG Unlocker menu (adjust 2× / 3× / 4× / Dynamic MFG)
   - **`NRPreUpscale=1` enabled by default**: Runs DLSS 5 at internal DLSS render resolution before Super Resolution instead of full 3840×2400, boosting base FPS 2–4× before 4× MFG!
5. Run **`4_Check_Log.bat`** after launch to verify both `ReShade.log` (DLSS 5) and `MFG-Unlocker\RTXMFG-Universal.status.json` (4× MFG).

---

## Utilities Included

| Script | Purpose |
| --- | --- |
| `1_Install.bat` | Full standalone install: ReShade 6.9.1 + RenoDX DLSS 5 v6.5.3 + `nvngx_dlssnr.dll` + Universal MFG Unlocker v1.8.1 (4× MFG). |
| `2_Update_ReShade.bat` | One-click update of `dxgi.dll` to ReShade 6.9.1 Add-on without touching add-ons, MFG Unlocker, or configs. |
| `3_Uninstall_Restore.bat` | One-click removal of all deployed files and `MFG-Unlocker\` to restore a 100% stock game directory. |
| `4_Check_Log.bat` | Inspect both `ReShade.log` (DLSS 5 evaluation) and `MFG-Unlocker\RTXMFG-Universal.status.json` (4× MFG applied multiplier). |
| `5_Switch_MFG_Proxy.bat` | Switch MFG Unlocker proxy filename between `winmm.dll`, `version.dll`, and `d3d12.dll` if `MFG-Unlocker\` logs do not appear. |

## Troubleshooting

- **`Backspace` menu doesn't show while ReShade (`dxgi.dll`) is active**: ReShade can sometimes hide MFG Unlocker's overlay, even while 4× MFG is actively running! Run **`4_Check_Log.bat`** to verify `AppliedMultiplier : 4` in `MFG-Unlocker\RTXMFG-Universal.status.json`. You can also edit `MFG-Unlocker\RTXMFG-Universal.json` directly (`"multiplier": 3` or `4`).
- **No `RTXMFG-Universal.status.json` created after launch**: Close the game and run **`5_Switch_MFG_Proxy.bat`** to try `version.dll` or `d3d12.dll`.
- **Want to test DLSS 5 via MFG Unlocker alone (without ReShade/RenoDX)**: `MFGUnlocker.dll` v1.8.1 also includes a built-in DLSS 5 tab when `renodx-dlss5.addon64` is removed and `nvngx_dlssnr.dll` is present.
- **Legacy OptiScaler + 4× MFG script**: Kept in `scripts/install_optiscaler_mfg.ps1` + `config/OptiScaler.ini` for reference.

---

## Pinned Upstream Components (SHA-256 Verified)

- **ReShade 6.9.1 Full Add-on Support**: `ReShade_Setup_6.9.1_Addon.exe` (`bbc176d5...1f5a`) → `ReShade64.dll` (`df86e94e...852b`)
- **RenoDX DLSS 5 Generic v6.5.3**: `renodx-dlss5_6.5.3.zip` (`553b1619...a1de`) → `renodx-dlss5.addon64` (`342341f6...0a0a`)
- **Universal MFG Unlocker v1.8.1**: `MFGUnlocker-v1.8.1.zip` (`76c93576...fd1a`) → `MFGUnlocker.dll` (`9e2173a1...8fa7`)
- **NVIDIA DLSS-NR 310.9.16** *(fallback if no local `nvngx_dlssnr.dll`)*: `nvngx_dlssnr_310.9.16-nvidia.zip` (`5277355f...09f6`) → `nvngx_dlssnr.dll` (`2bc19bc0...89f`)

## Credits & Upstream Projects

- [`crosire/reshade`](https://github.com/crosire/reshade) — ReShade 6.9.1 Full Add-on Support
- [`RankFTW/rhi-repo`](https://github.com/RankFTW/rhi-repo) — RenoDX DLSS 5 Generic v6.5.3 & NVIDIA DLSS-NR runtime releases
- [`dashdogy/MFG-Unlocker`](https://github.com/dashdogy/MFG-Unlocker) — Universal MFG Unlocker v1.8.1 (RTX 40 4×/6× MFG + RenoDX auto-coexistence)
- [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) — Legacy OptiScaler Pre-SR + MFG reference
