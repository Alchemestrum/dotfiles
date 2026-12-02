#!/bin/bash
# Show eww widgets when workspace 6 is active on HDMI-A-1, hide otherwise

SOCKET="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

active_ws_on_asus() {
    hyprctl monitors -j 2>/dev/null \
        | python3 -c "
import sys, json
for m in json.load(sys.stdin):
    if m['name'] == 'HDMI-A-1':
        print(m['activeWorkspace']['id'])
" 2>/dev/null
}

apply_state() {
    local ws
    ws=$(active_ws_on_asus)
    if [[ "$ws" == "6" ]]; then
        eww open desk-widgets 2>/dev/null
    else
        eww close desk-widgets 2>/dev/null
    fi
}

# Apply initial state
apply_state

# Watch for workspace/monitor changes
socat -u "UNIX-CONNECT:$SOCKET" - 2>/dev/null | while IFS= read -r line; do
    event="${line%%>>*}"
    case "$event" in
        workspace|workspacev2|focusedmon|monitoraddedv2|monitorremoved)
            apply_state
            ;;
    esac
done
