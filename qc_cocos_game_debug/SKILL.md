---
name: qc_cocos_game_debug
author: qc
description: 'Cocos Creator 游戏自动化调试技能。用于在 Agent 中自动修改代码、刷新资源、打开浏览器预览、自动化测试游戏交互。当用户提到"调试游戏"、"自动化测试"、"浏览器调试"、"Cocos 预览"、"chrome devtools"、"打开游戏测试"或需要完整的代码修改→预览→测试闭环时触发。包含 Chrome 调试配置、chrome-devtools-mcp 安装、VSCode Chrome 调试设置、以及完整的自动化工作流。'
---

# Cocos Game Debug Skill

本技能实现 **代码修改 → 刷新资源 → 浏览器预览 → 自动化测试 → 日志分析** 的完整闭环。

## 前置要求

### 1. Cocos Creator 配置 Chrome 调试

在开始使用本技能前，必须完成 Chrome 和 VSCode 的调试配置：

**步骤：**

1. **Chrome 开启远程调试**
   - 关闭所有 Chrome 窗口
   - 在命令行执行：
   ```bash
   # Windows
   "C:\Program Files\Google\Chrome\Application\chrome.exe" --remote-debugging-port=9222

   # 或 Cocos Creator 设置中启用
   # 菜单: 开发者 → VSCode 工作流 → 启动 Chrome 调试
   ```

2. **VSCode 安装 Chrome 调试插件**
   - 安装 `Chrome` 扩展（作者：Microsoft）

3. **配置 launch.json**
   - 在 VSCode 中打开项目
   - 按 `F1` → 输入 "Launch Chrome" → 选择 "Open 'launch.json'"
   - 添加配置：
   ```json
   {
     "version": "0.2.0",
     "configurations": [
       {
         "type": "chrome",
         "request": "launch",
         "name": "Cocos Creator Preview",
         "url": "http://localhost:7456",
         "webRoot": "${workspaceFolder}",
         "sourceMaps": true,
         "sourceMapPathOverrides": {
           "webpack://${workspaceFolder}/./src/*": "${workspaceFolder}/src/*"
         }
       }
     ]
   }
   ```

4. **设置断点**
   - 在 VSCode 中打开 TS/JS 文件
   - 点击行号左侧设置断点

5. **启动调试**
   - 在 VSCode 中按 `F5` 或点击绿色三角
   - Chrome 将以调试模式打开 `http://localhost:7456`

### 2. 安装 chrome-devtools-mcp

```bash
# 安装全局包
npm i chrome-devtools-mcp@latest -g

# 验证安装
chrome-devtools status
```

## 安装步骤

### 1. 启动 Chrome DevTools 服务

```bash
# 有头模式（显示浏览器窗口）- 推荐调试时使用
chrome-devtools start --headless false

# 无头模式（后台运行，适合 CI/自动化）
chrome-devtools start
```

### 2. 验证服务

```bash
chrome-devtools status
# 输出: chrome-devtools-mcp daemon is running.
```

## 常用命令

### 页面管理
```bash
chrome-devtools list_pages              # 列出所有页面
chrome-devtools new_page "url"          # 打开新页面
chrome-devtools select_page 1           # 切换页面
chrome-devtools close_page 1            # 关闭页面
```

### 导航操作
```bash
chrome-devtools navigate_page --url "http://localhost:7456"  # 导航到 URL
chrome-devtools navigate_page --type "reload"                # 刷新页面
chrome-devtools navigate_page --type "back"                  # 后退
```

### 页面检查
```bash
chrome-devtools take_snapshot           # 获取页面快照（用于定位元素）
chrome-devtools take_screenshot         # 截图当前视口
chrome-devtools take_screenshot --fullPage true  # 截图整页
```

### 元素交互
```bash
chrome-devtools click "uid"             # 点击元素
chrome-devtools fill "uid" "text"       # 输入文本
chrome-devtools hover "uid"             # 悬停
chrome-devtools drag "from_uid" "to_uid"  # 拖拽
```

### 调试功能
```bash
chrome-devtools list_console_messages   # 查看控制台日志
chrome-devtools list_console_messages --types error  # 只看错误
chrome-devtools evaluate_script "() => document.title"  # 执行 JS
chrome-devtools list_network_requests    # 查看网络请求
```

## 完整工作流程

```
┌─────────────────────────────────────────────────────────────────┐
│                     自动化调试闭环                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  1. 修改代码 (Edit/Write)                                        │
│         │                                                        │
│         ▼                                                        │
│  2. 刷新 Cocos 资源                                              │
│      mcp__cocos-creator → asset_system → action: "refresh"       │
│         │                                                        │
│         ▼                                                        │
│  3. 打开浏览器预览                                                │
│      chrome-devtools navigate_page --url "http://localhost:7456"  │
│         │                                                        │
│         ▼                                                        │
│  4. 获取页面结构                                                  │
│      chrome-devtools take_snapshot                               │
│         │                                                        │
│         ▼                                                        │
│  5. 自动化交互测试                                                │
│      chrome-devtools click "uid"  # 点击按钮                     │
│         │                                                        │
│         ▼                                                        │
│  6. 分析结果                                                     │
│      chrome-devtools list_console_messages                       │
│      chrome-devtools take_screenshot                             │
│         │                                                        │
│         ▼                                                        │
│  7. 有问题？ → 根据日志修改代码 → 重复流程                        │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 典型调试场景

### 场景 1: 点击 Spin 按钮触发游戏

```bash
# 1. 导航到游戏页面
chrome-devtools navigate_page --url "http://localhost:7456"

# 2. 获取页面结构，找到 Spin 按钮的 uid
chrome-devtools take_snapshot

# 3. 假设 Spin 按钮 uid=3_2，点击它
chrome-devtools click "3_2"

# 4. 查看控制台日志
chrome-devtools list_console_messages

# 5. 截图确认结果
chrome-devtools take_screenshot
```

### 场景 2: 调试游戏状态变化

```bash
# 1. 导航到游戏页面
chrome-devtools navigate_page --url "http://localhost:7456"

# 2. 执行 JS 获取游戏状态
chrome-devtools evaluate_script "() => window.gameState"

# 3. 点击某个按钮
chrome-devtools click "uid"

# 4. 再次检查状态
chrome-devtools evaluate_script "() => window.gameState"

# 5. 查看控制台是否有错误
chrome-devtools list_console_messages --types error
```

### 场景 3: 完整调试循环

```bash
# 假设需要调试 Spin 按钮点击后无响应的问题

# Step 1: 导航并获取初始状态
chrome-devtools navigate_page --url "http://localhost:7456"
chrome-devtools list_console_messages  # 记录初始日志

# Step 2: 找到 Spin 按钮并点击
chrome-devtools take_snapshot  # 找到 Spin 按钮 uid
chrome-devtools click "uid_of_spin_button"

# Step 3: 等待一下让游戏响应
sleep 2  # 或使用 chrome-devtools wait_for

# Step 4: 检查控制台是否有新错误
chrome-devtools list_console_messages

# Step 5: 截图看游戏画面是否有变化
chrome-devtools take_screenshot

# Step 6: 根据日志定位问题
# 如果有错误：根据错误信息修改代码
# 如果没错误：检查元素是否真的被点击了
```

## 元素定位说明

`take_snapshot` 返回页面结构，每个元素有 `uid`，格式如 `1_0`, `1_1`, `3_2` 等。

**示例快照：**
```
uid=1_0 RootWebArea "功夫猛虎" url="http://localhost:7456/"
  uid=1_1 generic
    uid=1_2 StaticText "Design Resolution (630X1120)"
  uid=1_3 button "Rotate"
  uid=1_14 button "Show FPS"
  uid=1_17 button "Pause"
  uid=1_18 Canvas
```

**如何找到目标元素：**
1. 执行 `take_snapshot`
2. 找到目标元素的 uid
3. 使用 `click "uid"` 或 `fill "uid" "text"`

## 快捷命令汇总

| 功能 | 命令 |
|------|------|
| 启动服务 | `chrome-devtools start --headless false` |
| 停止服务 | `chrome-devtools stop` |
| 打开游戏 | `chrome-devtools navigate_page --url "http://localhost:7456"` |
| 获取页面结构 | `chrome-devtools take_snapshot` |
| 点击元素 | `chrome-devtools click "uid"` |
| 查看日志 | `chrome-devtools list_console_messages` |
| 截图 | `chrome-devtools take_screenshot` |
| 执行 JS | `chrome-devtools evaluate_script "() => ..."` |

## 注意事项

1. **uid 会变化**：页面刷新或 DOM 变化后，uid 会重新生成。每次操作前建议重新 `take_snapshot`

2. **等待元素**：如果点击失败，可能元素还未加载，可使用 `wait_for` 等待

3. **无头 vs 有头**：
   - 调试时用 `--headless false`（有头模式）
   - CI/自动化脚本用 `--headless`（无头模式）

4. **Chrome 调试端口**：确保 Chrome 开启了 `--remote-debugging-port=9222`

5. **结合 VSCode 断点**：复杂调试建议：
   - 使用 VSCode 断点调试逻辑
   - 使用 chrome-devtools 自动化 UI 交互
