# 鸣潮 (Wuthering Waves) — 独立一键 DLSS 5 + RTX 40 4× 多帧生成

<p align="center">
  <a href="#简体中文"><strong>简体中文</strong></a> &nbsp;|&nbsp; <a href="#english"><strong>English</strong></a>
</p>

无需安装 `DLSS 5 Swapper` 等任何外部管理器，仅靠本仓库即可一键为《鸣潮》启用 **NVIDIA DLSS 5 神经渲染（Pre-SR）** 与 **RTX 40 系列 4× 多帧生成（MFG）**。全部开源组件均在安装时直连上游官方 Release 下载并做 **SHA-256 校验**，**不修改任何游戏原版 DLL**，不会触发库洛启动器文件自修复。

---

## 实机运行效果与日志实证（RTX 4090 Laptop @ 3840×2400，驱动 621.47）

使用本仓库自带预设 [`config/ReShade.ini`](config/ReShade.ini)（**DLSS 5 Pre-SR、2 Passes、`NRStyle=2`、`NRPass2Color=0.25`、`NRPass2Intensity=0.65`、`NRAutoMask=1`、`NRSkinStructure=0.25`**）+ [`config/RTXMFG-Universal.json`](config/RTXMFG-Universal.json)（**4× 固定多帧生成**）实机截取：

**自由探索实机（DLSS 平衡 `2228×1392 → 3840×2400`，Pre-SR 2 Passes + 4× MFG，60 FPS）：**

![Wuthering Waves Free-Roam DLSS 5 Balanced Pre-SR + 4x MFG](docs/screenshots/ingame-dlss5-freeroam.jpg)

**剧情对话实机（Pre-SR 2 Passes + 4× MFG）：**

![Wuthering Waves Dialogue DLSS 5 Pre-SR + 4x MFG](docs/screenshots/ingame-dlss5-presr.jpg)

实时日志实证（`ReShade.log` + `MFG-Unlocker\RTXMFG-*.log`）—— **DLSS 5 Pre-SR 稳定渲染 19,431+ 帧（`faulted=0`，仅占 275 MiB 显存）** + **`Applied fixed multiplier: 4x`（`lastStateFrames=4`，实测 80–93 FPS 输出，`SafeMaxMultiplier=6`）**：

![Verified DLSS 5 Pre-SR and 4x MFG Telemetry](docs/screenshots/verified-telemetry.png)

---

<a id="简体中文"></a>
## 简体中文

### 核心架构（100% 独立、零原版文件修改）

所有文件仅部署在 `Client\Binaries\Win64\` 目录下，**完全不覆盖 `Engine\Plugins\Runtime\Nvidia\...` 中的原版文件**：

| 部署文件（`Client\Binaries\Win64\`） | 组件 | 作用 |
| --- | --- | --- |
| `dxgi.dll` | **ReShade 6.9.1.2251**（Full Add-on 版） | 承载 `renodx-dlss5.addon64`，不修改游戏原版文件 |
| `renodx-dlss5.addon64` | **RenoDX DLSS 5 Generic v6.5.3** | 驱动 DLSS 5 神经渲染（已在 RTX 4090 Laptop + 驱动 621.47 验证 `faulted=0`） |
| `nvngx_dlssnr.dll` | **NVIDIA DLSS-NR 运行时**（`310.8+` / `310.9.16`） | 神经渲染核心库（优先使用 `local\` 本地文件，否则自动下载官方签名版并校验 SHA-256） |
| `winmm.dll` | **Universal MFG Unlocker v1.8.1**（`dashdogy/MFG-Unlocker`） | 通过 `libScePad.dll → winmm.dll` 提前加载，解锁 **RTX 40 4× / 最高 6× 多帧生成**，并自动识别 RenoDX DLSS 5 礼让零冲突 |
| `MFG-Unlocker\RTXMFG-Universal.json` | 预配 **4× 固定多帧生成**配置 | 游戏内开启 DLSS 帧生成后自动按 4× 生效 |
| `ReShade.ini` | 已调优的笔记本友好预设 | 默认 **`F7`** 呼出菜单（无需 `Home` 键），默认开启 **`NRPreUpscale=1`**、**`NRPasses=2`**、**`NRStyle=2`** |

### 为什么不改原版 DLL 也能解锁 4× MFG 且不触发启动器修复？
- 库洛启动器在启动游戏时会校验 `LocalGameResources.json`，如果直接覆盖 `Engine\Plugins\Runtime\Nvidia\...` 下的 `nvngx_dlss.dll` 或 `nvngx_dlssg.dll` 会触发自动修复。
- 《鸣潮》自带的 `nvngx_dlssg.dll` 为 `310.6.0.0`（RTX 40 解锁 4× MFG 需要 `310.7+`）。
- 本仓库的 `1_Install.bat` 会通过官方 `nvapi64.dll` 自动为《鸣潮》驱动配置开启 **`Enable DLSS-FG override = Latest`（`0x10E41E03 = 1`）**，让 NVIDIA 驱动自动从系统 OTA 缓存加载官方签名版 **`nvngx_dlssg 310.9.16+`** —— **零原版游戏文件改动、不触发启动器修复、直接解锁 4×/6× MFG**。

### 环境要求
- **显卡**：NVIDIA GeForce **RTX 40 系列**（已实测 RTX 4090 Laptop；同样支持 RTX 50 / 30 / 20）
- **驱动**：NVIDIA Game Ready **617.14+**（已实测 **621.47**）
- **系统**：Windows 10 / 11（64 位），《鸣潮》PC 端（DX12）

### 快速开始
1. **先完全退出《鸣潮》。**
2. 双击 **`1_Install.bat`**（或在终端运行 `powershell -ExecutionPolicy Bypass -File scripts\install.ps1`）：
   - 游戏在 `Program Files` 下时会自动申请管理员权限（UAC）。
   - 自动下载并 SHA-256 校验 **ReShade 6.9.1 Add-on**、**RenoDX DLSS 5 v6.5.3**、**Universal MFG Unlocker v1.8.1** 与 **`nvngx_dlssnr.dll`**。
   - 自动写入预设配置并开启 NVIDIA 驱动 `DLSS-FG Override = Latest`。
3. 正常通过启动器启动《鸣潮》，在游戏「画面设置」中同时开启：
   - **DLSS 超分辨率**（4K 分辨率下建议选「平衡」或「性能」以保证高基础帧率）
   - **DLSS 帧生成**
4. **游戏内快捷键**：
   - **`F7`** — 打开 ReShade / RenoDX DLSS 5 菜单（笔记本友好，替代 `Home` 键）
   - **`F6`** — 实时开关 DLSS 5 神经渲染对比画质
   - **`Backspace`** — 打开 Universal MFG Unlocker 菜单，可实时切换 `2× / 3× / 4× / 6× / Dynamic`
5. 跑几秒游戏后，双击 **`4_Check_Log.bat`** 即可一键查看 `ReShade.log`（DLSS 5 帧数与状态）和 `MFG-Unlocker\RTXMFG-Universal.status.json`（实际生效倍率）。

### 内置脚本一览

| 脚本 | 功能 |
| --- | --- |
| `1_Install.bat` | 一键独立安装：ReShade 6.9.1 + RenoDX DLSS 5 v6.5.3 + `nvngx_dlssnr.dll` + Universal MFG Unlocker v1.8.1（4× MFG）+ 自动开启 NVIDIA DLSS-FG 覆写 |
| `2_Update_ReShade.bat` | 单独将 `dxgi.dll` 升级到 ReShade 6.9.1 Add-on，保留插件、MFG 与现有配置 |
| `3_Uninstall_Restore.bat` | 一键卸载全部注入文件与配置，100% 恢复游戏纯净原版目录 |
| `4_Check_Log.bat` | 一键检查 DLSS 5 神经渲染与 4× MFG 实时生效日志 |
| `5_Switch_MFG_Proxy.bat` | 在 `winmm.dll` / `version.dll` / `d3d12.dll` 之间切换 MFG Unlocker 代理文件名 |

### 常见问题排查
- **按 `Backspace` 没弹出 MFG 菜单**：ReShade（`dxgi.dll`）有时会遮挡 MFG Unlocker 叠加层，但 4× MFG 依然在后台正常运行；双击 `4_Check_Log.bat` 确认 `AppliedMultiplier : 4`，或直接编辑 `Client\Binaries\Win64\MFG-Unlocker\RTXMFG-Universal.json` 修改 `"multiplier"`（支持 `2`–`6`）。
- **想进一步提升帧率**：按 `F7` 在 RenoDX DLSS 5 面板里把 `NRPasses` 从 `2` 调为 `1`（默认 `NRPreUpscale=1` 已开启），或调低游戏内 DLSS 档位。
- **`MFG-Unlocker` 目录下未生成状态文件**：退出游戏后双击 `5_Switch_MFG_Proxy.bat` 切换为 `version.dll` 或 `d3d12.dll` 再试。

---

<a id="english"></a>
## English

### Architecture (100% Standalone, Zero Stock DLL Overwrite)

All files are deployed side-by-side in `Client\Binaries\Win64\` with **zero modifications to stock files under `Engine\Plugins\Runtime\Nvidia\...`**:

| File in `Client\Binaries\Win64\` | Component | Role |
| --- | --- | --- |
| `dxgi.dll` | **ReShade 6.9.1.2251** (Full Add-on Support) | Hosts `renodx-dlss5.addon64` without touching stock game files |
| `renodx-dlss5.addon64` | **RenoDX DLSS 5 Generic v6.5.3** | Drives inline DLSS 5 Neural Rendering (`faulted=0` verified on RTX 4090 Laptop, Driver `621.47`) |
| `nvngx_dlssnr.dll` | **NVIDIA DLSS-NR Runtime** (`310.8+` / `310.9.16`) | Neural Rendering runtime (uses local copy in `local\` or auto-downloads signed NVIDIA build with SHA-256 verification) |
| `winmm.dll` | **Universal MFG Unlocker v1.8.1** (`dashdogy/MFG-Unlocker`) | Loaded early via `libScePad.dll → winmm.dll`; unlocks **4× / up to 6× MFG** on RTX 40 while **automatically yielding DLSS 5 to RenoDX** (`dlss5::other_mod::eRenoDxDlss5`, zero conflict) |
| `MFG-Unlocker\RTXMFG-Universal.json` | Pre-configured **4× Fixed MFG** control preset | Enables 4× MFG automatically as soon as DLSS Frame Generation is turned ON in-game |
| `ReShade.ini` | Verified laptop-friendly DLSS 5 preset | Sets **`F7`** menu hotkey (no `Home` key needed), **`NRPreUpscale=1`**, **`NRPasses=2`**, and **`NRStyle=2`** |

### Why Stock DLLs Stay Untouched (No Kuro Launcher Self-Repair)
KuroGames Launcher validates `LocalGameResources.json` on startup and repairs modified stock files. Stock `nvngx_dlssg.dll` is `310.6.0.0`, while RTX 40 4× MFG requires `310.7+`. Instead of replacing game DLLs, `1_Install.bat` enables NVIDIA's official driver DRS flag **`Enable DLSS-FG override = Latest` (`0x10E41E03 = 1`)** via `nvapi64.dll`, so the NVIDIA driver loads its signed OTA **`nvngx_dlssg 310.9.16+`** automatically — zero stock file edits, zero self-repair, full RTX 40 4×/6× MFG unlocked.

### Requirements
- **GPU**: NVIDIA GeForce **RTX 40 Series** (verified on RTX 4090 Laptop GPU; also supports RTX 50 / 30 / 20)
- **Driver**: NVIDIA Game Ready Driver **617.14+** (verified on **621.47**)
- **OS**: Windows 10 / 11 (64-bit), Wuthering Waves PC client (DX12)

### Quick Start
1. **Close Wuthering Waves completely.**
2. Double-click **`1_Install.bat`** (or run `powershell -ExecutionPolicy Bypass -File scripts\install.ps1`).
   - Requests UAC elevation automatically if installed under `Program Files`.
   - Downloads & SHA-256 verifies **ReShade 6.9.1 Add-on**, **RenoDX DLSS 5 v6.5.3**, **Universal MFG Unlocker v1.8.1**, and (if not in `local\`) signed **NVIDIA `nvngx_dlssnr.dll` 310.9.16**.
   - Enables NVIDIA DRS `0x10E41E03 = 1` automatically.
3. Launch Wuthering Waves normally and enable **DLSS Super Resolution** + **DLSS Frame Generation** in Graphics Settings.
4. **In-game hotkeys**:
   - **`F7`** — Open ReShade / RenoDX DLSS 5 menu (laptop-friendly; replaces `Home`)
   - **`F6`** — Toggle DLSS 5 Neural Rendering live
   - **`Backspace`** — Open Universal MFG Unlocker menu (`2× / 3× / 4× / 6× / Dynamic`)
5. Run **`4_Check_Log.bat`** after launch to verify `ReShade.log` and `MFG-Unlocker\RTXMFG-Universal.status.json`.

### Utilities Included

| Script | Purpose |
| --- | --- |
| `1_Install.bat` | Full standalone install: ReShade 6.9.1 + RenoDX DLSS 5 v6.5.3 + `nvngx_dlssnr.dll` + Universal MFG Unlocker v1.8.1 (4× MFG) + NVIDIA DRS DLSS-FG override. |
| `2_Update_ReShade.bat` | One-click update of `dxgi.dll` to ReShade 6.9.1 Add-on without touching add-ons, MFG Unlocker, or configs. |
| `3_Uninstall_Restore.bat` | One-click removal of all deployed files and `MFG-Unlocker\` to restore a 100% stock game directory. |
| `4_Check_Log.bat` | Inspect both `ReShade.log` (DLSS 5 evaluation) and `MFG-Unlocker\RTXMFG-Universal.status.json` (4× MFG applied multiplier). |
| `5_Switch_MFG_Proxy.bat` | Switch MFG Unlocker proxy filename between `winmm.dll`, `version.dll`, and `d3d12.dll` if needed. |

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
- [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) — Legacy OptiScaler Pre-SR + MFG reference (`scripts/install_optiscaler_mfg.ps1`)
