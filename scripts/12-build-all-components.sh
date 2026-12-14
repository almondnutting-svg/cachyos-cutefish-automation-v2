#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_cmd cmake
need_cmd pkg-config
need_workspace
section "BUILD EVERY CUTEFISH COMPONENT + ALL OPTIONAL APPS"
pkg-config --exists cutefish-ghostty-vt || die "Run 11-build-ghostty-vt.sh first."
[[ "$BUILD_ALL_APPS" == "1" ]] || die "BUILD_ALL_APPS is not 1. This profile is intended to build every upstream component."

REPOS=(cutefish-toolkit cutefish-framework)
if [[ "$BUILD_ALL_APPS" == "1" ]]; then
    REPOS+=(qt-plugins)
fi
REPOS+=(icons cutefish-core)
if [[ "$BUILD_CUTEFISH_DM" == "1" ]]; then
    REPOS+=(cutefish-dm)
fi
REPOS+=(filemanager terminal xdg-desktop-portal-cutefish settings)
if [[ "$BUILD_ALL_APPS" == "1" ]]; then
    REPOS+=(system-monitor text-editor video-player calendar calculator clock
            disk-utility preview)
fi
REPOS+=(cutefish-compositor wallpapers)

mkdir -p "$CUTEFISH_SRC_DIR/build"
cd "$CUTEFISH_SRC_DIR"
printf 'Build jobs      : %s (nproc=%s)\n' "$BUILD_JOBS" "$NPROC_JOBS"
printf 'CMake build type: Release\n'
printf 'BUILD_TESTING   : %s\n' "$BUILD_TESTING"
printf 'Install prefix  : /usr (required by upstream session paths)\n'
warn "This installs upstream files directly into /usr. CMake install_manifest.txt files are retained for uninstall."

for repo in "${REPOS[@]}"; do
    [[ -f "$repo/CMakeLists.txt" ]] || die "Missing CMakeLists.txt in $repo. Re-run 09-clone-upstream.sh."
    build_dir="build/$repo"
    section "CONFIGURE / BUILD / TEST / INSTALL: $repo"
    cmake -S "$repo" -B "$build_dir" -G Ninja \
        -DCMAKE_INSTALL_PREFIX=/usr \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_TESTING="$BUILD_TESTING"
    cmake --build "$build_dir" --parallel "$BUILD_JOBS"
    if [[ "$BUILD_TESTING" == "ON" ]]; then
        ctest --test-dir "$build_dir" --output-on-failure
    fi
    sudo cmake --install "$build_dir"
    log "Finished: $repo"
done

if [[ "$BUILD_COMPUTER_USE" == "1" ]]; then
    section "BUILD OPTIONAL RUST MCP COMPONENT: cutefish-computer-use"
    CARGO_REPO="$CUTEFISH_SRC_DIR/cutefish-computer-use"
    [[ -f "$CARGO_REPO/Cargo.toml" ]] || die "Cargo.toml missing in cutefish-computer-use."
    CARGO_CFG="$CARGO_REPO/.cargo/config.toml"
    CARGO_CFG_SAVE="$CARGO_REPO/.cargo/config.toml.cutefish-automation-save"
    RESTORE_CARGO_CFG=0
    restore_cargo_config() {
        if [[ "$RESTORE_CARGO_CFG" == "1" && -f "$CARGO_CFG_SAVE" ]]; then
            mv -f "$CARGO_CFG_SAVE" "$CARGO_CFG"
            log "Restored upstream .cargo/config.toml"
        fi
    }
    trap restore_cargo_config EXIT
    if [[ -f "$CARGO_CFG" ]]; then
        mv "$CARGO_CFG" "$CARGO_CFG_SAVE"
        RESTORE_CARGO_CFG=1
        log "Temporarily moved Debian-specific Cargo config so Cargo can resolve crates.io dependencies on CachyOS."
    fi
    (cd "$CARGO_REPO" && cargo build --release)
    [[ -x "$CARGO_REPO/target/release/cutefish-computer-use" ]] || die "Rust output binary missing."
    sudo install -Dm755 "$CARGO_REPO/target/release/cutefish-computer-use" /usr/bin/cutefish-computer-use
    restore_cargo_config
    RESTORE_CARGO_CFG=0
    trap - EXIT
fi

printf '\n[OK] All configured Cutefish CMake components and optional apps were built and installed.\n'
printf 'Build manifests: %s/build/*/install_manifest.txt\n' "$CUTEFISH_SRC_DIR"
