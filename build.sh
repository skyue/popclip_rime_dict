#!/bin/bash
# build.sh - 打包 PopClip 扩展 (.popclipextz)
# 用法: ./build.sh [extension_name]

set -e

NAME="${1:-wubi-manager}"
EXT_DIR="${NAME}.popclipext"
OUTPUT="${NAME}.popclipextz"

echo "==> 清理旧构建"
rm -rf "$EXT_DIR" "$OUTPUT"

echo "==> 创建扩展目录: $EXT_DIR"
mkdir -p "$EXT_DIR"

echo "==> 复制文件"
cp Config.plist lib.sh wubi-manager.sh "$EXT_DIR/"

echo "==> 打包: $OUTPUT"
zip -rq "./$OUTPUT" "./$EXT_DIR/"

echo "==> 清理临时目录"
rm -rf "$EXT_DIR"

echo ""
echo "✅ 打包完成: $OUTPUT ($(wc -c < "$OUTPUT") bytes)"
echo "   双击安装，或放入 ~/Library/Application Support/PopClip/Extensions/"
