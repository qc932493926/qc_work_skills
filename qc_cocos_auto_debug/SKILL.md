---
name: qc_cocos_auto_debug
author: qc
description: Cocos Creator 游戏自动化调试技能。当用户需要修改代码、刷新资源、自动化测试游戏功能时触发。实现「修改代码 → 刷新资源 → 浏览器断言 → 日志验证」的完整闭环。适用于 UI 交互测试、状态机调试、window API 验证和功能迭代。
---

# Cocos Creator 自动化调试技能

## 环境检测

**使用本技能前，自动执行以下检测：**

### 1. chrome-devtools MCP

```bash
cat ~/.claude/settings.json | grep -A5 "chrome-devtools"
```

未就绪时提示：
```
⚠️ chrome-devtools MCP 未就绪
1. npm i chrome-devtools-mcp@latest -g
2. chrome-devtools start --headless false
3. 重启 Claude Code
```

### 2. Cocos Creator MCP

调用 `mcp__cocos-creator__debug_debug_system` 验证连接。

未就绪时提示：
```
⚠️ Cocos Creator MCP 未就绪
1. 打开 Cocos Creator 编辑器
2. 编辑器菜单启用 MCP 服务器
3. 确认项目已加载
```

### 3. 预览服务

```bash
curl -s -o /dev/null -w "%{http_code}" http://localhost:7456 || echo "failed"
```

未就绪时提示：
```
⚠️ Cocos 预览服务未运行
请在 Cocos Creator 编辑器中点击 Play 启动预览
```

**三项全部就绪后才能继续。**

---

## 工作流

```
修改代码 → 刷新资源 → 打开预览 → 快照定位 → 交互/断言 → 检查日志
    ▲                                                          │
    └──────────────── 发现问题，修复代码 ───────────────────────┘
```

**写代码前：** 触发 `/qc_cocos_creator_3x_cn` 确认 CC 3.8 API 合规（import 路径、生命周期、节点操作）。

---

## 工具速查

| 操作 | MCP 工具 |
|------|---------|
| 刷新资源 | `mcp__cocos-creator__assetAdvanced_asset_system { action: "refresh" }` |
| 打开预览 | `mcp__chrome-devtools__browser_navigate { url: "http://localhost:7456" }` |
| 等待元素 | `mcp__chrome-devtools__browser_wait_for { text: "Spin", time: 10 }` |
| 获取快照（含 uid）| `mcp__chrome-devtools__browser_snapshot` |
| 点击元素 | `mcp__chrome-devtools__browser_click { ref: "uid" }` |
| 输入文本 | `mcp__chrome-devtools__browser_type { ref: "uid", text: "..." }` |
| 执行 JS 断言 | `mcp__chrome-devtools__browser_evaluate_script { function: "() => ..." }` |
| 截图 | `mcp__chrome-devtools__browser_take_screenshot` |
| 查看错误日志 | `mcp__chrome-devtools__browser_console_messages { level: "error" }` |
| 查看所有日志 | `mcp__chrome-devtools__browser_console_messages { level: "log" }` |

---

## 标准调试步骤

```
1. 修改代码（触发 /qc_cocos_creator_3x_cn 确认合规）
2. mcp__cocos-creator__assetAdvanced_asset_system → refresh
3. mcp__chrome-devtools__browser_navigate → http://localhost:7456
4. mcp__chrome-devtools__browser_wait_for → { text: "Spin", time: 10 }
5. mcp__chrome-devtools__browser_snapshot          ← 获取 uid
6. browser_click / browser_type / browser_evaluate ← 交互或断言
7. mcp__chrome-devtools__browser_take_screenshot   ← 截图辅助确认
8. browser_console_messages { level: "error" }     ← 确认无错误
9. 发现问题 → 修复代码 → 回到步骤 2
```

---

## 注意事项

- **先快照再交互**：uid 每次页面变化后会变，交互前必须重新 snapshot
- **断言优先于截图**：`browser_evaluate_script` 返回精确值，截图只做辅助确认
- **每轮结束必查错误日志**：`browser_console_messages { level: "error" }`
- **刷新资源必须在代码修改后立即执行**：否则浏览器预览还是旧代码

---

## 核心概念：Prefab 与 Presenter 的关系

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Prefab 与 Presenter 的关系                            │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  【Prefab 资源】= 节点树 + Cocos 内置组件                                     │
│  · 只有 Sprite、Label、Button 等 Cocos 内置组件                              │
│  · 没有 TypeScript 脚本挂载在上面！                                          │
│  · Prefab 是"数据"，描述节点结构                                             │
│                                                                             │
│  【Presenter 实例】= 代码中 new 出来的类实例                                 │
│  · 继承自 UIBasePresenter                                                   │
│  · 管理 binding()/fadeIn()/fadeOut() 生命周期                               │
│  · 不是"挂载"在节点上，而是持有节点的引用                                     │
│                                                                             │
│  【UIBindingGroup】= 编辑器辅助工具（完全可选）                              │
│  · 用于在编辑器中给节点起别名                                               │
│  · 没有它一样能用 getChildByName() 替代                                      │
│                                                                             │
│  【调用流程】                                                               │
│  UISys.getPresenter(MyPresenter, 'ui/xxx')                                  │
│       ├── 1. new MyPresenter()  ← 创建代码实例                              │
│       ├── 2. 加载 Prefab 资源                                                │
│       ├── 3. instantiate() 克隆节点树                                        │
│       ├── 4. 调用 binding(rootNode)  ← 绑定节点引用                          │
│       └── 返回 presenter 实例（已缓存）                                      │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 节点绑定方式

**推荐使用 `getChildByName`** 而不是 `UIBindingGroup`：

```typescript
// ✅ 推荐方式：getChildByName（简单、直接）
protected async binding(rootNode: Node): Promise<void> {
    this.closeBtn = rootNode.getChildByName("close_btn");
    this.addBalanceBtn = rootNode.getChildByName("add_balance_btn");
    const balanceLabelNode = rootNode.getChildByName("balance_label");

    if (this.closeBtn) {
        this.closeBtn.on(Button.EventType.CLICK, this.hide, this);
    }
    if (balanceLabelNode) {
        this.balanceLabel = balanceLabelNode.getComponent(Label);
    }
}
```

**原因**：
- `UIBindingGroup` 需要在编辑器中手动配置，步骤繁琐
- `getChildByName` 直接在代码中获取，不易出错
- `binding()` 执行时节点树已完整克隆，只是还没添加到场景，可以直接获取子节点

---

## 内置默认 UI 资源

Cocos Creator 内置了一套默认 UI 资源，位于：
```
C:\ProgramData\cocos\editors\Creator\3.8.8\resources\resources\3d\engine\editor\assets\default_ui\
```

**常用资源：**

| 文件名 | 用途 |
|--------|------|
| `default_btn_normal.png` | 按钮正常状态 |
| `default_btn_pressed.png` | 按钮按下状态 |
| `default_btn_disabled.png` | 按钮禁用状态 |
| `default_panel.png` | 面板背景 |
| `default_sprite.png` | 通用精灵 |
| `default_editbox_bg.png` | 输入框背景 |
| `default_toggle_normal.png` | 切换按钮正常 |
| `default_toggle_checkmark.png` | 切换按钮选中 |

**在编辑器中使用：**
1. 打开 Cocos Creator 编辑器
2. 在资源管理器中右键 → 「导入」→ 选择上述文件夹
3. 或者直接在编辑器中搜索 `default_btn_normal` 等名称

**代码中引用内置资源路径：**
```typescript
// db://internal/ 是 Cocos 内置资源的路径前缀
const btnNormalPath = "db://internal/default_btn_normal.png";
```

---

## 项目配置

| 项目 | 值 |
|------|----|
| 引擎 | Cocos Creator 3.x |
| 预览地址 | `http://localhost:7456` |
| 主入口 | `assets/scripts/common/Main.ts` |
| 游戏场景 | `assets/scene/game.scene` |
| 状态机 | `LaunchState → LoginState → LobbyState → GameState` |
| 内置 UI 资源 | `C:\ProgramData\cocos\editors\Creator\3.8.8\resources\resources\3d\engine\editor\assets\default_ui\` |
