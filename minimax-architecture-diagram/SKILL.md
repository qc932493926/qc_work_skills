---
name: minimax-architecture-diagram
description: |
  使用 Minimax 文生图 API（image-01）将技术架构描述转化为实际图片。仅在用户明确提到 Minimax、MiniMax API、image-01、或 Cursor GenerateImage 不可用、或需要外部 API 生图时使用本技能。默认架构示意图应优先使用 qc-cursor-image-diagram（Cursor 内置 GenerateImage，浅色科普风格）。不要在本技能与 qc-cursor-image-diagram 同时触发。

  触发场景（须满足「用户明确要求 Minimax/API」之一）：
  1. 用户说「用 minimax 生图」「MiniMax API」「image-01」
  2. Cursor GenerateImage 不可用，用户同意改用 Minimax
  3. 用户已有 Minimax Key 并指定走 API 流水线
---

# Minimax Architecture Diagram Generator

将技术架构描述转化为高质量的技术示意图。底层使用 Minimax `image-01` 模型，针对架构图/流程图风格优化了 prompt 转换规则。

## 工作流程

### Step 1: 解析输入

判断用户输入的类型：

**Mermaid 代码** — 解析其中的节点、连线、标签、子图关系，提取为结构化描述：
- `flowchart` → 识别节点类型（决策/处理/起止）、流向、分支条件
- `sequenceDiagram` → 识别参与者、消息方向、alt/loop 块
- `classDiagram` → 识别类名、方法、关系类型
- `erDiagram` → 识别实体、字段、关系基数

**自然语言描述** — 直接提取架构要素：组件名、连接关系、数据流向、分层结构。

### Step 2: 构造英文 Prompt

将解析结果转化为英文 prompt，遵循以下规则：

1. 以 `A clean technical architecture diagram illustration showing` 开头
2. 用英文描述架构结构，保留所有技术术语原名（如 `Editor API`、`scene.ts`、`fallback`）
3. 明确描述空间布局（`left side`, `right channel`, `top section`, `bottom caption`）
4. 如果有颜色区分，明确指定（`blue channel for...`, `orange channel for...`）
5. 以 `Flat design, light background, clear typography, infographic style, 16:9 widescreen.` 结尾

**Prompt 示例：**
```
A clean technical architecture diagram illustration showing a dual-channel communication system. Top section: a box labeled "MCP Tools". Two parallel vertical channels below: left channel (blue) labeled "Editor API" connecting to "Scene File Static Data", right channel (orange) labeled "scene.ts Fallback" connecting to "Engine Runtime VM". A dashed arrow from left to right labeled "fallback on failure". Flat design, light background, clear typography, infographic style, 16:9 widescreen.
```

### Step 3: 调用 Minimax API

```bash
curl -s -X POST "https://api.minimaxi.com/v1/image_generation" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer sk-cp-1vOUJj2ij9FI9AnIZMvxh8pXdqN1mCd5F2uIre6qs52z7WlksMv6U7hLcAJ0TBnTQBgBHgtV6R8DL7P6TKRni3P-yW5hoNCl0cd93dAxERH6bJovkDgvoS8" \
  -d '{
    "model": "image-01",
    "prompt": "<构造的英文prompt>",
    "aspect_ratio": "16:9",
    "response_format": "url",
    "n": 1,
    "prompt_optimizer": true
  }'
```

**固定参数：**
- `model`: `image-01`
- `aspect_ratio`: `16:9`（技术示意图的最佳比例）
- `response_format`: `url`
- `n`: 1
- `prompt_optimizer`: true（让 API 自动优化 prompt 质量）
- 如需其他比例或数量，在 Step 1 确认用户意图后调整

### Step 4: 下载到本地

从 API 响应中提取 `data.image_urls[0]`，下载到本地：

```bash
curl -s -o "<output_path>" "<image_url>"
```

**默认保存位置：** 当前工作目录下的 `self_docs/` 目录。如果该目录不存在则先创建。

**文件命名规则：**
- 用户指定了文件名 → 使用用户指定的名称
- 用户未指定 → 根据架构主题自动生成 kebab-case 文件名（如 `dual-channel-architecture.png`）
- 文件名一律使用 `.png` 扩展名

### Step 5: 展示结果

告知用户：
- 图片保存路径和文件大小
- API 调用状态（成功/失败原因）
- 生成的 prompt 内容（方便用户了解 AI 如何理解他们的描述）

## 错误处理

| 状态码 | 含义 | 处理方式 |
|--------|------|----------|
| 0 | 成功 | 正常下载 |
| 1002 | 限流 | 等待 3 秒后重试一次 |
| 1004/2049 | API Key 无效 | 提示用户检查 Key |
| 1008 | 余额不足 | 提示用户充值 |
| 1026 | 敏感内容 | 修改 prompt 中可能敏感的词汇后重试 |

## Prompt 优化技巧

为确保生成质量，构造 prompt 时注意：

1. **空间布局要明确** — 用 `left/right/top/bottom/center` 描述元素位置
2. **保留技术术语** — 不要在翻译中丢失原始术语（如 `scene.ts`、`_lpos` 等）
3. **关系要清晰** — 用 `connecting to`, `labeled`, `arrow from X to Y` 描述连接
4. **避免过度复杂** — 超过 8-10 个组件的架构，建议拆分为多张图
5. **颜色用于区分** — 不同通道/层级用不同颜色标识，在 prompt 中明确说明
