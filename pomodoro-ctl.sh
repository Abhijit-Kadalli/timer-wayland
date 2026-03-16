#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
#  🌿 Solarpunk Pomodoro Controller
#  A timer that grows a solar beam as you focus
# ═══════════════════════════════════════════════════════════════

set -euo pipefail

# ── Configuration (override with env vars) ─────────────────────
POMODORO_WORK_MINS="${POMODORO_WORK_MINS:-50}"
POMODORO_BREAK_MINS="${POMODORO_BREAK_MINS:-10}"
STATE_FILE="/tmp/pomodoro-state"
PID_FILE="/tmp/pomodoro-daemon.pid"
WAYBAR_SIGNAL=11

# ── Helpers ────────────────────────────────────────────────────
signal_waybar() {
    pkill -RTMIN+${WAYBAR_SIGNAL} waybar 2>/dev/null || true
}

notify() {
    local urgency="$1"
    local title="$2"
    local body="$3"
    notify-send -u "$urgency" -a "Solarpunk Pomodoro" \
        -i "preferences-system-time" \
        "$title" "$body" 2>/dev/null || true
}

read_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo "idle|0|0|0"
    fi
}

write_state() {
    echo "$1" > "$STATE_FILE"
    signal_waybar
}

get_phase() {
    read_state | cut -d'|' -f1
}

get_end_time() {
    read_state | cut -d'|' -f2
}

get_paused_remaining() {
    read_state | cut -d'|' -f3
}

get_cycles() {
    read_state | cut -d'|' -f4
}

kill_daemon() {
    if [[ -f "$PID_FILE" ]]; then
        local pid
        pid=$(cat "$PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
        fi
        rm -f "$PID_FILE"
    fi
}

# ── Daemon: watches timer and auto-transitions ─────────────────
run_daemon() {
    echo $$ > "$PID_FILE"

    while true; do
        sleep 1

        if [[ ! -f "$STATE_FILE" ]]; then
            break
        fi

        local state
        state=$(read_state)
        local phase end_time paused_remaining cycles
        phase=$(echo "$state" | cut -d'|' -f1)
        end_time=$(echo "$state" | cut -d'|' -f2)
        paused_remaining=$(echo "$state" | cut -d'|' -f3)
        cycles=$(echo "$state" | cut -d'|' -f4)

        # Skip if idle or paused
        if [[ "$phase" == "idle" || "$phase" == "paused_work" || "$phase" == "paused_break" ]]; then
            continue
        fi

        local now
        now=$(date +%s)

        if (( now >= end_time )); then
            if [[ "$phase" == "work" ]]; then
                # Work done → start break
                local new_end
                new_end=$(( now + POMODORO_BREAK_MINS * 60 ))
                local new_cycles=$(( cycles + 1 ))
                write_state "break|${new_end}|0|${new_cycles}"
                notify "normal" \
                    "🌙 Solar Beam Complete!" \
                    "Time for a ${POMODORO_BREAK_MINS}-minute regeneration break.\nCycles completed: ${new_cycles}"
            elif [[ "$phase" == "break" ]]; then
                # Break done → go idle
                write_state "idle|0|0|${cycles}"
                notify "normal" \
                    "🌿 Regeneration Complete!" \
                    "Ready to grow another solar beam.\nTotal cycles: ${cycles}"
            fi
        fi
    done
}

# ── Commands ───────────────────────────────────────────────────

cmd_toggle() {
    local state
    state=$(read_state)
    local phase end_time paused_remaining cycles
    phase=$(echo "$state" | cut -d'|' -f1)
    end_time=$(echo "$state" | cut -d'|' -f2)
    paused_remaining=$(echo "$state" | cut -d'|' -f3)
    cycles=$(echo "$state" | cut -d'|' -f4)

    case "$phase" in
        idle)
            # Start work phase
            kill_daemon
            local new_end
            new_end=$(( $(date +%s) + POMODORO_WORK_MINS * 60 ))
            write_state "work|${new_end}|0|${cycles}"
            notify "low" \
                "🌱 Seed Planted!" \
                "Starting ${POMODORO_WORK_MINS}-minute focus session.\nGrow your solar beam!"
            run_daemon &
            disown
            ;;
        work)
            # Pause work
            local now remaining
            now=$(date +%s)
            remaining=$(( end_time - now ))
            if (( remaining < 0 )); then remaining=0; fi
            write_state "paused_work|0|${remaining}|${cycles}"
            notify "low" "⏸ Paused" "Solar beam charge suspended."
            kill_daemon
            ;;
        break)
            # Pause break
            local now remaining
            now=$(date +%s)
            remaining=$(( end_time - now ))
            if (( remaining < 0 )); then remaining=0; fi
            write_state "paused_break|0|${remaining}|${cycles}"
            notify "low" "⏸ Paused" "Regeneration suspended."
            kill_daemon
            ;;
        paused_work)
            # Resume work
            kill_daemon
            local new_end
            new_end=$(( $(date +%s) + paused_remaining ))
            write_state "work|${new_end}|0|${cycles}"
            notify "low" "▶ Resumed" "Solar beam charge continuing!"
            run_daemon &
            disown
            ;;
        paused_break)
            # Resume break
            kill_daemon
            local new_end
            new_end=$(( $(date +%s) + paused_remaining ))
            write_state "break|${new_end}|0|${cycles}"
            notify "low" "▶ Resumed" "Regeneration continuing."
            run_daemon &
            disown
            ;;
    esac
}

cmd_stop() {
    kill_daemon
    local cycles
    cycles=$(get_cycles)
    write_state "idle|0|0|${cycles}"
    notify "low" "⏹ Reset" "Pomodoro timer reset. Cycles: ${cycles}"
}

cmd_skip() {
    local state
    state=$(read_state)
    local phase cycles
    phase=$(echo "$state" | cut -d'|' -f1)
    cycles=$(echo "$state" | cut -d'|' -f4)

    case "$phase" in
        work|paused_work)
            # Skip to break
            kill_daemon
            local new_end new_cycles
            new_end=$(( $(date +%s) + POMODORO_BREAK_MINS * 60 ))
            new_cycles=$(( cycles + 1 ))
            write_state "break|${new_end}|0|${new_cycles}"
            notify "normal" \
                "⏭ Skipped to Break" \
                "Starting ${POMODORO_BREAK_MINS}-minute regeneration.\nCycles: ${new_cycles}"
            run_daemon &
            disown
            ;;
        break|paused_break)
            # Skip to idle
            kill_daemon
            write_state "idle|0|0|${cycles}"
            notify "normal" "⏭ Break Skipped" "Ready for next session."
            ;;
        idle)
            # Nothing to skip
            ;;
    esac
}

cmd_status() {
    local state
    state=$(read_state)
    local phase end_time paused_remaining cycles
    phase=$(echo "$state" | cut -d'|' -f1)
    end_time=$(echo "$state" | cut -d'|' -f2)
    paused_remaining=$(echo "$state" | cut -d'|' -f3)
    cycles=$(echo "$state" | cut -d'|' -f4)

    echo "Phase: $phase"
    if [[ "$phase" == "work" || "$phase" == "break" ]]; then
        local now remaining mins secs
        now=$(date +%s)
        remaining=$(( end_time - now ))
        if (( remaining < 0 )); then remaining=0; fi
        mins=$(( remaining / 60 ))
        secs=$(( remaining % 60 ))
        printf "Remaining: %02d:%02d\n" "$mins" "$secs"
    elif [[ "$phase" == "paused_work" || "$phase" == "paused_break" ]]; then
        local mins secs
        mins=$(( paused_remaining / 60 ))
        secs=$(( paused_remaining % 60 ))
        printf "Paused at: %02d:%02d\n" "$mins" "$secs"
    fi
    echo "Cycles: $cycles"
}

# ── Main ───────────────────────────────────────────────────────
case "${1:-toggle}" in
    toggle)  cmd_toggle ;;
    stop)    cmd_stop ;;
    skip)    cmd_skip ;;
    status)  cmd_status ;;
    *)
        echo "Usage: $(basename "$0") {toggle|stop|skip|status}"
        echo ""
        echo "  toggle  - Start/pause the timer"
        echo "  stop    - Reset the timer"
        echo "  skip    - Skip to next phase"
        echo "  status  - Show current status"
        exit 1
        ;;
esac
