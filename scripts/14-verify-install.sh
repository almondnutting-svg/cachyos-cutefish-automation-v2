#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

section "VERIFY CUTEFISH INSTALLATION"
need_workspace
FAIL=0

printf 'Wayland sessions:\n'
if [[ -d /usr/share/wayland-sessions ]]; then
    find /usr/share/wayland-sessions -maxdepth 1 -type f -name '*.desktop' -printf '%f\n' | sort
    if ! grep -ilE 'Cutefish|cutefish-compositor' /usr/share/wayland-sessions/*.desktop >/dev/null 2>&1; then
        warn "No Cutefish Wayland session entry found."
        FAIL=1
    fi
else
    warn "/usr/share/wayland-sessions does not exist."
    FAIL=1
fi

printf '\nInstalled Cutefish commands (if present):\n'
for bin in cutefish-compositor cutefish-session cutefish-filemanager cutefish-settings cutefish-terminal cutefish-computer-use; do
    if command -v "$bin" >/dev/null 2>&1; then
        printf '[ OK ] %-28s %s\n' "$bin" "$(command -v "$bin")"
    else
        printf '[MISS] %s\n' "$bin"
    fi
done

printf '\nCMake install manifests:\n'
find "$CUTEFISH_SRC_DIR/build" -mindepth 2 -maxdepth 2 -name install_manifest.txt -print 2>/dev/null | sort || true

printf '\nDisplay manager:\n'
systemctl is-enabled sddm.service 2>/dev/null || true
systemctl is-enabled cutefish-dm.service 2>/dev/null || true

if (( FAIL != 0 )); then
    die "Verification found missing session registration. Do not reboot into Cutefish yet."
fi
printf '\n[OK] Cutefish session entry detected. Review binaries and test the session after reboot.\n'
