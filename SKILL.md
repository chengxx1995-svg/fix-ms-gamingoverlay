---
name: fix-ms-gamingoverlay
description: >-
  Diagnose, eliminate, and restore the Windows "You'll need a new app to open this ms-gamingoverlay link"
  (获取打开此'ms-gamingoverlay'链接的应用) popup when launching games such as League of Legends (LOL) on Windows 10/11.
  Use when a user sees an ms-gamingoverlay protocol popup, uninstalled Xbox Game Bar, or wants to disable
  GameDVR/Game Bar triggers without reinstalling Xbox Game Bar.
---

# Fix Windows `ms-gamingoverlay` Popup

## 适用场景

当用户在 Windows 10/11 上启动游戏（如《英雄联盟》LOL、Steam 游戏等）时，系统弹出：
- 中文：`获取打开此'ms-gamingoverlay'链接的应用` / `你的电脑没有可打开此链接的应用。请尝试在 Microsoft Store 中查找兼容应用。`
- 英文：`You'll need a new app to open this ms-gamingoverlay link`

根本原因通常是系统已卸载 **Xbox Game Bar**（`Microsoft.XboxGamingOverlay`），但注册表中的 GameDVR / Game Bar 触发开关仍为开启状态，或系统仍尝试调用 `ms-gamingoverlay:` 协议。

## 执行流程

### 1. 只读诊断（不修改系统）

先运行配套脚本的只读检查模式，确认本机现状：

```powershell
powershell -ExecutionPolicy Bypass -File "./scripts/fix-gamingoverlay.ps1" -Action Check
```

检查输出中的关键项：
- `XboxGamingOverlayInstalled`：是否安装了 Xbox Game Bar。
- `AppCaptureEnabled` / `GameDVR_Enabled`：GameDVR 是否仍开启。
- `UseNexusForGameBarEnabled` / `ShowStartupPanel`：Game Bar 快捷键与启动提示状态。
- `ProtocolHKCR` / `ProtocolHKCU`：`ms-gamingoverlay` 协议是否已注册处理程序。

### 2. 与用户确认修复方式

向用户简述诊断结果，并在修改系统配置前确认以下两项偏好：

1. **解决方向**
   - **关闭触发（推荐）**：不安装 Xbox Game Bar，通过当前用户注册表禁用 GameDVR / Game Bar 触发。
   - **重装应用**：如果用户平时需要 `Win+G` 录屏、性能监控或 Xbox 社交功能，引导其通过 Microsoft Store 安装 Xbox Game Bar（`ms-windows-store://pdp/?ProductId=9NZKPSTSNW4P`），无需执行禁用脚本。
2. **彻底程度**（选择“关闭触发”时）
   - **彻底模式（推荐，`-Action Apply`）**：关闭当前用户的 GameDVR / Game Bar 开关（保留 Windows 游戏模式），并注册 `HKCU\Software\Classes\ms-gamingoverlay` 静默兜底处理器（指向系统自带无窗口的 `systray.exe`），防止 Windows 11 更新或特定游戏继续拉起协议弹窗。
   - **最小改动模式（`-Action ApplyMinimal`）**：仅关闭当前用户的 GameDVR / Game Bar 注册表开关，不写入协议兜底项。

### 3. 执行修复

全部改动均限定在当前用户注册表（`HKCU`），**无需管理员权限**，不影响其他账户，也不影响 Windows 游戏模式（Game Mode）。

- 彻底模式（推荐）：
  ```powershell
  powershell -ExecutionPolicy Bypass -File "./scripts/fix-gamingoverlay.ps1" -Action Apply
  ```
- 最小改动模式：
  ```powershell
  powershell -ExecutionPolicy Bypass -File "./scripts/fix-gamingoverlay.ps1" -Action ApplyMinimal
  ```

### 4. 验证结果

1. 再次运行只读检查确认所有键值已写入：
   ```powershell
   powershell -ExecutionPolicy Bypass -File "./scripts/fix-gamingoverlay.ps1" -Action Check
   ```
2. 若使用了彻底模式，可实测触发一次协议以确认静默退出、无弹窗报错：
   ```powershell
   Start-Process 'ms-gamingoverlay:'
   ```
3. 提醒用户启动目标游戏（如 LOL）做最终实测验证，并在汇报中明确区分“已实测通过”与“待用户启动游戏验证”。

### 5. 一键还原

如果用户日后重新安装了 Xbox Game Bar 或希望撤销全部修改，运行：

```powershell
powershell -ExecutionPolicy Bypass -File "./scripts/fix-gamingoverlay.ps1" -Action Restore
```

## 安全约束

- 未经用户确认，不得直接修改注册表。
- 只操作 `HKCU` 当前用户配置，不修改 `HKLM` 全局策略，避免影响系统其他账户或触发不必要的 UAC 提权。
- 静默协议处理器优先使用 `C:\Windows\System32\systray.exe`（不存在时回退至 `rundll32.exe`），不要使用 `cmd.exe /c exit`，以免游戏启动时闪烁黑色控制台窗口。
