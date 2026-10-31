#!/usr/bin/env bash
# swaync, not mako. The old script called makoctl.
if swaync-client -D 2>/dev/null | grep -q true; then
  echo ''
else
  echo ''
fi
