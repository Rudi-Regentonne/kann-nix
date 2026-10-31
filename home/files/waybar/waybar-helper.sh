#!/usr/bin/env bash

handle() {
  case $1 in
  activewindowv2*)
    # 1. Check if waybar is actually running
    if pgrep -x "waybar" >/dev/null; then
      # 2. Send the signal
      pkill -x -RTMIN+10 waybar
    fi
    ;;
  esac
}

# Listen to the Hyprland socket
# Added a small 2-second sleep to let Waybar initialize before we start poking it
sleep 2

socat -U - UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock | while read -r line; do
  handle "$line"
done
