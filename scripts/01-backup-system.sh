#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "BACKUP PACMAN / SESSION CONFIGURATION"
STAMP="$(date +%Y%m%d-%H%M%S)"
DEST="$PROJECT_ROOT/backups/$STAMP"
mkdir -p "$DEST"

for path in \
    /etc/pacman.conf \
    /etc/pacman.d/mirrorlist \
    /etc/pacman.d/cachyos-mirrorlist \
    /etc/pacman.d/cachyos-v3-mirrorlist \
    /etc/pacman.d/cachyos-v4-mirrorlist \
    /etc/pacman.d/chaotic-mirrorlist \
    /etc/locale.conf; do
    if [[ -f "$path" ]]; then
        mkdir -p "$DEST$(dirname "$path")"
        sudo cp -a "$path" "$DEST$path"
        sudo chown "$(id -u):$(id -g)" "$DEST$path"
        log "Saved $path"
    fi
done

pacman-conf --repo-list > "$DEST/pacman-repositories.txt"
pacman -Qqe > "$DEST/explicit-packages.txt"
systemctl get-default > "$DEST/systemd-default-target.txt" 2>/dev/null || true
systemctl is-enabled display-manager.service > "$DEST/display-manager-enabled.txt" 2>&1 || true
printf '[OK] Backup directory: %s\n' "$DEST"
