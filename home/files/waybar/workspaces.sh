#!/usr/bin/env bash
set -uo pipefail

ICON_DOT="•"
ICON_PACMAN="󰮯"
ICON_CANDY="󰊠"

render() {
  local active_id
  active_id=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1')
  local ids
  ids=$(hyprctl workspaces -j 2>/dev/null | jq -r '[.[] | select(.id > 0) | .id] | sort | .[]')

  if [[ -z "$ids" ]]; then
    ids="$active_id"
  fi

  local out=""
  local id
  for id in $ids; do
    if (( id < active_id )); then
      out+="<span foreground='#6c7086'>${ICON_DOT}</span> "
    elif (( id == active_id )); then
      out+="<span foreground='#f9e2af'>${ICON_PACMAN}</span> "
    else
      out+="<span foreground='#f5c2e7'>${ICON_CANDY}</span> "
    fi
  done

  out="${out% }"
  jq -cn --arg text "$out" --arg tip "Workspace $active_id" '{text: $text, tooltip: $tip}'
}

render

SOCK="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
while [[ ! -S "$SOCK" ]]; do
  sleep 0.5
done

socat -U - "UNIX-CONNECT:$SOCK" | while read -r line; do
  case "$line" in
    workspace*|createworkspace*|destroyworkspace*|focusedmon*|moveworkspace*)
      render
      ;;
  esac
done
