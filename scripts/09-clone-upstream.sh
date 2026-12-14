#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_cmd git
section "CLONE ALL OFFICIAL CUTEFISH REPOSITORIES"
mkdir -p "$(dirname "$CUTEFISH_SRC_DIR")"
if [[ ! -d "$CUTEFISH_SRC_DIR/.git" ]]; then
    [[ ! -e "$CUTEFISH_SRC_DIR" ]] || die "$CUTEFISH_SRC_DIR exists but is not a Git checkout. Move it aside or set CUTEFISH_SRC_DIR in config/build.conf."
    git clone https://github.com/cutefishos/cutefish.git "$CUTEFISH_SRC_DIR"
else
    log "Workspace already exists: $CUTEFISH_SRC_DIR"
fi

REPOS=(
    cutefish-toolkit cutefish-framework cutefish-core cutefish-compositor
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

cd "$CUTEFISH_SRC_DIR"
for repo in "${REPOS[@]}"; do
    if [[ -d "$repo/.git" ]]; then
        log "Already cloned: $repo"
    elif [[ -e "$repo" ]]; then
        die "$repo exists but is not a Git checkout. Inspect it before continuing."
    else
        git clone "https://github.com/cutefishos/$repo.git" "$repo"
    fi
done

printf '\nCloned component count: %s\n' "${#REPOS[@]}"
printf 'Official source organization: https://github.com/cutefishos\n'
printf '[OK] Full upstream source tree prepared.\n'
