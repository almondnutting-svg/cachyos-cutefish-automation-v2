#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
need_cmd systemctl
section "CONFIGURE NETWORK / BLUETOOTH / DISPLAY MANAGER"
sudo systemctl enable NetworkManager.service
sudo systemctl enable bluetooth.service

case "$DISPLAY_MANAGER" in
    sddm)
        [[ -x /usr/bin/sddm ]] || die "SDDM is not installed. Run 06-install-runtime-deps.sh."
        grep -ilE 'Cutefish|cutefish-compositor' /usr/share/wayland-sessions/*.desktop >/dev/null 2>&1 \
            || die "No Cutefish Wayland session entry found. Run 14-verify-install.sh and fix the build before enabling SDDM."
        if systemctl list-unit-files cutefish-dm.service --no-legend 2>/dev/null | grep -q cutefish-dm; then
            sudo systemctl disable cutefish-dm.service 2>/dev/null || true
        fi
        sudo systemctl enable sddm.service
        log "SDDM enabled. Choose 'Cutefish (Wayland)' on the greeter session selector."
        ;;
    cutefish-dm)
        [[ "$BUILD_CUTEFISH_DM" == "1" ]] || die "BUILD_CUTEFISH_DM is disabled in config/build.conf."
        systemctl list-unit-files cutefish-dm.service --no-legend 2>/dev/null | grep -q cutefish-dm \
            || die "cutefish-dm.service was not installed. Check the cutefish-dm build/install logs."
        if ! id cutefish-greeter >/dev/null 2>&1; then
            sudo useradd --system --user-group --home-dir /var/lib/cutefish-greeter --create-home cutefish-greeter
        fi
        sudo systemctl disable sddm.service 2>/dev/null || true
        sudo systemctl enable cutefish-dm.service
        log "Cutefish DM enabled. SDDM was disabled to avoid two display managers competing."
        ;;
    *)
        die "DISPLAY_MANAGER must be 'sddm' or 'cutefish-dm'. Current: $DISPLAY_MANAGER" ;;
esac

printf '\nEnabled units:\n'
systemctl is-enabled NetworkManager.service bluetooth.service 2>/dev/null || true
systemctl is-enabled display-manager.service 2>/dev/null || true
printf '\n[OK] Service configuration complete. No display manager was started in this shell.\n'
