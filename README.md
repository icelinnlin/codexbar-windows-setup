# codexbar-windows-setup

Windows 10/11 一键安装配置 **Win-CodexBar（[nesszer/Win-CodexBar](https://github.com/nesszer/Win-CodexBar)）** 系统托盘 AI 额度监控的可复用 Agent Skill，内置简体中文引导与 **ChatGPT（Codex） / Antigravity / Gemini** 完整避坑流程。

## 功能特性

- **自动拉取并校验最新安装包**：从 `nesszer/Win-CodexBar` GitHub Releases 自动下载最新 `Setup.exe` 与对应 `.sha256` 校验文件，校验通过后静默安装。
- **避开隔离桌面与单实例锁坑**：安装后自动清理后台隔离桌面残留的 `codexbar` 进程，确保用户在桌面手动启动后托盘图标正常显示并置顶。
- **内置简体中文与自启引导**：无需外部汉化包，直接在设置中切换 **简体中文 / 繁體中文（臺灣）** 与开机自启。
- **一键配通 Antigravity 实时额度**：可选自动安装官方 **Antigravity CLI（`agy`）** 至 `%LOCALAPPDATA%\agy\bin\agy.exe` 并验证 `/usage` 实时额度（覆盖 Gemini 模型组 + Claude/GPT 模型组）。
- **清晰处理 Gemini 403 与 PowerShell 执行策略**：明确区分个人账号（优先走 Antigravity 监控或等新版 Web 通道）与 Gemini Code Assist 企业账号，规避 `.ps1` 拦截报错。

## 换新电脑快速复用

### Windows（PowerShell）

```powershell
git clone https://github.com/icelinnlin/codexbar-windows-setup.git "$env:USERPROFILE\.gemini\config\skills\codexbar-windows-setup"
```

克隆完成后，打开 Antigravity 并发送：

> 使用 `codexbar-windows-setup` 帮我安装并配置 CodexBar 额度监控

也可直接运行附带脚本一键安装 Win-CodexBar 与 `agy` CLI：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.gemini\config\skills\codexbar-windows-setup\scripts\install-codexbar-windows.ps1" -InstallAgy
```

## 目录结构

```text
codexbar-windows-setup/
├── SKILL.md                              # Antigravity Skill 主指令
├── README.md                             # 跨电脑复用说明
├── scripts/
│   └── install-codexbar-windows.ps1      # Windows 一键下载、校验、静默安装与 agy 核验脚本
└── references/
    └── troubleshooting.md                # 托盘不显示、SetShownInSwitchers、Gemini 403 等排查指南
```
