# GenerateImage Prompt 模板（浅色科普风格）

## 风格前缀（每张图必带）

```
Light popular-science infographic illustration, clean white or very light gray background, soft pastel color blocks (mint, sky blue, peach, lavender), flat vector design, friendly educational poster style, clear hierarchy, no dark theme, no 3D, no photorealistic textures.
```

## 风格后缀（每张图必带）

```
Readable Chinese labels for all main boxes and arrows, thin clean arrows, generous whitespace, 16:9 landscape aspect ratio, high contrast text, professional technical blog illustration quality.
```

## 布局词汇

| 意图 | 英文描述 |
|------|----------|
| 上下分层 | `top section`, `middle flow`, `bottom caption bar` |
| 左右双通道 | `left channel (soft blue-green)`, `right channel (soft orange)` |
| 决策菱形 | `diamond decision node labeled` |
| 虚线后备 | `dashed arrow labeled fallback` |
| 数据归属 | `two small cards at bottom explaining why two channels are needed` |

## 架构双通道模板（Cocos MCP 类）

将 `{TITLE}`、`{LEFT_LABEL}`、`{RIGHT_LABEL}`、`{BOTTOM_ITEMS}` 替换为实际内容：

```
Light popular-science infographic illustration, clean white background, soft pastel accents.

Title at top in Chinese: "{TITLE}".

Center flow: a rounded box "MCP Tools" at top, then a decision diamond "成功？" with yes arrow to green "返回结果" and no arrow through orange "fallback" to "scene-script" then to result.

Left panel (soft teal): labeled "{LEFT_LABEL}" — subtitle "静态场景文档 .scene". Items: Editor.Message.request, create-node, query-node-tree. Note: local _lpos, component config JSON.

Right panel (soft coral): labeled "{RIGHT_LABEL}" — subtitle "引擎 VM 运行时". Items: execute-scene-script, getNodeInfo, addComponent, setNodeProperty. Note: world position, live components, dynamic nodes.

Bottom bar (light gray): title "为什么不能只用一条通道" with three icon cards: {BOTTOM_ITEMS}.

Readable Chinese labels for all main boxes and arrows, 16:9 landscape, flat vector, no dark theme.
```

## 单通道流程图模板

```
Light popular-science infographic, white background, left-to-right flow with 4-6 rounded rectangles connected by arrows, soft blue gradient for process steps, one peach highlight for the critical step labeled "{HIGHLIGHT}". Chinese labels: {STEP_LABELS}. 16:9 landscape, flat vector.
```

## 反模式（避免写入 prompt）

- `dark navy background`, `neon cyberpunk`, `glowing HUD`（除非用户明确要求深色）
- `over 12 tiny boxes`（信息过载）
- 把 `scene.ts` 翻译成泛化描述（应保留文件名）

## 完整示例：Cocos MCP 双通道

```
Light popular-science infographic illustration, clean white background, soft pastel teal and coral panels.

Title at top in Chinese: "Cocos MCP 双通道架构".

Top: light purple rounded box "MCP 工具层" with subtitle create-node / getNodeInfo / setProperty.

Middle strategy row: step 1 "优先 Editor API" → diamond "成功？" → yes to checkmark "返回结果"; no to orange "fallback scene-script" → result.

Left teal panel "通道 A · Editor API": Scene document model, static .scene file, bullets scene.create-node, scene.query-node-tree, asset-db.query-assets. Small note: _lpos local coordinates.

Right coral panel "通道 B · scene.ts": Engine VM runtime, execute-scene-script cocos-mcp-server, bullets getNodeInfo getWorldPosition, addComponent, setNodeProperty.

Bottom three cards: 世界坐标 Transform chain; 组件活实例; 动态节点不在场景文件.

Readable Chinese labels, 16:9 landscape, flat vector educational poster, no dark theme.
```

Suggested filename: `cocos-mcp-dual-channel.png`
