# fix-ms-gamingoverlay

一个用于排查和消除 Windows 10/11 启动游戏（如《英雄联盟》LOL 等）时弹出 **“获取打开此 'ms-gamingoverlay' 链接的应用”** 提示框的 Agent Skill。

## 为什么会出现这个弹窗？

当系统卸载了 **Xbox Game Bar**（`Microsoft.XboxGamingOverlay`），但 Windows 注册表中的 GameDVR / Game Bar 触发器仍处于开启状态时，启动游戏会触发 `ms-gamingoverlay:` 协议并因找不到处理程序而弹出 Microsoft Store 提示框。

## 本 Skill 做什么？

1. **只读诊断**：检查 `XboxGamingOverlay` 安装状态、GameDVR / Game Bar 注册表开关及 `ms-gamingoverlay` 协议注册情况。
2. **确认修复方案**：在修改系统前与用户确认是关闭触发器还是重装 Xbox Game Bar，以及是否启用协议静默兜底。
3. **无提权安全修复**：仅修改当前用户注册表（`HKCU`），无需管理员权限，保留 Windows 游戏模式（Game Mode）不受影响；静默兜底使用系统自带无窗口进程 `systray.exe`，不会闪黑框。
4. **即时验证与一键还原**：内置检查与 `Restore` 还原模式，随时可恢复原状。

## 目录结构

```text
fix-ms-gamingoverlay/
├── README.md
├── SKILL.md
└── scripts/
    └── fix-gamingoverlay.ps1
```

## 安装为 Agent Skill

### Antigravity（全局）
将本目录复制到 `~/.gemini/config/skills/fix-ms-gamingoverlay/`（Windows 路径为 `%USERPROFILE%\.gemini\config\skills\fix-ms-gamingoverlay\`）。

### 项目级（通用 `.agents/skills/`）
将本目录复制到项目的 `.agents/skills/fix-ms-gamingoverlay/` 下即可。

## 手动使用脚本（不依赖 Agent）

在 Windows PowerShell 中执行：

```powershell
# 1. 只读诊断
powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Check

# 2. 彻底消除弹窗（推荐：关闭 GameDVR/GameBar + 注册静默协议兜底）
powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Apply

# 3. 最小改动（仅关闭 GameDVR/GameBar 开关）
powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action ApplyMinimal

# 4. 一键还原全部改动
powershell -ExecutionPolicy Bypass -File .\scripts\fix-gamingoverlay.ps1 -Action Restore
```
