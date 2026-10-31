#!/usr/bin/env bash
# install.sh -- Entry point for fresh NixOS installation.
# Delegates to iso/installer.sh (supports interactive host, disk, and USB/YubiKey selection).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "${SCRIPT_DIR}/iso/installer.sh" "$@"
