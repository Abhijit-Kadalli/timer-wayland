# 🌿 Solarpunk Pomodoro Timer

A Pomodoro timer that lives in your Omarchy Waybar topbar. Watch a plant grow and charge a **Solar Beam** as you focus — then rest under moonlight during breaks.

```
  Work:   🌱 seed     →  🌿 leaf··    →  🌳 charge···· →  💥 SOLARBEAM!
  Break:  🌙 ～·～ rest  →  💤 ～·～ rest  →  🌙 ·～· rest
  Idle:   ✦ 🌱 ready
```

## Quick Install

```bash
git clone <this-repo> ~/Desktop/personal/timer-wayland
cd ~/Desktop/personal/timer-wayland
chmod +x install.sh
./install.sh
```

The installer will:
1. Copy `pomodoro-ctl` and `pomodoro-waybar` to `~/.local/bin/`
2. Add the `custom/pomodoro` module to your Waybar config
3. Add Solarpunk CSS styles to your Waybar stylesheet
4. Add keybindings to your Hyprland config
5. Reload Waybar

## Keybindings

| Shortcut | Action |
|----------|--------|
| `Super + Shift + T` | Start/Pause timer |
| `Super + Shift + Alt + T` | Stop/Reset timer |
| `Super + Shift + Ctrl + T` | Skip to next phase |

You can also **click** the timer module in Waybar:
- **Left click** → Toggle (start/pause)
- **Right click** → Stop/Reset
- **Middle click** → Skip phase

## How It Works

### The Solar Beam Charge (Work Phase — 50 min)

Your focus literally grows a solar beam. The animation progresses through stages based on how much time you've worked:

| Progress | Icon | Label | Visual |
|----------|------|-------|--------|
| 0-8% | 🌱 | seed | Just planted |
| 8-20% | 🌱 | sprout | First sparks |
| 20-35% | 🌿 | leaf | Leaves unfurling |
| 35-50% | 🌿 | solar | Gathering energy |
| 50-65% | 🌳 | charge | Full tree, energy building |
| 65-80% | 🌳 | surge | Power surging |
| 80-93% | ☀️ | beam | Almost there! |
| 93-100% | 💥 | SOLARBEAM | Maximum power! |

A twinkling dot trail (`·✦⚡`) animates as you progress.

### Moonlit Regeneration (Break Phase — 10 min)

After your solar beam fires, rest under the moonlight:

```
🌙 ～·～ rest 09:15    →    💤 ～·～ rest 04:32    →    🌙 ·～· rest 01:00
```

### Pause State

Press `Super+Shift+T` again to pause. The icon blinks:

```
⏸ 🌿 32:15    →    ⏸   32:15    (blinking)
```

### Tooltips

Hover over the module for detailed info:
- Progress bar with percentage
- Time remaining
- Cycle count
- Random Solarpunk motivational quotes

## Manual Integration

If you prefer to integrate manually instead of using `install.sh`:

### Step 1: Copy Scripts

```bash
mkdir -p ~/.local/bin
cp pomodoro-ctl.sh ~/.local/bin/pomodoro-ctl
cp pomodoro-waybar.sh ~/.local/bin/pomodoro-waybar
chmod +x ~/.local/bin/pomodoro-ctl ~/.local/bin/pomodoro-waybar
```

Make sure `~/.local/bin` is in your `PATH`. On Omarchy this should be the case by default.

### Step 2: Add Waybar Module

Edit `~/.config/waybar/config.jsonc`:

1. Add `"custom/pomodoro"` to `modules-right`:

```jsonc
"modules-right": [
    "custom/pomodoro",    // ← add this
    "group/tray-expander",
    "bluetooth",
    // ... rest of modules
],
```

2. Add the module definition (anywhere in the top-level object):

```jsonc
"custom/pomodoro": {
    "exec": "pomodoro-waybar",
    "return-type": "json",
    "interval": 1,
    "signal": 9,
    "on-click": "pomodoro-ctl toggle",
    "on-click-right": "pomodoro-ctl stop",
    "on-click-middle": "pomodoro-ctl skip",
    "tooltip": true,
    "format": "{}"
}
```

### Step 3: Add Waybar Styles

Append to `~/.config/waybar/style.css`:

```css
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
```

### Step 4: Add Hyprland Keybindings

Append to `~/.config/hypr/bindings.conf`:

```
# 🌿 Solarpunk Pomodoro Timer
bindd = SUPER SHIFT, T, Pomodoro toggle, exec, pomodoro-ctl toggle
bindd = SUPER SHIFT ALT, T, Pomodoro stop, exec, pomodoro-ctl stop
bindd = SUPER SHIFT CTRL, T, Pomodoro skip, exec, pomodoro-ctl skip
```

### Step 5: Reload

```bash
# Reload Waybar
pkill waybar && sleep 0.5 && waybar &

# Or just log out and back in to pick up all changes
```

## Customization

### Timer Durations

Set environment variables before the scripts run:

```bash
export POMODORO_WORK_MINS=25    # default: 50
export POMODORO_BREAK_MINS=5    # default: 10
```

To make permanent, add to `~/.config/hypr/envs.conf`:

```
env = POMODORO_WORK_MINS, 25
env = POMODORO_BREAK_MINS, 5
```

### Colors

Edit the CSS in `~/.config/waybar/style.css`. The Solarpunk palette:
- **Work**: `#a3be8c` (sage green) — from Nord palette, matches Omarchy themes
- **Break**: `#ebcb8b` (warm amber)
- **Paused**: `#d08770` (burnt orange)
- **Idle**: `#8faa80` (muted green)

## Uninstall

```bash
cd ~/Desktop/personal/timer-wayland
chmod +x uninstall.sh
./uninstall.sh
```

Or manually:
1. Remove `~/.local/bin/pomodoro-ctl` and `~/.local/bin/pomodoro-waybar`
2. Remove `custom/pomodoro` from Waybar config and style
3. Remove pomodoro lines from Hyprland bindings
4. Reload Waybar

## Files

```
timer-wayland/
├── pomodoro-ctl.sh      # Timer controller (toggle/stop/skip/status)
├── pomodoro-waybar.sh   # Waybar status output (JSON + animation)
├── install.sh           # Automated installer
├── uninstall.sh         # Automated uninstaller
└── README.md            # This file
```

## Tech Details

- **State file**: `/tmp/pomodoro-state` — survives until reboot
- **Daemon PID**: `/tmp/pomodoro-daemon.pid`
- **Waybar signal**: `RTMIN+9` (signal 9) — triggers instant refresh
- **Dependencies**: `bash`, `notify-send`, `sed`, `python3` (for install only)
