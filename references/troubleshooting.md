# Win-CodexBar Windows 常见问题排查

## 1. 启动后任务栏托盘看不到图标

### 情况 A：由 Agent 终端启动导致落在隔离后台桌面
- **现象**：进程存在（任务管理器可见 `codexbar.exe`），但桌面既无窗口也无托盘图标；且用户手动点开始菜单也无反应（单实例锁被后台进程占用）。
- **原因**：Agent 执行命令可能运行在隔离的 Win32 桌面（如 `WinSta0\exebox-*`），无法连接到交互式任务栏 `Shell_TrayWnd`。
- **解决**：
  1. 结束后台进程：`Stop-Process -Name 'codexbar' -Force`
  2. 由用户在当前桌面通过 **开始菜单 → CodexBar** 手动启动（或按 `Win + R` 运行 `%LOCALAPPDATA%\Programs\CodexBar\codexbar.exe`）。

### 情况 B：图标被折叠在 Windows 11 隐藏托盘区
- **解决**：点击任务栏右下角 **`^`**，将 **CodexBar** 图标直接拖到任务栏即可固定；或在 Windows **设置 → 个性化 → 任务栏 → 其他系统托盘图标** 中开启 **CodexBar Desktop**。

### 情况 C：之前安装的是 WinUI 3 版本（`dontcallmejames/CodexBar-Windows`）
- **现象**：`%TEMP%\codexbar-winui-crash.log` 中出现：
  ```text
  OnLaunched: System.NotImplementedException: 尚未实现
  SetShownInSwitchers failed.
     at Microsoft.UI.Windowing.AppWindow.set_IsShownInSwitchers(Boolean value)
  ```
- **解决**：卸载 `dontcallmejames.CodexBar`（`winget uninstall --id dontcallmejames.CodexBar --exact --silent`），改用本技能安装的 `nesszer/Win-CodexBar`。

---

## 2. Antigravity 显示 `offline`（提示 `signed-in agy CLI was not found`）

- **原因**：Win-CodexBar 未能直接从桌面端探测到实时额度，且本机未安装官方 `agy` CLI。
- **解决**：
  1. 在 PowerShell 运行官方安装命令：
     ```powershell
     irm https://antigravity.google/cli/install.ps1 | iex
     ```
     安装完成后二进制位于 `%LOCALAPPDATA%\agy\bin\agy.exe`（Win-CodexBar 自动扫描路径）。
  2. 验证是否已自动复用 Antigravity 桌面端登录态：
     ```powershell
     & "$env:LOCALAPPDATA\agy\bin\agy.exe" -p '/usage' --output-format json --print-timeout 25s
     ```
  3. 若提示未登录，在终端运行 `& "$env:LOCALAPPDATA\agy\bin\agy.exe"` 完成一次 Google 登录，再回到 CodexBar 按 **`Ctrl + R`** 刷新。

---

## 3. Gemini 报错 `Not logged in to Gemini` 或 `Gemini API returned 403 Forbidden`

- **`Not logged in to Gemini`**：
  - `Win-CodexBar v0.70.0` 的独立 `Gemini` 服务商默认且仅读取 `~/.gemini/oauth_creds.json`（Gemini CLI 凭证）。
  - 网页版 `Gemini App`（`gemini.google.com/usage` Cookie）通道需待 `v0.70.0` 之后的正式版发布。
- **`Gemini API returned 403 Forbidden`**：
  - 说明 Gemini CLI 登录本身已成功，但 Google 已对**个人账号 / Google AI Pro / Ultra 账号**下线了 Cloud Code 消费级额度查询接口，服务端会直接返回 `403 Forbidden`。
  - **推荐做法**：个人账号直接看 **Antigravity** 面板（已包含 Gemini 模型组的 5 小时 & 每周额度），并在 CodexBar 设置中关闭独立 `Gemini` 开关；仅企业/付费 **Gemini Code Assist** 账号适合使用 Gemini CLI 通道。

---

## 4. PowerShell 运行 `npm` / `gemini` 提示禁止运行脚本

- **现象**：`File ...\npm.ps1 cannot be loaded because running scripts is disabled on this system.`
- **解决**：
  - 在 PowerShell 中直接调用 `.cmd` 版本：`npm.cmd`、`gemini.cmd`；
  - 或按 `Win + R` 输入 `cmd` 打开命令提示符，直接运行 `npm`、`gemini`。

---

## 5. 日志与配置目录速查

- **安装目录**：`%LOCALAPPDATA%\Programs\CodexBar\codexbar.exe`
- **运行日志**：`%APPDATA%\CodexBar\logs\codexbar-desktop.log`
- **加密配置**：`%APPDATA%\CodexBar\settings.json`（Windows DPAPI 加密，请通过应用内 **设置 `Ctrl + ,`** 修改，勿手动编辑）
- **全局快捷键**：`Ctrl + Shift + U`（呼出/收起托盘面板）、`Ctrl + R`（刷新）、`Ctrl + ,`（设置）
