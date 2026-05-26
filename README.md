# Skills 目录说明

本目录（`%USERPROFILE%\.claude\skills\`）用于 **Agent 发现技能**，不存放实体文件。

## 规范

- **实体目录（唯一来源）**：`C:\Users\qinchao\.agents\skills\<skill-name>\`
- **本目录**：每个技能应为指向 `.agents\skills\<skill-name>` 的 **符号链接** 或目录联结（Junction）
- **禁止**：直接在本目录复制/新建完整的技能实体（会导致与 `.agents` 分叉）

## 新增技能

1. 在 `.agents\skills\<skill-name>\` 编写 `SKILL.md`
2. 创建 symlink：

```powershell
New-Item -ItemType SymbolicLink `
  -Path "$env:USERPROFILE\.claude\skills\<skill-name>" `
  -Target "$env:USERPROFILE\.agents\skills\<skill-name>"
```

若 SymbolicLink 权限不足：

```cmd
mklink /J "%USERPROFILE%\.claude\skills\<skill-name>" "%USERPROFILE%\.agents\skills\<skill-name>"
```

详见 `skill-creator` 技能中的「QC 技能发布规范」章节。
