---
name: codexbar-windows-setup
description: >-
  在 Windows（Windows 10/11）上自动安装配置 Win-CodexBar（nesszer/Win-CodexBar）托盘额度监控，
  启用内置简体中文，并配通 ChatGPT（Codex）、Antigravity（含 agy CLI 实时额度）与 Gemini 监控，
  同时避开 WinUI 3 崩溃、隔离桌面单实例锁、PowerShell 执行策略与 Gemini 个人账号 403 等常见坑。
  当用户要求安装 CodexBar、配置 AI 额度托盘监控、汉化 CodexBar 或换新电脑复用监控环境时使用本技能。
---

# Windows CodexBar（Win-CodexBar）一键安装与 AI 额度监控配置

本技能用于在新的 Windows 电脑上快速部署 **Win-CodexBar（[nesszer/Win-CodexBar](https://github.com/nesszer/Win-CodexBar)）**，完成内置简体中文切换，并配通 **ChatGPT（Codex）**、**Antigravity** 与 **Gemini** 的系统托盘额度监控。

> **跨平台提示**：官方原版 `steipete/CodexBar` 仅原生支持 macOS / Linux。若目标机器是 macOS / Linux，直接引导安装官方仓库 [steipete/CodexBar](https://github.com/steipete/CodexBar)；若是 Windows，优先使用本技能的 `nesszer/Win-CodexBar`（Tauri 2 + React + Rust 内核）。

---

## 核心避坑红线（务必遵守）

1. **优先选择 `nesszer/Win-CodexBar`，避免 WinUI 3 启动崩溃**：
   - 社区另一移植版 `dontcallmejames/CodexBar-Windows`（WinUI 3）在部分 Windows 11 Build 或非标准任务栏会话中，会在 `App.OnLaunched` 调用 `AppWindow.IsShownInSwitchers = false` 时抛出 `System.NotImplementedException: SetShownInSwitchers failed`，导致进程空转且无托盘图标。
   - `nesszer/Win-CodexBar` 基于 Tauri 2 + WebView2，自带简体中文 / 繁體中文，无需第三方汉化补丁。
2. **禁止从 Agent 隔离后台桌面直接拉起 GUI 应用**：
   - 在 Windows 上，Agent 终端命令可能运行在隔离的后台 Win32 桌面（非 `WinSta0\Default`），未连接用户的交互式任务栏（`Shell_TrayWnd`）。
   - 若从 Agent 终端直接启动 `codexbar.exe`，不仅托盘图标和窗口不会出现在用户屏幕上，还会占用单实例锁（`com.codexbar.desktop-siw`），导致用户自己点开始菜单也打不开。
   - **必须执行**：静默安装完成后，先终止可能由安装程序自动拉起的后台 `codexbar` 进程，再引导用户在自己的交互式桌面通过 **开始菜单 → CodexBar** 手动启动。
3. **禁止手动篡改或解密 `settings.json`**：
   - Win-CodexBar 的 `%APPDATA%\CodexBar\settings.json` 采用 Windows DPAPI（`codexbar.secure-file` / `windows-dpapi-user`）加密保护。语言、服务商开关和自启选项均应引导用户在应用设置界面中完成。
4. **PowerShell 执行策略兼容**：
   - 部分 Windows 机器默认禁止运行 `.ps1` 脚本（`npm.ps1`、`gemini.ps1` 会报 `PSSecurityException`）。调用 npm / 全局 CLI 时优先使用 `npm.cmd`、`gemini.cmd` 或在 `cmd` 中执行。
5. **变更前告知**：
   - 若用户全局规则要求变更前先出方案，先简要列出将要下载的仓库、写入目录与命令，经确认后再执行。

---

## 标准执行步骤

### 步骤 1：探测本机环境与已有安装

1. 检查系统版本、是否已安装旧版 `dontcallmejames.CodexBar` 或 `nesszer/Win-CodexBar`，以及本机 AI 凭证状态（仅检查文件存在性，**绝不读取或打印任何 Token/Cookie 明文**）：
   - `%USERPROFILE%\.codex\auth.json`（OpenAI Codex / ChatGPT 本地凭证）
   - `%LOCALAPPDATA%\Programs\antigravity\Antigravity.exe`（Antigravity 桌面端）
   - `%LOCALAPPDATA%\agy\bin\agy.exe`（Antigravity CLI）
   - `%USERPROFILE%\.gemini\oauth_creds.json`（Gemini CLI OAuth 凭证）
2. 若存在旧版且启动异常的 `dontcallmejames.CodexBar`，先结束 `CodexBar.WinUI` 进程并通过 `winget uninstall --id dontcallmejames.CodexBar --exact --silent` 卸载。

### 步骤 2：下载、校验并静默安装 `nesszer/Win-CodexBar`

直接运行本技能附带的自动化脚本 [install-codexbar-windows.ps1](./scripts/install-codexbar-windows.ps1)：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<SKILL_DIR>\scripts\install-codexbar-windows.ps1" -InstallAgy
```

> 若不需要安装 Antigravity CLI（`agy`），省略 `-InstallAgy` 即可。

脚本会自动完成以下操作：
1. 调用 GitHub Releases API 获取 `nesszer/Win-CodexBar` 最新正式版。
2. 精确匹配并下载 `CodexBar-<version>-Setup.exe` 及其对应的 `CodexBar-<version>-Setup.exe.sha256`（注意避免误匹配 `portable.exe.sha256`）。
3. 核验 SHA-256 哈希，不匹配立即中止。
4. 使用 Inno Setup 静默参数 `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-` 完成安装（默认安装至 `%LOCALAPPDATA%\Programs\CodexBar\codexbar.exe`）。
5. **自动清理后台残留进程**：等待安装落盘后检测并结束由安装程序在隔离桌面自动拉起的 `codexbar` 进程，释放单实例锁。
6. 若传入 `-InstallAgy`：
   - 当 `%LOCALAPPDATA%\agy\bin\agy.exe` 不存在时，执行官方安装脚本 `irm https://antigravity.google/cli/install.ps1 | iex`。
   - 调用 `agy.exe -p '/usage' --output-format json --print-timeout 25s` 验证是否已自动复用桌面端登录态并返回 `status: "SUCCESS"`。

### 步骤 3：引导用户在当前桌面手动启动并切换简体中文

提醒用户按顺序完成以下 3 步（耗时约 30 秒）：
1. **启动应用**：按 **`Win`** 键搜索 **`CodexBar`** 回车启动（或直接双击 `%LOCALAPPDATA%\Programs\CodexBar\codexbar.exe`）。
   - 启动后托盘图标会自动置顶显示（若折叠在右下角 `^` 中，拖到任务栏即可固定）；随时可按 **`Ctrl + Shift + U`** 呼出面板。
2. **切换简体中文**：右键托盘图标 → **Settings**（或面板按 **`Ctrl + ,`**）→ **General** → **Language** → 选择 **简体中文**（也支持 **繁體中文（臺灣）**）。
3. **开启开机自启**：在 **常规（General）** 中勾选 **开机自启（Start at login）**。

### 步骤 4：按需配置三大 AI 服务商监控

进入 **设置（`Ctrl + ,`）→ 服务商（Providers）**：

1. **ChatGPT（对应服务商：`Codex`）**
   - Win-CodexBar 将 ChatGPT 订阅额度统一归在 **`Codex`** 下。
   - 若本机已有 `%USERPROFILE%\.codex\auth.json`，打开 **Codex** 开关即可生效；也可按需在详情中开启 OpenAI Web 浏览器 Cookie。
2. **Antigravity（同时监控 Gemini 模型组 + Claude/GPT 模型组）**
   - 打开 **Antigravity** 开关后按 **`Ctrl + R`** 刷新。
   - 若提示 `offline` / `signed-in agy CLI was not found`，确认已安装 `%LOCALAPPDATA%\agy\bin\agy.exe`（Win-CodexBar 默认自动扫描此路径）。
   - 若 `agy` 尚未登录，请用户新开终端运行 `& "$env:LOCALAPPDATA\agy\bin\agy.exe"` 完成一次 Google 登录，再回 CodexBar 按 `Ctrl + R` 刷新。
3. **Gemini（独立服务商说明与 403 避坑）**
   - **重要**：
     - 在 `Win-CodexBar v0.70.0` 中，独立 `Gemini` 服务商仅支持本地 Gemini CLI（`~/.gemini/oauth_creds.json`）；支持 `gemini.google.com/usage` 网页 Cookie 的 `Gemini App (Web)` 通道需待后续正式版发布。
     - Google 已对**个人账号 / Google AI Pro / Ultra 账号**关闭 Gemini CLI 的 Cloud Code 额度接口（即便登录成功也会返回 **`403 Forbidden`**），仅企业/付费 **Gemini Code Assist** 账号可用。
   - **推荐策略**：
     - **个人账号**：直接用 **Antigravity** 监控 Gemini 模型组（5 小时 & 每周额度），在设置中关闭独立 `Gemini` 开关即可；待 Win-CodexBar 发布新版支持 `Gemini App (Web)` 后再按需开启。
     - **Gemini Code Assist 企业/付费账号**：若需要安装 Gemini CLI，可先安装 `OpenJS.NodeJS.LTS`，再用 `npm.cmd install -g @google/gemini-cli` 安装，最后让用户在**自己桌面的 `cmd`** 中运行 `gemini` 完成浏览器 OAuth 授权。

---

## 故障排查

遇到托盘不显示、Antigravity `offline`、Gemini `403 Forbidden`、PowerShell 脚本报错等问题时，请查阅 [references/troubleshooting.md](./references/troubleshooting.md)。

---

## 跨电脑迁移说明

在新电脑上将本技能仓库克隆到全局技能目录即可复用：

```powershell
git clone https://github.com/icelinnlin/codexbar-windows-setup.git "$env:USERPROFILE\.gemini\config\skills\codexbar-windows-setup"
```

随后在 Antigravity 中发送：**“使用 `codexbar-windows-setup` 帮我安装并配置 CodexBar 监控”** 即可自动执行全套流程。
