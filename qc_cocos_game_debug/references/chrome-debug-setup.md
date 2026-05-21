# Cocos Creator Chrome 调试配置

本文档详细说明如何配置 Chrome + VSCode 进行 Cocos Creator 游戏的断点调试。

## 方案一：Chrome 远程调试模式

### 步骤 1: 启动带调试端口的 Chrome

**Windows:**

```bash
# 方式 1: 命令行启动
"C:\Program Files\Google\Chrome\Application\chrome.exe" --remote-debugging-port=9222

# 方式 2: 如果 Cocos Creator 已配置，可通过菜单启动
# Cocos Creator → 开发者 → 启动 Chrome 调试
```

### 步骤 2: 验证 Chrome 调试端口

打开浏览器访问: http://localhost:9222/json

应该能看到 JSON 格式的页面信息。

### 步骤 3: VSCode 配置

#### 安装 Chrome 调试插件

在 VSCode 扩展商店搜索 "Chrome"，安装 Microsoft 提供的 **Chrome Debugger** 插件。

#### 创建 launch.json

1. 在项目根目录创建 `.vscode/launch.json`
2. 添加以下配置:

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
      },
      "skipFiles": [
        "**/node_modules/**",
        "**/cocos2d-js-min.js"
      ]
    },
    {
      "type": "chrome",
      "request": "attach",
      "name": "Attach to Chrome",
      "url": "http://localhost:7456",
      "port": 9222,
      "webRoot": "${workspaceFolder}",
      "sourceMaps": true
    }
  ]
}
```

### 步骤 4: 设置断点

1. 在 VSCode 中打开游戏脚本文件 (`.ts` 或 `.js`)
2. 点击行号左侧设置断点（红色圆点）
3. 按 `F5` 启动调试

### 步骤 5: 开始调试

- 断点触发时，VSCode 会获得焦点
- 可以查看变量值、调用堆栈等
- `F10` 单步跳过，`F11` 单步进入，`Shift+F5` 停止调试

---

## 方案二：使用 Cocos Creator 内置调试

Cocos Creator 3.x 内置了调试功能:

1. **菜单路径**: 开发者 → VSCode 工作流 → 启动调试预览
2. 这会自动配置并启动 Chrome 调试会话

---

## 常见问题

### Q: 断点不生效？

**检查项:**
1. 确保 `sourceMaps` 开启
2. 确保 `webRoot` 指向项目根目录
3. 检查浏览器控制台是否有 Source Map 加载错误
4. 尝试清理浏览器缓存后重新加载

### Q: VSCode 断点变灰色（未验证）？

这通常意味着 Source Map 没有正确加载。检查:
1. 编译选项是否生成 `.map` 文件
2. `sourceMapPathOverrides` 配置是否正确

### Q: 如何调试小游戏子包？

如果是使用 AssetBundle 的小游戏，可能需要配置:
```json
"pathMapping": {
  "temp": "${workspaceFolder}/temp",
  "native": "${workspaceFolder}/temp/native"
}
```

---

## Chrome DevTools 调试技巧

即使没有配置 VSCode 断点，也可以使用 Chrome DevTools 调试:

1. 在 Chrome 中按 `F12` 打开开发者工具
2. 切换到 **Sources** 面板
3. 找到你的脚本文件
4. 设置断点
5. 触发代码执行

---

## 性能分析

Chrome DevTools 还支持性能分析:

1. 打开 DevTools (`F12`)
2. 切换到 **Performance** 面板
3. 点击录制按钮
4. 执行操作
5. 停止录制，分析火焰图

---

## 参考链接

- [Chrome DevTools Protocol](https://chromedevtools.github.io/devtools-protocol/)
- [VSCode Chrome Debugging](https://code.visualstudio.com/docs/nodejs/browser-debugging)
- [Cocos Creator 调试文档](https://docs.cocos.com/creator/manual/zh/scripting/debug.html)
