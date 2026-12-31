#!/bin/sh
# Wait until a herdr agent has written its result file.
# usage: herdr-wait.sh <agent> <result-file> [timeout-seconds, default 540]
# Prints one word and exits: DONE 0, TIMEOUT 2, BLOCKED 3, GONE 4, IDLE 5.
# Only the end marker counts as finished; agent status alone never does.
[ $# -ge 2 ] || { echo "usage: herdr-wait.sh <agent> <result-file> [seconds]" >&2; exit 64; }
agent=$1 file=$2 limit=${3:-540}
idle_limit=${PM_LOOP_IDLE_LIMIT:-90}
start=$(date +%s); idle_since=; blocked=0; gone=0

finished() { [ -f "$file" ] && [ "$(sed '/^[[:space:]]*$/d' "$file" | tail -n 1 | tr -d '\r')" = "PM-LOOP-END" ]; }

while :; do
    finished && { echo DONE; exit 0; }
    now=$(date +%s)
    status=$(herdr agent get "$agent" 2>/dev/null | sed -n 's/.*"agent_status":"\([a-z]*\)".*/\1/p')
    case $status in
        blocked) blocked=$((blocked + 1)); gone=0; idle_since= ;;
        "")      gone=$((gone + 1)); blocked=0; idle_since= ;;
        idle|done) blocked=0; gone=0; : "${idle_since:=$now}" ;;
        *)       blocked=0; gone=0; idle_since= ;;
    esac
    [ "$blocked" -ge 2 ] && { echo BLOCKED; exit 3; }
    [ "$gone" -ge 3 ] && { finished && { echo DONE; exit 0; }; echo GONE; exit 4; }
    [ -n "$idle_since" ] && [ $((now - idle_since)) -ge "$idle_limit" ] && { finished && { echo DONE; exit 0; }; echo IDLE; exit 5; }
    [ $((now - start)) -ge "$limit" ] && { echo TIMEOUT; exit 2; }
    sleep 3
done
