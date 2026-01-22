#!/bin/bash
# Session 管理脚本 - 创建或获取当前 session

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
    mkdir -p "${GENERATE_DIR}/${session_id}"
    echo "$session_id"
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
    --get-dir)
        get_session_dir
        ;;
    *)
        echo "Usage: $0 [target-dir] [--get-id|--init|--get-dir]"
        exit 1
        ;;
esac
