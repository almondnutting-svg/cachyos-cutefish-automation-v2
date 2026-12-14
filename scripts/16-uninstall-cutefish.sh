#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_workspace
need_cmd systemctl
section "UNINSTALL FILES INSTALLED BY CUTEFISH CMAKE MANIFESTS"
warn "This removes files recorded by every Cutefish CMake install_manifest.txt plus the custom libghostty-vt and computer-use files."
confirm "Proceed with Cutefish uninstall?" || { log "Cancelled."; exit 0; }

if systemctl is-enabled cutefish-dm.service >/dev/null 2>&1; then
    sudo systemctl disable --now cutefish-dm.service || true
    if [[ -x /usr/bin/sddm ]]; then
        sudo systemctl enable sddm.service || true
    fi
fi

MANIFEST_COUNT=0
while IFS= read -r -d '' manifest; do
    MANIFEST_COUNT=$((MANIFEST_COUNT + 1))
    log "Removing files listed in $manifest"
    while IFS= read -r path; do
        [[ -n "$path" ]] && sudo rm -f -- "$path"
    done < "$manifest"
done < <(find "$CUTEFISH_SRC_DIR/build" -type f -name install_manifest.txt -print0 2>/dev/null)

sudo rm -f /usr/bin/cutefish-computer-use
sudo rm -rf /usr/lib/cutefish-ghostty-vt /usr/include/cutefish-ghostty-vt
sudo rm -f /usr/share/pkgconfig/cutefish-ghostty-vt.pc
printf '\nProcessed manifests: %s\n' "$MANIFEST_COUNT"
printf '[OK] Manifest-based removal finished. Runtime dependencies and source files were intentionally retained.\n'
