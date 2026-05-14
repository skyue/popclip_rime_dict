#!/bin/bash
# wubi-manager.sh - 五笔词库管理

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib.sh"

# 获取选中的文本
WORD="${POPCLIP_TEXT:-}"

if [ -z "$WORD" ]; then
    exit 1
fi

# 检查词库文件
if [ ! -f "$DICT_FILE" ]; then
    osascript -e 'display dialog "词库文件不存在，请检查配置" with title "错误" buttons {"OK"} default button 1'
    exit 1
fi

# 检查词组是否在词库中
EXISTING_CODES=$(list_word_codes "$WORD")

if [ -n "$EXISTING_CODES" ]; then
    # 词组已存在，询问置顶或删除
    RESULT=$(osascript -e '
        display dialog "「'"${WORD}"'」已经在词库中。
        
        当前编码：
        '"${EXISTING_CODES}"'
        
        请选择操作：" with title "词库管理" buttons {"取消", "删除", "置顶"} default button 3 cancel button 1
        return button returned of result
    ' 2>/dev/null)
    
    case "$RESULT" in
        "置顶")
            backup_dict
            promote_word_in_dict "$WORD"
            deploy_rime
            osascript -e 'display dialog "已置顶：'"${WORD}"'" with title "词库管理" buttons {"OK"} default button 1'
            ;;
        "删除")
            backup_dict
            delete_word_from_dict "$WORD"
            deploy_rime
            osascript -e 'display dialog "已删除：'"${WORD}"'" with title "词库管理" buttons {"OK"} default button 1'
            ;;
    esac
else
    # 词组不存在，弹出输入框获取编码
    CODE=$(osascript -e '
        display dialog "「'"${WORD}"'」不在词库中。
        
        请输入五笔编码：" default answer "" with title "词库管理" buttons {"取消", "添加"} default button 2
        return text returned of result
    ' 2>/dev/null)
    
    if [ -n "$CODE" ]; then
        backup_dict
        add_word_to_dict "$WORD" "$CODE"
        promote_word_in_dict "$WORD"
        deploy_rime
        osascript -e 'display dialog "已添加并置顶：
        
词组：'"${WORD}"'
编码：'"${CODE}"'" with title "词库管理" buttons {"OK"} default button 1'
    fi
fi
