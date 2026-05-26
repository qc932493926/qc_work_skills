---
name: qc-cursor-image-diagram
description: |
  Generates light popular-science architecture and flow diagrams using Cursor's built-in GenerateImage tool (not Mermaid, not external APIs). Use whenever the user asks for 生图、生成图片、架构图、示意图、科普风格、imagegenerate、GenerateImage, or wants a visual diagram instead of Mermaid/code blocks—even if they only describe a system architecture and say "画出来" or "做成图". Prefer this skill over minimax-architecture-diagram unless the user explicitly requests Minimax, MiniMax API, or external image API. After explaining complex technical architecture, proactively offer to generate a diagram with this skill when a picture would help.
---

# QC Cursor Image Diagram (GenerateImage)

将技术架构、流程、双通道设计等描述转化为**浅色科普风格**示意图。使用 Cursor 内置 **GenerateImage** 工具，不调用 Minimax 或第三方文生图 API。

## 何时使用

- 用户明确要求**图片**（非 Mermaid 源码）
- 用户说「科普风格」「浅色」「信息图」「架构示意图」
- 用户提到 `imagegenerate`、`GenerateImage`、Cursor 自带生图
- 刚讲完复杂架构（如 Editor API + scene.ts 双通道），用户可能希望可视化

**不要使用本技能当：**

- 用户只要 Mermaid 代码或 SVG 渲染
- 用户明确指定 Minimax / 外部 API → 改用 `minimax-architecture-diagram`

## 工作流程

### Step 1：解析输入

从以下任一来源提取结构要素（组件名、箭头关系、分区、中英文标签）：

- 自然语言架构说明
- Mermaid 代码（解析节点与连线，**不**输出 Mermaid，只用于构造生图 prompt）
- 对话中已整理的要点列表

若组件超过 8–10 个，建议拆成 2 张图或只保留主路径。

### Step 2：构造 GenerateImage 的 description

遵循 [references/prompt-templates.md](references/prompt-templates.md) 中的**浅色科普模板**：

1. **风格句**（固定前缀）：白/浅灰底、扁平矢量、柔和 pastel 色块、科普信息图
2. **布局句**：top / left / right / bottom 分区，通道颜色区分（如 teal = 静态文档，coral = 运行时）
3. **内容句**：保留技术术语原文（`Editor API`、`scene.ts`、`execute-scene-script`、`_lpos` 等）
4. **约束句**：清晰中文标签、16:9 横版、无深色主题、无 3D

完整 prompt 写入 `description` 参数（英文为主，关键标签可用中文）。

### Step 3：调用 GenerateImage

```
GenerateImage(
  description: "<Step 2 完整 prompt>",
  filename: "<kebab-case>.png",
  reference_image_paths: [<用户提供的参考图路径，可选>]
)
```

**filename 规则：**

- 用户指定 → 使用用户名称（补 `.png`）
- 未指定 → 根据主题生成，如 `cocos-mcp-dual-channel.png`

**保存位置：**

- 用户指定目录 → 尊重用户路径
- 未指定 → 当前项目 `qc-docs/` 或 `assets/`（不存在则创建）

### Step 4：回复用户

告知：

- 图片**绝对路径**
- 使用的 prompt 摘要（方便复现与微调）
- 若需改风格，说明可调整的关键词（更浅/更少文字/竖版等）

**不要**在 Markdown 中再次用 `![]()` 嵌入已生成的图片（工具会自动展示）。

### Step 5：失败回退

| 情况 | 处理 |
|------|------|
| GenerateImage 不可用 | 说明限制，询问是否改用 `minimax-architecture-diagram` |
| 用户明确要求 Minimax | 转交 minimax 技能，勿重复调用 GenerateImage |
| 生成内容偏离 | 收紧 layout 描述后重试，或减少单图组件数量 |

## 与 minimax-architecture-diagram 的分工

| 场景 | 技能 |
|------|------|
| Cursor 会话、默认生图 | **本技能**（GenerateImage） |
| 用户说 Minimax / API Key / image-01 | `minimax-architecture-diagram` |

## 质量检查清单

- [ ] 背景为浅色（非深蓝黑科技风）
- [ ] 中文标签可读、不糊
- [ ] 双通道/分支箭头逻辑与原文一致
- [ ] 技术术语未在翻译中丢失
- [ ] 长宽比 16:9（除非用户要求其他比例）

## 参考

- Prompt 模板与示例：[references/prompt-templates.md](references/prompt-templates.md)
- 可选测试用例：[evals/evals.json](evals/evals.json)
