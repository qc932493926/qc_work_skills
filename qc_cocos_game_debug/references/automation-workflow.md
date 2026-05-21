# 自动化调试工作流

本文档描述如何使用 chrome-devtools-mcp 实现游戏自动化调试闭环。

## 工作流概览

```
┌────────────────────────────────────────────────────────────────────┐
│                      完整调试闭环                                    │
├────────────────────────────────────────────────────────────────────┤
│                                                                     │
│   ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐    │
│   │ 修改代码  │───▶│ 刷新资源 │───▶│ 打开预览 │───▶│ 获取结构 │    │
│   └──────────┘    └──────────┘    └──────────┘    └──────────┘    │
│        │                                                │           │
│        │                                                ▼           │
│        │                                         ┌──────────┐       │
│        │                                         │ 交互测试 │       │
│        │                                         └──────────┘       │
│        │                                              │            │
│        │                                              ▼            │
│        │                                         ┌──────────┐       │
│        └─────────────────────────────────────────│ 分析结果 │       │
│                                                  └──────────┘       │
│                                                        │            │
│                                                        ▼            │
│                                                  ┌──────────┐       │
│                                                  │ 有问题？ │       │
│                                                  └───┬──────┘       │
│                                                      │ 是          │
│                                                      └──────────────┘
└────────────────────────────────────────────────────────────────────┘
```

## 步骤详解

### 步骤 1: 修改代码

使用 Edit/Write 工具修改游戏代码。

### 步骤 2: 刷新 Cocos 资源

```bash
# 使用 MCP 调用 Cocos Creator 刷新资源
mcp__cocos-creator → asset_system → action: "refresh"
```

### 步骤 3: 打开浏览器预览

```bash
chrome-devtools navigate_page --url "http://localhost:7456"
```

### 步骤 4: 获取页面结构

```bash
chrome-devtools take_snapshot
```

输出示例:
```
uid=1_0 RootWebArea "功夫猛虎" url="http://localhost:7456/"
  uid=1_1 generic
    uid=1_2 StaticText "Design Resolution (630X1120)"
  uid=1_3 button "Rotate"
  uid=1_14 button "Show FPS"
  uid=1_17 button "Pause"
  uid=1_18 Canvas
```

### 步骤 5: 自动化交互

```bash
# 点击按钮
chrome-devtools click "uid"

# 填写表单
chrome-devtools fill "uid" "text"

# 悬停
chrome-devtools hover "uid"
```

### 步骤 6: 分析结果

```bash
# 查看控制台日志
chrome-devtools list_console_messages

# 过滤错误
chrome-devtools list_console_messages --types error

# 截图确认
chrome-devtools take_screenshot

# 执行 JS 检查状态
chrome-devtools evaluate_script "() => window.gameState"
```

## 典型场景

### 场景: 调试 Spin 按钮点击

**目标**: 测试点击 Spin 按钮后游戏是否正常响应

**步骤**:

```bash
# 1. 打开游戏
chrome-devtools navigate_page --url "http://localhost:7456"

# 2. 记录初始控制台日志
chrome-devtools list_console_messages

# 3. 获取页面结构，找到 Spin 按钮
chrome-devtools take_snapshot
# 假设 Spin 按钮 uid=3_2

# 4. 点击 Spin
chrome-devtools click "3_2"

# 5. 等待游戏响应（滚动动画等）
sleep 3

# 6. 查看是否有新错误
chrome-devtools list_console_messages

# 7. 截图看结果
chrome-devtools take_screenshot
```

**判断标准**:
- 无 error 级别日志
- 截图显示转轮在滚动或有中奖动画
- 控制台显示游戏状态变化（如 `bet`, `spin` 等日志）

### 场景: 调试 UI 按钮不响应

**目标**: 检查为什么点击某个按钮没有反应

**步骤**:

```bash
# 1. 打开游戏
chrome-devtools navigate_page --url "http://localhost:7456"

# 2. 获取页面结构
chrome-devtools take_snapshot

# 3. 点击目标按钮
chrome-devtools click "target_uid"

# 4. 立即检查控制台
chrome-devtools list_console_messages --types error

# 5. 如果没有错误，执行 JS 检查按钮状态
chrome-devtools evaluate_script "() => {
  const btn = document.querySelector('target_selector');
  return {
    disabled: btn.disabled,
    display: getComputedStyle(btn).display,
    visibility: getComputedStyle(btn).visibility
  };
}"
```

## 批量测试

对于需要多次重复的测试，可以写脚本:

```bash
#!/bin/bash
# test_spin.sh

chrome-devtools navigate_page --url "http://localhost:7456"
chrome-devtools take_snapshot

# 执行 10 次 Spin
for i in {1..10}; do
  echo "=== Spin $i ==="
  chrome-devtools click "spin_button_uid"
  sleep 3
  chrome-devtools take_screenshot --filePath "spin_$i.png"
  chrome-devtools list_console_messages --types error
done
```

## 日志分析

### 常见日志级别

| 级别 | 含义 | 颜色 |
|------|------|------|
| log | 普通信息 | 白色 |
| info | 提示信息 | 蓝色 |
| warn | 警告 | 橙色 |
| error | 错误 | 红色 |

### Cocos 游戏常见日志

```
# FSM 状态转换
[FSM][啟動] *** 進入 LaunchState onEnterProcess ***
[FSM][登入] *** 進入 LoginState onEnterProcess ***
[FSM][大廳] *** 進入 LobbyState onEnterProcess ***
[FSM][遊戲] *** 進入 GameState onEnterProcess ***

# 初始化
Init Base: X.XX ms
Init Infrastructure: X.XX ms
Init SubSystem: X.XX ms
Init Project: X.XX ms

# 游戏逻辑
spin result: {...}
win amount: XXXX
```

### 错误排查

1. **404 资源加载失败**
   - 检查 `zipbundle.json` 是否存在
   - 检查 AssetBundle 路径是否正确

2. **FSM 状态异常**
   - 检查状态转换逻辑
   - 查看 `onEnterProcess` / `onLeaveProcess` 日志

3. **游戏逻辑错误**
   - 查看 `error` 级别日志
   - 使用 `evaluate_script` 检查游戏状态对象

## 集成 VSCode 断点调试

复杂问题建议结合 VSCode 断点:

1. 在 VSCode 设置断点
2. 通过 chrome-devtools 触发代码
3. VSCode 会自动停在断点处
4. 可以查看变量、调用堆栈等

配置参考: `references/chrome-debug-setup.md`
