#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_cmd git
need_workspace
section "FAST-FORWARD ALL OFFICIAL SOURCES + REFRESH PINNED VENDOR TREES"
cd "$CUTEFISH_SRC_DIR"
REPOS=(
    . cutefish-toolkit cutefish-framework cutefish-core cutefish-compositor
    filemanager icons wallpapers settings terminal xdg-desktop-portal-cutefish
)
if [[ "$BUILD_CUTEFISH_DM" == "1" ]]; then
    REPOS+=(cutefish-dm)
fi
if [[ "$BUILD_ALL_APPS" == "1" ]]; then
    REPOS+=(qt-plugins text-editor video-player calendar calculator clock
            disk-utility preview system-monitor)
fi
if [[ "$BUILD_COMPUTER_USE" == "1" ]]; then
    REPOS+=(cutefish-computer-use)
fi

for repo in "${REPOS[@]}"; do
    [[ -d "$repo/.git" ]] || die "Missing Git checkout: $repo. Run 09-clone-upstream.sh."
    if [[ -n "$(git -C "$repo" status --porcelain)" ]]; then
        die "Working tree is dirty in '$repo'. Commit/back up local edits before updating."
    fi
done

for repo in "${REPOS[@]}"; do
    log "Pulling $repo (ff-only)"
    git -C "$repo" pull --ff-only
done

bash ./cutefish-toolkit/scripts/fetch-skia.sh
bash ./cutefish-framework/scripts/fetch-pdfium.sh
cat <<EOF

[OK] All source trees fast-forwarded and pinned Skia/PDFium refreshed.
Next: run scripts/12-build-all-components.sh.
libghostty-vt is not rebuilt automatically; upstream says to rebuild only when
terminal's README requests a newer version.
EOF
