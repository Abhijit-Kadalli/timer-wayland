#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
#  🌿 Solarpunk Pomodoro — Waybar Status Script
#  Outputs JSON for Waybar custom module with Solar Beam animation
# ═══════════════════════════════════════════════════════════════

STATE_FILE="/tmp/pomodoro-state"
POMODORO_WORK_MINS="${POMODORO_WORK_MINS:-50}"
POMODORO_BREAK_MINS="${POMODORO_BREAK_MINS:-10}"

# ── Solarpunk Quotes ───────────────────────────────────────────
WORK_QUOTES=(
    "The seed knows how to become the tree."
    "Focus is sunlight concentrated."
    "Every beam begins with a single photon."
    "Nature doesn't hurry, yet everything is accomplished."
    "Your focus grows forests."
    "The sun doesn't ask permission to shine."
    "Roots grow deepest in focused soil."
    "Patience is the solar panel of the mind."
)

BREAK_QUOTES=(
    "Even the sun rests below the horizon."
    "Moonlight heals what sunlight grew."
    "Rest is the dew that nourishes growth."
    "The garden sleeps to bloom again."
    "Stillness is the seed of motion."
    "Night feeds the roots of tomorrow."
)

random_quote() {
    local -n arr=$1
    echo "${arr[RANDOM % ${#arr[@]}]}"
}

# ── Work Phase Animation Frames ───────────────────────────────
# Solar Beam Charge: plant grows as you focus
# Frame selected by progress (0.0 → 1.0)
get_work_frame() {
    local remaining=$1
    local total=$(( POMODORO_WORK_MINS * 60 ))
    local elapsed=$(( total - remaining ))
    local progress=0

    if (( total > 0 )); then
        progress=$(( (elapsed * 100) / total ))
    fi

    # Build progress dots based on progress
    local dots=""
    local num_dots=$(( progress / 14 ))  # 0-7 dots
    for ((i=0; i<num_dots; i++)); do
        dots="${dots}·"
    done

    local frame_icon frame_label

    if (( progress < 8 )); then
        frame_icon="🌱"
        frame_label="seed"
    elif (( progress < 20 )); then
        frame_icon="🌱"
        frame_label="sprout"
    elif (( progress < 35 )); then
        frame_icon="🌿"
        frame_label="leaf"
    elif (( progress < 50 )); then
        frame_icon="🌿"
        frame_label="solar"
    elif (( progress < 65 )); then
        frame_icon="🌳"
        frame_label="charge"
    elif (( progress < 80 )); then
        frame_icon="🌳"
        frame_label="surge"
    elif (( progress < 93 )); then
        frame_icon="☀️"
        frame_label="beam"
    else
        frame_icon="💥"
        frame_label="SOLARBEAM"
    fi

    # Animate the dots with a twinkle effect based on current second
    local sec
    sec=$(date +%S)
    local tick=$(( 10#$sec % 3 ))
    
    if (( ${#dots} > 0 )); then
        case $tick in
            0) dots="${dots}" ;;
            1) dots="${dots}✦" ;;
            2) dots="${dots}⚡" ;;
        esac
    fi

    echo "${frame_icon} ${frame_label}${dots}"
}

# ── Break Phase Animation Frames ──────────────────────────────
get_break_frame() {
    local sec
    sec=$(date +%S)
    local tick=$(( 10#$sec % 4 ))

    case $tick in
        0) echo "🌙 ～·～ rest" ;;
        1) echo "🌙  ·～· rest" ;;
        2) echo "💤 ～·～ rest" ;;
        3) echo "🌙  ·～· rest" ;;
    esac
}

# ── Paused Animation ──────────────────────────────────────────
get_paused_frame() {
    local phase_type=$1
    local sec
    sec=$(date +%S)
    local tick=$(( 10#$sec % 2 ))

    if [[ "$phase_type" == "work" ]]; then
        case $tick in
            0) echo "⏸ 🌿" ;;
            1) echo "⏸  " ;;
        esac
    else
        case $tick in
            0) echo "⏸ 🌙" ;;
            1) echo "⏸  " ;;
        esac
    fi
}

# ── Main ───────────────────────────────────────────────────────
if [[ ! -f "$STATE_FILE" ]]; then
    echo '{"text": "✦ 🌱 ready", "tooltip": "Solarpunk Pomodoro\n\nPress Super+Shift+T to plant a seed", "class": "idle", "alt": "idle"}'
    exit 0
fi

state=$(cat "$STATE_FILE")
phase=$(echo "$state" | cut -d'|' -f1)
end_time=$(echo "$state" | cut -d'|' -f2)
paused_remaining=$(echo "$state" | cut -d'|' -f3)
cycles=$(echo "$state" | cut -d'|' -f4)

case "$phase" in
    idle)
        if (( cycles > 0 )); then
            tooltip="Solarpunk Pomodoro\\n\\n🌳 Cycles completed: ${cycles}\\n\\nPress Super+Shift+T to plant a new seed"
            echo "{\"text\": \"✦ 🌱 ready\", \"tooltip\": \"${tooltip}\", \"class\": \"idle\", \"alt\": \"idle\"}"
        else
            echo '{"text": "✦ 🌱 ready", "tooltip": "Solarpunk Pomodoro\n\nPress Super+Shift+T to plant a seed", "class": "idle", "alt": "idle"}'
        fi
        ;;
    work)
        now=$(date +%s)
        remaining=$(( end_time - now ))
        if (( remaining < 0 )); then remaining=0; fi
        mins=$(( remaining / 60 ))
        secs=$(( remaining % 60 ))
        time_str=$(printf "%02d:%02d" "$mins" "$secs")

        frame=$(get_work_frame "$remaining")
        quote=$(random_quote WORK_QUOTES)

        total=$(( POMODORO_WORK_MINS * 60 ))
        elapsed=$(( total - remaining ))
        progress=$(( (elapsed * 100) / total ))

        # Build visual progress bar
        bar_filled=$(( progress / 10 ))
        bar_empty=$(( 10 - bar_filled ))
        bar=""
        for ((i=0; i<bar_filled; i++)); do bar="${bar}█"; done
        for ((i=0; i<bar_empty; i++)); do bar="${bar}░"; done

        tooltip="🌿 SOLAR BEAM CHARGE\\n\\n${bar} ${progress}%\\n⏱ ${time_str} remaining\\n🌳 Cycles: ${cycles}\\n\\n'${quote}'"

        echo "{\"text\": \"${frame} ${time_str}\", \"tooltip\": \"${tooltip}\", \"class\": \"work\", \"alt\": \"work\"}"
        ;;
    break)
        now=$(date +%s)
        remaining=$(( end_time - now ))
        if (( remaining < 0 )); then remaining=0; fi
        mins=$(( remaining / 60 ))
        secs=$(( remaining % 60 ))
        time_str=$(printf "%02d:%02d" "$mins" "$secs")

        frame=$(get_break_frame)
        quote=$(random_quote BREAK_QUOTES)

        tooltip="🌙 MOONLIT REGENERATION\\n\\n⏱ ${time_str} remaining\\n🌳 Cycles: ${cycles}\\n\\n'${quote}'"

        echo "{\"text\": \"${frame} ${time_str}\", \"tooltip\": \"${tooltip}\", \"class\": \"break\", \"alt\": \"break\"}"
        ;;
    paused_work)
        mins=$(( paused_remaining / 60 ))
        secs=$(( paused_remaining % 60 ))
        time_str=$(printf "%02d:%02d" "$mins" "$secs")

        frame=$(get_paused_frame "work")

        tooltip="⏸ PAUSED — Solar Beam Charge\\n\\n⏱ ${time_str} remaining\\n🌳 Cycles: ${cycles}\\n\\nPress Super+Shift+T to resume"

        echo "{\"text\": \"${frame} ${time_str}\", \"tooltip\": \"${tooltip}\", \"class\": \"paused\", \"alt\": \"paused\"}"
        ;;
    paused_break)
        mins=$(( paused_remaining / 60 ))
        secs=$(( paused_remaining % 60 ))
        time_str=$(printf "%02d:%02d" "$mins" "$secs")

        frame=$(get_paused_frame "break")

        tooltip="⏸ PAUSED — Regeneration\\n\\n⏱ ${time_str} remaining\\n🌳 Cycles: ${cycles}\\n\\nPress Super+Shift+T to resume"

        echo "{\"text\": \"${frame} ${time_str}\", \"tooltip\": \"${tooltip}\", \"class\": \"paused\", \"alt\": \"paused\"}"
        ;;
    *)
        echo '{"text": "✦ 🌱 ready", "tooltip": "Solarpunk Pomodoro", "class": "idle", "alt": "idle"}'
        ;;
esac
