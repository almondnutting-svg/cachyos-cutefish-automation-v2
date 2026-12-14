#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

section "AUDIT UPSTREAM PKG-CONFIG REQUIREMENTS"
need_cmd pkg-config
MODULES=(
    wayland-client wayland-server wayland-egl wayland-protocols egl glesv2
    xkbcommon libsystemd fontconfig freetype2 harfbuzz icu-uc icu-i18n expat
    libpng libjpeg zlib libwebp libtiff-4 libheif libjxl libjxl_threads
    libpipewire-0.3 libspa-0.2 harfbuzz-subset lcms2 libopenjp2 libhwy
    absl_flat_hash_set absl_inlined_vector absl_cleanup gbm libdrm
    libavcodec libavformat libavutil libswscale libva libinput libseat libudev
    xcb xcb-composite xcb-xfixes xcb-shape xcb-sync libarchive fuse3 libmtp
    smbclient libssh libzip libcrypt xcursor libpcre2-8 mpv libcurl libical
    librsvg-2.0 Qt6Core Qt6Gui Qt6Widgets Qt6DBus Qt6Quick
)
MISSING=()
for module in "${MODULES[@]}"; do
    if pkg-config --exists "$module"; then
        printf '[ OK ] %-24s %s\n' "$module" "$(pkg-config --modversion "$module" 2>/dev/null || printf 'present')"
    else
        printf '[MISS] %s\n' "$module"
        MISSING+=("$module")
    fi
done

printf '\nVersion floors:\n'
pkg-config --atleast-version=1.23 wayland-client || MISSING+=("wayland-client>=1.23")
pkg-config --atleast-version=1.39 wayland-protocols || MISSING+=("wayland-protocols>=1.39")
pkg-config --atleast-version=0.3.65 libpipewire-0.3 || MISSING+=("libpipewire-0.3>=0.3.65")
pkg-config --atleast-version=2.0 mpv || MISSING+=("mpv>=2.0 (libmpv>=0.35)")
for cmd in wayland-scanner msgfmt gtk-update-icon-cache; do
    command -v "$cmd" >/dev/null 2>&1 || MISSING+=("command:$cmd")
done

if (( ${#MISSING[@]} > 0 )); then
    printf '\nMissing requirements:\n'
    printf '  - %s\n' "${MISSING[@]}"
    cat <<'HELP'

Use Arch file-database search to find the package owning a missing .pc file:
  sudo pacman -Fy
  pacman -F <module-name>.pc

For modules without a .pc file, search the matching library/header package.
Do not continue to the build until all required and all optional modules are found.
HELP
    exit 1
fi
printf '\n[OK] All checked upstream modules and minimum versions are present.\n'
