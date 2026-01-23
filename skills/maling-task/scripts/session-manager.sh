#!/bin/bash
# Session 管理脚本 - 创建或获取当前 session，支持 active/inactive 状态管理

# 解析参数：如果第一个参数是路径，则作为目标目录，否则用当前目录
if [ -d "$1" ]; then
    TARGET_DIR="$1"
    shift
else
    TARGET_DIR="$(pwd)"
fi

CLAUDE_DIR="${TARGET_DIR}/.claude"
SESSION_FILE="${CLAUDE_DIR}/.generate-session"
GENERATE_DIR="${CLAUDE_DIR}/generate"

# 确保 .claude 目录存在
mkdir -p "$CLAUDE_DIR"
mkdir -p "$GENERATE_DIR"

# 获取或创建 sessionId
get_session_id() {
    if [ -f "$SESSION_FILE" ]; then
        # 读取现有的 sessionId
        source "$SESSION_FILE"
        echo "$SESSION_ID"
    else
        # 创建新的 sessionId (时间戳格式: YYYYMMDD_HHMMSS)
        local new_session_id=$(date +%Y%m%d_%H%M%S)
        echo "$new_session_id"
    fi
}

# 初始化 session
init_session() {
    local session_id=$(date +%Y%m%d_%H%M%S)
    echo "SESSION_ID=$session_id" > "$SESSION_FILE"
    echo "LATEST=$session_id" >> "$SESSION_FILE"
    echo "STATUS=active" >> "$SESSION_FILE"
    mkdir -p "${GENERATE_DIR}/${session_id}"
    echo "$session_id"
}

# 标记 session 为 active
active_session() {
    if [ -f "$SESSION_FILE" ]; then
        local session_id=$(get_session_id)
        # 更新状态为 active，保留其他配置
        local temp_file="${SESSION_FILE}.tmp"
        grep -v "^STATUS=" "$SESSION_FILE" > "$temp_file" 2>/dev/null || cp "$SESSION_FILE" "$temp_file"
        echo "STATUS=active" >> "$temp_file"
        mv "$temp_file" "$SESSION_FILE"
        echo "$session_id"
    else
        # 如果不存在 session，先初始化
        init_session
    fi
}

# 标记 session 为 inactive
inactive_session() {
    if [ -f "$SESSION_FILE" ]; then
        local session_id=$(get_session_id)
        # 更新状态为 inactive，保留其他配置
        local temp_file="${SESSION_FILE}.tmp"
        grep -v "^STATUS=" "$SESSION_FILE" > "$temp_file" 2>/dev/null || cp "$SESSION_FILE" "$temp_file"
        echo "STATUS=inactive" >> "$temp_file"
        mv "$temp_file" "$SESSION_FILE"
        echo "$session_id"
    else
        echo "No session found"
    fi
}

# 检查是否存在 active 状态的 session
check_active_session() {
    if [ -f "$SESSION_FILE" ]; then
        source "$SESSION_FILE"
        if [ "$STATUS" = "active" ]; then
            echo "active"
            return 0
        else
            echo "inactive"
            return 1
        fi
    else
        echo "none"
        return 1
    fi
}

# 获取 session 目录
get_session_dir() {
    local session_id=$(get_session_id)
    echo "${GENERATE_DIR}/${session_id}"
}

# 执行命令
case "$1" in
    --get-id)
        get_session_id
        ;;
    --init)
        init_session
        ;;
    --active)
        active_session
        ;;
    --inactive)
        inactive_session
        ;;
    --check-active)
        check_active_session
        ;;
    --get-dir)
        get_session_dir
        ;;
    *)
        echo "Usage: $0 [target-dir] [--get-id|--init|--active|--inactive|--check-active|--get-dir]"
        exit 1
        ;;
esac
