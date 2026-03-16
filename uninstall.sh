#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
#  🌿 Solarpunk Pomodoro — Uninstaller
# ═══════════════════════════════════════════════════════════════

set -euo pipefail

BIN_DIR="$HOME/.local/bin"
WAYBAR_CONFIG="$HOME/.config/waybar/config.jsonc"
WAYBAR_STYLE="$HOME/.config/waybar/style.css"
HYPR_BINDINGS="$HOME/.config/hypr/bindings.conf"
STATE_FILE="/tmp/pomodoro-state"
PID_FILE="/tmp/pomodoro-daemon.pid"

GREEN='\033[0;32m'
AMBER='\033[0;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[🌿]${NC} $1"; }
warn()  { echo -e "${AMBER}[⚠]${NC} $1"; }

# Stop any running daemon
if [[ -f "$PID_FILE" ]]; then
    pid=$(cat "$PID_FILE")
    kill "$pid" 2>/dev/null || true
    rm -f "$PID_FILE"
    info "Stopped running daemon"
fi
rm -f "$STATE_FILE"

# Remove scripts
rm -f "$BIN_DIR/pomodoro-ctl" "$BIN_DIR/pomodoro-waybar"
info "Removed scripts from ${BIN_DIR}"

# Remove from Waybar config
if [[ -f "$WAYBAR_CONFIG" ]]; then
    if command -v python3 &>/dev/null; then
        python3 - "$WAYBAR_CONFIG" <<'PYEOF'
import json, sys, re

config_path = sys.argv[1]
with open(config_path, 'r') as f:
    content = f.read()

clean = re.sub(r'//.*?$', '', content, flags=re.MULTILINE)
clean = re.sub(r',\s*([}\]])', r'\1', clean)
config = json.loads(clean)

# Remove module from arrays
for key in ["modules-left", "modules-center", "modules-right"]:
    if key in config:
        config[key] = [m for m in config[key] if m != "custom/pomodoro"]

# Remove module definition
config.pop("custom/pomodoro", None)

with open(config_path, 'w') as f:
    json.dump(config, f, indent=2, ensure_ascii=False)
    f.write('\n')
PYEOF
        info "Removed from Waybar config"
    else
        warn "python3 not found — please remove custom/pomodoro from ${WAYBAR_CONFIG} manually"
    fi
fi

# Remove from Waybar style
if [[ -f "$WAYBAR_STYLE" ]]; then
    sed -i '/\/\* ═══ Solarpunk Pomodoro Timer ═══ \*\//,/^$/d' "$WAYBAR_STYLE"
    sed -i '/#custom-pomodoro/,/^}/d' "$WAYBAR_STYLE"
    sed -i '/@keyframes solarbeam-pulse/,/^}/d' "$WAYBAR_STYLE"
    sed -i '/@keyframes moonlight-glow/,/^}/d' "$WAYBAR_STYLE"
    sed -i '/@keyframes pause-blink/,/^}/d' "$WAYBAR_STYLE"
    info "Removed from Waybar style"
fi

# Remove from Hyprland bindings
if [[ -f "$HYPR_BINDINGS" ]]; then
    sed -i '/# 🌿 Solarpunk Pomodoro Timer/d' "$HYPR_BINDINGS"
    sed -i '/pomodoro-ctl/d' "$HYPR_BINDINGS"
    info "Removed from Hyprland bindings"
fi

# Reload
if pkill waybar 2>/dev/null; then
    sleep 0.5
    waybar &
    disown
    info "Waybar reloaded"
fi

info "Solarpunk Pomodoro uninstalled! 🌙"
