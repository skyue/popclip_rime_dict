#!/bin/bash
# lib.sh - 五笔词库管理公共函数库

# ============================================
# 配置项 - 从 PopClip options 读取
# 用户可在 PopClip 偏好设置的齿轮图标中修改
# ============================================
DICT_FILE="${POPCLIP_OPTION_DICT_FILE:-$HOME/Library/Rime/wubi86_jidian.dict.yaml}"
BACKUP_DIR="${POPCLIP_OPTION_BACKUP_DIR:-$HOME/Documents/rime_config/backups}"
# 展开 ~ 前缀（处理来自 PopClip Config.plist 默认值的 ~ 路径）
DICT_FILE="${DICT_FILE/#\~/$HOME}"
BACKUP_DIR="${BACKUP_DIR/#\~/$HOME}"

# ============================================
# 工具函数
# ============================================

# 检查词库文件是否存在
check_dict_file() {
    if [ ! -f "$DICT_FILE" ]; then
        echo "错误：词库文件不存在: $DICT_FILE"
        echo "请在 PopClip 偏好设置中检查「词库文件」路径是否正确"
        exit 1
    fi
}

# 创建备份
backup_dict() {
    mkdir -p "$BACKUP_DIR"
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="${BACKUP_DIR}/$(basename "$DICT_FILE").${timestamp}.bak"
    cp "$DICT_FILE" "$backup_file"
    echo "已备份到: $backup_file"
}

# 找到 YAML 头部的结束位置（... 行）
find_yaml_header_end() {
    grep -n '^\.\.\.$' "$DICT_FILE" | head -1 | cut -d: -f1
}

# 检测词典排序模式（读取 YAML 头部的 sort: 字段）
detect_sort_mode() {
    local mode=$(sed -n '/^\.\.\.$/q; /^sort:/p' "$DICT_FILE" | sed 's/^sort:[[:space:]]*//' | tr -d ' ')
    echo "${mode:-original}"
}

# 添加词组到词库
# 参数：$1=词组, $2=编码, $3=权重(可选，默认10)
add_word_to_dict() {
    local word="$1"
    local code="$2"
    local weight="${3:-10}"
    local sort_mode=$(detect_sort_mode)
    
    # 检查是否已存在相同的词+编码组合
    if grep -q "^${word}	${code}	" "$DICT_FILE"; then
        echo "词组已存在: ${word} -> ${code}"
        return 1
    fi
    
    local header_end=$(find_yaml_header_end)
    
    if [ "$sort_mode" = "by_weight" ]; then
        # by_weight 模式：直接追加到末尾，不按编码排序
        local insert_line=$(awk 'END{print NR}' "$DICT_FILE")
    else
        # original 模式：找到合适的插入位置（严格按字典序）
        # 逻辑：找到第一个字典序大于 target_code 的行，插入到它前面
        # 如果所有编码都小于 target_code，则插入到末尾
        local insert_line=$(awk -F'\t' -v code="$code" -v hdr="$header_end" '
            BEGIN { found = 0 }
            NR > hdr && NF >= 2 {
                if ($2 > code && !found) {
                    print NR - 1
                    found = 1
                    exit
                }
            }
            END {
                if (!found && NR > hdr) print NR
            }
        ' "$DICT_FILE")
        
        # 取第一行（防止 awk 输出多行）
        insert_line=$(echo "$insert_line" | head -1)
    fi
    
    if [ -z "$insert_line" ]; then
        insert_line=$(awk 'END{print NR}' "$DICT_FILE")
    fi
    
    # 确保文件以换行结尾
    if [ "$(tail -c1 "$DICT_FILE" | wc -l)" -eq 0 ]; then
        echo "" >> "$DICT_FILE"
    fi
    
    # 插入新行
    sed -i '' "${insert_line}a\\
${word}	${code}	${weight}" "$DICT_FILE"
    
    echo "已添加: ${word} -> ${code} (权重: ${weight})"
    return 0
}

# 置顶词组（同一编码内置顶）
# 参数：$1=词组
promote_word_in_dict() {
    local word="$1"
    local sort_mode=$(detect_sort_mode)
    
    # by_weight 模式：提升权重值来置顶，不移动行位置
    if [ "$sort_mode" = "by_weight" ]; then
        promote_word_by_weight "$word"
        return $?
    fi
    
    # original 模式：通过移动行位置来置顶
    local word="$1"
    
    # 查找词组所在行
    local line_info=$(grep -n "^${word}	" "$DICT_FILE" | head -1)
    if [ -z "$line_info" ]; then
        echo "词组不存在: ${word}"
        return 1
    fi
    
    local line_num=$(echo "$line_info" | cut -d: -f1)
    local line_content=$(echo "$line_info" | cut -d: -f2-)
    local code=$(echo "$line_content" | cut -f2)
    
    # 找到该编码区块的开始位置
    local header_end=$(find_yaml_header_end)
    local block_start=$(awk -F'\t' -v code="$code" -v hdr="$header_end" '
        NR > hdr && $2 == code { print NR; exit }
    ' "$DICT_FILE")
    
    # 如果已经在区块顶部，不需要移动
    if [ "$line_num" -eq "$block_start" ]; then
        echo "词组已在顶部: ${word}"
        return 0
    fi
    
    # 删除原行
    sed -i '' "${line_num}d" "$DICT_FILE"
    
    # 重新计算 block_start（删除后行号会变化）
    if [ "$line_num" -lt "$block_start" ]; then
        block_start=$((block_start - 1))
    fi
    
    # 插入到区块顶部
    sed -i '' "${block_start}i\\
${line_content}" "$DICT_FILE"
    
    echo "已置顶: ${word} (编码: ${code})"
    return 0
}

# by_weight 模式下的置顶：提高权重值，不移动行位置
promote_word_by_weight() {
    local word="$1"
    
    # 查找词组所在行
    local line_info=$(grep -n "^${word}	" "$DICT_FILE" | head -1)
    if [ -z "$line_info" ]; then
        echo "词组不存在: ${word}"
        return 1
    fi
    
    local line_num=$(echo "$line_info" | cut -d: -f1)
    local line_content=$(echo "$line_info" | cut -d: -f2-)
    local code=$(echo "$line_content" | cut -f2)
    local current_weight=$(echo "$line_content" | cut -f3)
    local header_end=$(find_yaml_header_end)
    
    # 找到同编码的最大权重
    local max_weight=$(awk -F'\t' -v code="$code" -v hdr="$header_end" '
        NR > hdr && $2 == code && $3 ~ /^[0-9]+$/ {
            if ($3+0 > max) max = $3+0
        }
        END { print max+0 }
    ' "$DICT_FILE")
    
    # 新权重 = 同编码最大权重 + 10
    local new_weight=$((max_weight + 10))
    
    # 用 sed 替换行末的权重值
    sed -i '' "${line_num}s/[[:space:]][0-9]*$/	${new_weight}/" "$DICT_FILE"
    
    echo "已置顶: ${word} (权重: ${current_weight:-?} → ${new_weight})"
    return 0
}

# 触发 Rime 重新部署
deploy_rime() {
    osascript -e '
        tell application "System Events"
            keystroke "`" using {control down, option down}
        end tell
    ' 2>/dev/null
}

# 列出词组的所有编码
list_word_codes() {
    local word="$1"
    grep "^${word}	" "$DICT_FILE" | awk -F'\t' '{printf "%s (权重: %s)\n", $2, $3}'
}

# 删除词组（所有编码）
delete_word_from_dict() {
    local word="$1"
    local count=$(grep -c "^${word}	" "$DICT_FILE")
    if [ "$count" -eq 0 ]; then
        echo "词组不存在: ${word}"
        return 1
    fi
    # 用 grep 过滤掉要删除的行
    local tmp_file="${DICT_FILE}.tmp"
    grep -v "^${word}	" "$DICT_FILE" > "$tmp_file"
    mv "$tmp_file" "$DICT_FILE"
    echo "已删除: ${word} (${count} 条记录)"
    return 0
}
