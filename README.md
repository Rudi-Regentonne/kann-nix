
## Machines

- **Frank** — Framework 13 laptop 
- **Heinz** — Desktop PC

## Overview

- **Wiped-on-reboot root (Impermanence):** The root filesystem (`/`) runs in RAM (`tmpfs`) and resets on every reboot. Only `/home`, `/nix`, and explicitly kept system state in `/persist` (like Wi-Fi, Bluetooth, fingerprints, and keys) survive.
- **Encrypted & verified boot:** Full-disk encryption (LUKS2 + Btrfs via `disko`) with TPM2 auto-unlock and Secure Boot (`lanzaboote`).
- **Desktop:** Wayland desktop powered by **Hyprland**, with a ReGreet login screen and Plymouth boot splash, configured per-user via `home-manager`.

## Repo layout

- `flake.nix` — Entry point tying all inputs, hosts, and the installer ISO together
- `hosts/` — Machine-specific settings and disk layouts (`frank/`, `heinz/`)
- `modules/` — Reusable system, disk, VPN, and hardware modules
- `home/` — User apps, shell aliases, dotfiles, and per-host monitor configs
- `iso/` & `secrets/` — Custom installer ISO and encrypted secrets
