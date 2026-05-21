#!/bin/bash
# Save Lessons Skill - 保存对话关键经验

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SKILL_DIR/.config"

# 读取配置或提示用户设置
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
    TARGET_DOC="$DEFAULT_DOC"
else
    TARGET_DOC="$1"
fi

# 如果没有指定文档，提示用户
if [ -z "$TARGET_DOC" ]; then
    echo "请指定保存路径，例如：/qc_save_lessons self-docs/经验.md"
    exit 1
fi

# 确保目录存在
TARGET_DIR=$(dirname "$TARGET_DOC")
if [ ! -d "$TARGET_DIR" ]; then
    mkdir -p "$TARGET_DIR"
fi

# 生成经验文档内容
DATE=$(date "+%Y-%m-%d %H:%M")

cat >> "$TARGET_DOC" << EOF

## $DATE 对话关键经验

### 🎯 完成的任务
（从对话中提取）

### 💡 关键经验
（从对话中提取）

### ⚠️ 注意事项
（从对话中提取）

### 🔧 解决方案
（从对话中提取）

---
EOF

echo "已保存到: $TARGET_DOC"
