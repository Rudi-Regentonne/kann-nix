#!/usr/bin/env bash

BLANK="$HOME/.config/waybar/blank.png"

CLASS=$(hyprctl activewindow -j | jq -r .class 2>/dev/null)
if [ "$CLASS" = "null" ] || [ -z "$CLASS" ]; then
  echo "$BLANK"
  exit 0
fi

APP_DIRS=(
  "$HOME/.local/share/applications"
  "$HOME/.nix-profile/share/applications"
  "/etc/profiles/per-user/${USER}/share/applications"
  "/run/current-system/sw/share/applications"
)
ICON_DIRS=(
  "$HOME/.local/share/icons"
  "$HOME/.nix-profile/share/icons"
  "/etc/profiles/per-user/${USER}/share/icons"
  "/run/current-system/sw/share/icons"
)

desktop=""
for dir in "${APP_DIRS[@]}"; do
  [ -d "$dir" ] || continue
  desktop=$(grep -l -i -r "StartupWMClass=${CLASS}" "$dir" 2>/dev/null | head -1 || true)
  [ -n "$desktop" ] && break
done

ICON_NAME=""
if [ -n "$desktop" ]; then
  ICON_NAME=$(grep -m1 '^Icon=' "$desktop" | cut -d= -f2)
fi
[ -z "$ICON_NAME" ] && ICON_NAME="$CLASS"

ICON_PATH=""
for dir in "${ICON_DIRS[@]}"; do
  [ -d "$dir" ] || continue
  ICON_PATH=$(find "$dir" \( -name "${ICON_NAME}.svg" -o -name "${ICON_NAME}.png" \) -print -quit 2>/dev/null || true)
  [ -n "$ICON_PATH" ] && break
done

if [ -n "$ICON_PATH" ] && [ -f "$ICON_PATH" ]; then
  echo "$ICON_PATH"
else
  echo "$BLANK"
fi
