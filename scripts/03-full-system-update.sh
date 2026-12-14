#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "FULL CACHYOS ROLLING UPDATE"
warn "This is a full system upgrade. Do not close the terminal or interrupt pacman during package transactions."
confirm "Run sudo pacman -Syu?" || { log "Cancelled."; exit 0; }
sudo pacman -Syu
printf '\nInstalled versions:\n'
pacman -Q pacman glibc systemd cachyos-keyring cachyos-mirrorlist 2>/dev/null || true
printf '\n[OK] Full update finished. Reboot before continuing if kernel, glibc, systemd, Mesa or GPU drivers were updated.\n'
