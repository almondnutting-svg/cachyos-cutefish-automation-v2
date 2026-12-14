#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "RATE CACHYOS / ARCH MIRRORS"
if ! command -v cachyos-rate-mirrors >/dev/null 2>&1; then
    sudo pacman -S --needed cachyos-rate-mirrors
fi
need_cmd cachyos-rate-mirrors

STAMP="$(date +%Y%m%d-%H%M%S)"
for f in /etc/pacman.d/mirrorlist /etc/pacman.d/cachyos-mirrorlist \
         /etc/pacman.d/cachyos-v3-mirrorlist /etc/pacman.d/cachyos-v4-mirrorlist; do
    [[ -f "$f" ]] && sudo cp -a "$f" "$f.before-cutefish-$STAMP"
done

sudo cachyos-rate-mirrors
printf '\nTop Arch mirrors:\n'
grep -E '^Server[[:space:]]*=' /etc/pacman.d/mirrorlist 2>/dev/null | head -n 8 || true
printf '\nTop CachyOS mirrors:\n'
grep -E '^Server[[:space:]]*=' /etc/pacman.d/cachyos-mirrorlist 2>/dev/null | head -n 8 || true
printf '\n[OK] CachyOS mirror ranking complete.\n'
