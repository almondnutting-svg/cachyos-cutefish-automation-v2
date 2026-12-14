#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "INSTALL BUILD TOOLCHAIN / AUR MANAGERS"
PACKAGES=(
    base-devel git cmake ninja pkgconf clang python gettext curl minisign
    rust cargo rate-mirrors cachyos-rate-mirrors shelly
)
sudo pacman -S --needed "${PACKAGES[@]}"

# Paru is not installed by default on current CachyOS releases. Install it when
# the configured CachyOS/Arch repositories expose the package; Shelly remains available.
if pacman -Si paru >/dev/null 2>&1; then
    sudo pacman -S --needed paru
else
    warn "paru is not currently resolvable from enabled repositories; Shelly is installed as the CachyOS-recommended package manager."
fi

for cmd in git cmake ninja pkg-config clang python curl minisign cargo rustc rate-mirrors; do
    need_cmd "$cmd"
done
printf '\nVersions:\n'
git --version
cmake --version | head -n 1
clang --version | head -n 1
rustc --version
cargo --version
printf '\n[OK] Build toolchain installed.\n'
