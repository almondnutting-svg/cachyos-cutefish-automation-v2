#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "ENABLE MULTILIB / CHAOTIC-AUR"
STAMP="$(date +%Y%m%d-%H%M%S)"
sudo cp -a /etc/pacman.conf "/etc/pacman.conf.before-cutefish-repos-$STAMP"
CHANGED=0

if [[ "$ENABLE_MULTILIB" == "1" ]]; then
    if ! pacman-conf --repo-list | grep -qx multilib; then
        if grep -q '^#\[multilib\]' /etc/pacman.conf; then
            sudo sed -i \
                -e 's/^#\[multilib\]/[multilib]/' \
                -e '/^\[multilib\]/,/^$/s/^#Include[[:space:]]*=/Include =/' \
                /etc/pacman.conf
        else
            sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
        fi
        CHANGED=1
        log "Enabled multilib."
    else
        log "multilib already enabled."
    fi
fi

if [[ "$ENABLE_CHAOTIC_AUR" == "1" ]]; then
    KEY='3056513887B78AEB'
    sudo pacman-key --recv-key "$KEY" --keyserver keyserver.ubuntu.com
    sudo pacman-key --lsign-key "$KEY"
    sudo pacman -U \
        'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst' \
        'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst'

    if ! pacman-conf --repo-list | grep -qx chaotic-aur; then
        sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

[chaotic-aur]
Include = /etc/pacman.d/chaotic-mirrorlist
EOF
        CHANGED=1
    fi
    log "Chaotic-AUR configured from its official setup instructions."

    if [[ "$RATE_CHAOTIC_MIRRORS" == "1" ]] && command -v rate-mirrors >/dev/null 2>&1; then
        TMP="$(mktemp)"
        if rate-mirrors --save="$TMP" chaotic-aur && grep -qE '^Server[[:space:]]*=' "$TMP"; then
            sudo cp -a /etc/pacman.d/chaotic-mirrorlist "/etc/pacman.d/chaotic-mirrorlist.before-cutefish-$STAMP" 2>/dev/null || true
            sudo install -m 644 "$TMP" /etc/pacman.d/chaotic-mirrorlist
            log "Chaotic-AUR mirrorlist ranked and installed."
        else
            warn "Chaotic-AUR mirror ranking failed or returned no Server entries; existing mirrorlist kept."
        fi
        rm -f "$TMP"
    else
        warn "rate-mirrors unavailable or Chaotic mirror ranking disabled; using official mirrorlist order."
    fi
fi

if (( CHANGED == 1 )) || [[ "$ENABLE_CHAOTIC_AUR" == "1" ]]; then
    sudo pacman -Syu
fi
printf '\nActive repositories:\n'
pacman-conf --repo-list
printf '\n[OK] Repository configuration stage complete.\n'
