#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
#  🌿 Solarpunk Pomodoro — Installer
#  Installs scripts, patches Waybar + Hyprland configs
# ═══════════════════════════════════════════════════════════════

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
WAYBAR_CONFIG="$HOME/.config/waybar/config.jsonc"
WAYBAR_STYLE="$HOME/.config/waybar/style.css"
HYPR_BINDINGS="$HOME/.config/hypr/bindings.conf"

GREEN='\033[0;32m'
AMBER='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

info()  { echo -e "${GREEN}[🌿]${NC} $1"; }
warn()  { echo -e "${AMBER}[⚠]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }

# ── 1. Install scripts ────────────────────────────────────────
info "Installing scripts to ${BIN_DIR}..."
mkdir -p "$BIN_DIR"
cp "$SCRIPT_DIR/pomodoro-ctl.sh" "$BIN_DIR/pomodoro-ctl"
cp "$SCRIPT_DIR/pomodoro-waybar.sh" "$BIN_DIR/pomodoro-waybar"
chmod +x "$BIN_DIR/pomodoro-ctl"
chmod +x "$BIN_DIR/pomodoro-waybar"
info "Scripts installed ✓"

# ── 2. Patch Waybar config (all in Python for safe JSONC handling) ──
if [[ -f "$WAYBAR_CONFIG" ]]; then
    if grep -q "custom/pomodoro" "$WAYBAR_CONFIG"; then
        warn "Waybar config already contains custom/pomodoro — skipping"
    else
        info "Patching Waybar config..."
        cp "$WAYBAR_CONFIG" "${WAYBAR_CONFIG%.jsonc}.jsonc.bak.$(date +%s)"

        if command -v python3 &>/dev/null; then
            python3 - "$WAYBAR_CONFIG" <<'PYEOF'
import json
import re
import sys

config_path = sys.argv[1]

with open(config_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Strip single-line // comments (string-aware parser)
result = []
i = 0
in_string = False
escape_next = False
while i < len(content):
    c = content[i]
    if escape_next:
        result.append(c)
        escape_next = False
        i += 1
        continue
    if c == '\\' and in_string:
        result.append(c)
        escape_next = True
        i += 1
        continue
    if c == '"' and not escape_next:
        in_string = not in_string
        result.append(c)
        i += 1
        continue
    if not in_string and c == '/' and i + 1 < len(content) and content[i + 1] == '/':
        while i < len(content) and content[i] != '\n':
            i += 1
        continue
    result.append(c)
    i += 1

clean = ''.join(result)

# Remove trailing commas before } or ]
clean = re.sub(r',(\s*[}\]])', r'\1', clean)

try:
    config = json.loads(clean)
except json.JSONDecodeError as e:
    print(f"Error parsing Waybar config: {e}", file=sys.stderr)
    sys.exit(1)

# Add "custom/pomodoro" to modules-right, before "group/tray-expander"
if "modules-right" in config:
    mods = config["modules-right"]
    if "custom/pomodoro" not in mods:
        try:
            idx = mods.index("group/tray-expander")
            mods.insert(idx, "custom/pomodoro")
        except ValueError:
            mods.insert(0, "custom/pomodoro")

# Add the custom/pomodoro module definition
config["custom/pomodoro"] = {
    "exec": "pomodoro-waybar",
    "return-type": "json",
    "interval": 1,
    "signal": 11,
    "on-click": "pomodoro-ctl toggle",
    "on-click-right": "pomodoro-ctl stop",
    "on-click-middle": "pomodoro-ctl skip",
    "tooltip": True,
    "format": "{}"
}

with open(config_path, 'w', encoding='utf-8') as f:
    json.dump(config, f, indent=2, ensure_ascii=False)
    f.write('\n')

print("OK")
PYEOF
            if [[ $? -eq 0 ]]; then
                info "Waybar config patched ✓"
            else
                error "Failed to patch Waybar config — please add the module manually (see README.md)"
            fi
        else
            error "python3 not found — please add the module manually (see README.md)"
        fi
    fi
else
    warn "Waybar config not found at ${WAYBAR_CONFIG}"
    warn "Please add the module manually (see README.md)"
fi

# ── 3. Patch Waybar style ─────────────────────────────────────
if [[ -f "$WAYBAR_STYLE" ]]; then
    if grep -q "custom-pomodoro" "$WAYBAR_STYLE"; then
        warn "Waybar style already contains pomodoro styles — skipping"
    else
        info "Patching Waybar style..."
        cp "$WAYBAR_STYLE" "${WAYBAR_STYLE%.css}.css.bak.$(date +%s)"

        cat >> "$WAYBAR_STYLE" <<'CSS'

/* ═══ Solarpunk Pomodoro Timer ═══ */
#custom-pomodoro {
  margin: 0 8px;
  padding: 0 6px;
  min-width: 12px;
  transition: all 0.5s ease;
  font-size: 11px;
}

#custom-pomodoro.idle {
  color: #8faa80;
  opacity: 0.7;
}

#custom-pomodoro.idle:hover {
  opacity: 1.0;
  color: #a3be8c;
}

#custom-pomodoro.work {
  color: #a3be8c;
  text-shadow: 0 0 8px rgba(163, 190, 140, 0.4);
  animation: solarbeam-pulse 3s ease-in-out infinite;
}

#custom-pomodoro.break {
  color: #ebcb8b;
  text-shadow: 0 0 6px rgba(235, 203, 139, 0.3);
  animation: moonlight-glow 2s ease-in-out infinite;
}

#custom-pomodoro.paused {
  color: #d08770;
  opacity: 0.8;
  animation: pause-blink 1.5s ease-in-out infinite;
}

@keyframes solarbeam-pulse {
  0%, 100% { opacity: 0.9; }
  50% { opacity: 1.0; text-shadow: 0 0 12px rgba(163, 190, 140, 0.6); }
}

@keyframes moonlight-glow {
  0%, 100% { opacity: 0.85; }
  50% { opacity: 1.0; text-shadow: 0 0 10px rgba(235, 203, 139, 0.5); }
}

@keyframes pause-blink {
  0%, 100% { opacity: 0.5; }
  50% { opacity: 1.0; }
}
CSS
        info "Waybar style patched ✓"
    fi
else
    warn "Waybar style not found at ${WAYBAR_STYLE}"
fi

# ── 4. Patch Hyprland bindings ─────────────────────────────────
if [[ -f "$HYPR_BINDINGS" ]]; then
    if grep -q "pomodoro-ctl" "$HYPR_BINDINGS"; then
        warn "Hyprland bindings already contain pomodoro — skipping"
    else
        info "Patching Hyprland bindings..."
        cp "$HYPR_BINDINGS" "${HYPR_BINDINGS%.conf}.conf.bak.$(date +%s)"

        cat >> "$HYPR_BINDINGS" <<'BINDINGS'

# 🌿 Solarpunk Pomodoro Timer
bindd = SUPER SHIFT, T, Pomodoro toggle, exec, pomodoro-ctl toggle
bindd = SUPER SHIFT ALT, T, Pomodoro stop, exec, pomodoro-ctl stop
bindd = SUPER SHIFT CTRL, T, Pomodoro skip, exec, pomodoro-ctl skip
BINDINGS
        info "Hyprland bindings patched ✓"
    fi
else
    warn "Hyprland bindings not found at ${HYPR_BINDINGS}"
fi

# ── 5. Reload ──────────────────────────────────────────────────
info "Reloading Waybar..."
if pkill waybar 2>/dev/null; then
    sleep 0.5
    waybar &
    disown
    info "Waybar reloaded ✓"
else
    warn "Waybar not running — it will pick up changes on next start"
fi

echo ""
info "═══════════════════════════════════════════════"
info "  🌿 Solarpunk Pomodoro installed!"
info ""
info "  Shortcuts:"
info "    Super+Shift+T       → Start/Pause timer"
info "    Super+Shift+Alt+T   → Stop/Reset"
info "    Super+Shift+Ctrl+T  → Skip phase"
info ""
info "  Click the 🌱 in your topbar to toggle!"
info "═══════════════════════════════════════════════"
