# Wuthering Waves (鸣潮) — DLSS 5 Neural Rendering (ReShade 6.9.1 + RenoDX v6.5.3)

Verified, launcher-repair-safe installer, ReShade 6.9.1 updater, log inspector, and one-click clean uninstaller for running **NVIDIA DLSS 5 Neural Rendering (DLSS-NR)** in **Wuthering Waves (鸣潮)** on **RTX 40 / RTX 50 Series** GPUs.

Based on the **ReShade Add-on + RenoDX DLSS 5 (`native`)** pipeline used by [`hezhixin15/DLSS5-Swapper-Chinese`](https://github.com/hezhixin15/DLSS5-Swapper-Chinese) / [`rakanki911/DLSS5-Swapper`](https://github.com/rakanki911/DLSS5-Swapper), upgraded to **ReShade 6.9.1 Full Add-on Support** and modified to **leave all stock game DLLs completely untouched** so KuroGames Launcher does not trigger file self-repair.

**No proprietary NVIDIA DLLs or third-party binaries are hosted in this repository**—all open-source components are downloaded and SHA-256 verified at install time, and `nvngx_dlssnr.dll` is picked up automatically from an installed `DLSS 5 Swapper` or `local\nvngx_dlssnr.dll`.

> [!CAUTION]
> **Anti-Cheat / Account Risk Warning (反作弊与封号风险提示)**
> Wuthering Waves uses Tencent **AntiCheatExpert (ACE)** kernel-level anti-cheat (`ACE-BASE.sys` / `ACE-CORE.sys`).
> Injecting ReShade (`dxgi.dll`), RenoDX (`renodx-dlss5.addon64`), and `nvngx_dlssnr.dll` carries a **non-zero risk of anti-cheat interception, crashes, or account enforcement**.
> - This project does **not** disable, tamper with, or bypass ACE.
> - Use strictly at your own risk.

---

## Why This Approach Works Cleanly in Wuthering Waves

1. **Zero Stock Game File Modifications (不替换游戏原版 DLL)**:
   - KuroGames Launcher validates `LocalGameResources.json` on launch and automatically repairs modified files such as `Engine\Plugins\Runtime\Nvidia\DLSS\Binaries\ThirdParty\Win64\nvngx_dlss.dll`.
   - Keeping the stock `nvngx_dlss.dll` (`310.5.0.0`) intact avoids launcher self-repair while `renodx-dlss5.addon64` + `nvngx_dlssnr.dll` (`310.8.0.0`) still runs inline DLSS 5 Neural Rendering cleanly (`inline feature 18 evaluation succeeded`, `faulted=0`).
2. **Verified on RTX 40 Series (Ada Lovelace) + Driver 621.47**:
   - Tested on **NVIDIA GeForce RTX 4090 Laptop GPU** (`Driver 621.47`) at 3840×2400 DX12 with native DLSS enabled.
3. **ReShade 6.9.1 Full Add-on Support**:
   - Upgrades the bundled ReShade 6.8.0 proxy to **ReShade 6.9.1.2251 Add-on** (`dxgi.dll`, SHA-256 verified directly from `reshade.me`).
4. **Optional Chinese In-Game Overlay (`F8`)**:
   - Automatically detects and deploys `dlss5-lab-overlay.addon64` if [`DLSS5-Swapper-Chinese`](https://github.com/hezhixin15/DLSS5-Swapper-Chinese) is installed.

## Note on Frame Generation (关于多帧生成 / MFG)

- **This verified ReShade + RenoDX DLSS 5 route uses the game's native Streamline / DLSS-G stack**: on **RTX 40 Series** you get standard **2× DLSS Frame Generation** (no 3×/4× MFG, because RenoDX does not patch `nvngx_dlssg.dll`).
- For **higher FPS at 4K** with DLSS 5 enabled:
  - Open the in-game ReShade / RenoDX menu (`Home`) or edit `ReShade.ini` and switch **`NRPreUpscale=1`** (runs DLSS 5 at internal DLSS render resolution before Super Resolution instead of full 3840×2400) or lower `NRResolutionScale`.
- The earlier experimental **OptiScaler Pre-SR + RTX 40 4× MFG** script (`scripts/install_optiscaler_mfg.ps1` + `config/OptiScaler.ini`) is kept in the repository for reference, but `1_Install.bat` now defaults to the verified **ReShade 6.9.1 + RenoDX DLSS 5** pipeline.

---

## Requirements

- **GPU**: NVIDIA GeForce **RTX 40 / RTX 50 Series** (verified on RTX 4090 Laptop GPU)
- **Driver**: NVIDIA Game Ready Driver **617.14+** (tested on **621.47**)
- **Game**: Wuthering Waves PC client (DX12, stock `nvngx_dlss.dll` untouched)
- **Runtime**: `nvngx_dlssnr.dll` (`310.8.0.0+`) — auto-detected from installed [`DLSS5-Swapper-Chinese`](https://github.com/hezhixin15/DLSS5-Swapper-Chinese/releases), or placed manually in `local\nvngx_dlssnr.dll`

---

## Quick Start

1. **Close Wuthering Waves completely.**
2. Double-click **`1_Install.bat`** (or run `powershell -ExecutionPolicy Bypass -File scripts\install.ps1`).
   - Requests UAC elevation automatically if the game is under `Program Files`.
   - Downloads & SHA-256 verifies **ReShade 6.9.1 Add-on** (`ReShade64.dll` → `dxgi.dll`) and **RenoDX DLSS 5 v6.5.3** (`renodx-dlss5.addon64`).
   - Copies `nvngx_dlssnr.dll` and (optionally) the Chinese `F8` overlay into `Client\Binaries\Win64\`.
   - Writes `config\ReShade.ini` only if one does not already exist (existing tuning is preserved).
   - **Does not touch `Engine\Plugins\Runtime\Nvidia\...`** — zero stock file overwrites.
3. Launch Wuthering Waves normally via KuroGames Launcher and enable **DLSS Super Resolution** in Graphics Settings.
4. In-game controls:
   - **`Home`** — Open ReShade / RenoDX DLSS 5 menu
   - **`F6`** — Toggle DLSS 5 Neural Rendering on/off live
   - **`F8`** — Open DLSS 5 Swapper Chinese overlay (keep `DLSS 5 Swapper` open in background)
5. Run **`4_Check_Log.bat`** to verify `ReShade.log` shows `inline feature 18 evaluation succeeded`.

---

## Utilities Included

| Script | Purpose |
| --- | --- |
| `1_Install.bat` | Install ReShade 6.9.1 Add-on + RenoDX DLSS 5 v6.5.3 + `nvngx_dlssnr.dll` (zero stock DLL overwrites). |
| `2_Update_ReShade.bat` | One-click update of `Client\Binaries\Win64\dxgi.dll` to ReShade **6.9.1 Add-on** without touching add-ons or `ReShade.ini`. |
| `3_Uninstall_Restore.bat` | Remove all deployed DLSS 5 / ReShade / legacy OptiScaler files and restore any `_DLSS5_Backup` stock files. |
| `4_Check_Log.bat` | Filter `ReShade.log` for `[DLSS 5 Neural Rendering]` evaluation, frame contract, and telemetry lines. |

---

## Pinned Upstream Components (SHA-256 Verified)

- **ReShade 6.9.1 Full Add-on Support**: `ReShade_Setup_6.9.1_Addon.exe` (`bbc176d5...1f5a`) → `ReShade64.dll` (`df86e94e...852b`)
- **RenoDX DLSS 5 Generic v6.5.3**: `renodx-dlss5_6.5.3.zip` (`553b1619...a1de`) → `renodx-dlss5.addon64` (`342341f6...0a0a`)

## Credits & Upstream Projects

- [`hezhixin15/DLSS5-Swapper-Chinese`](https://github.com/hezhixin15/DLSS5-Swapper-Chinese) & [`rakanki911/DLSS5-Swapper`](https://github.com/rakanki911/DLSS5-Swapper)
- [`RankFTW/rhi-repo`](https://github.com/RankFTW/rhi-repo) (RenoDX DLSS 5 Generic v6.5.3)
- [`crosire/reshade`](https://github.com/crosire/reshade) (ReShade 6.9.1 Full Add-on Support)
- [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) (Legacy experimental OptiScaler + 4× MFG reference)
