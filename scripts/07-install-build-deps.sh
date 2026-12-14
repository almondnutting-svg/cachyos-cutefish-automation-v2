#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "INSTALL REQUIRED + ALL OPTIONAL BUILD DEPENDENCIES"
PACKAGES=(
    # Wayland / graphics / input / system interfaces
    wayland wayland-protocols libglvnd mesa libdrm libinput seatd systemd-libs pam
    libxkbcommon fontconfig freetype2 harfbuzz icu expat
    # Image codecs and Skia / PDFium dependencies
    libpng libjpeg-turbo zlib libwebp libtiff libheif libjxl lcms2 openjpeg2 highway abseil-cpp
    # PipeWire / media / VA-API
    pipewire ffmpeg libva
    # XCB support for Xwayland applications
    libxcb
    # File manager / archive / removable media / network shares
    libarchive fuse3 libmtp smbclient libssh libzip libxcrypt libxcursor pcre2 systemd-libs
    # Translations / icons / tests
    gtk3 gtest
    # Every optional Cutefish feature
    qt6-base qt6-declarative librsvg mpv libical
    # Rust MCP / computer-use component
    rust cargo
)
sudo pacman -S --needed "${PACKAGES[@]}"
printf '\n[OK] Build dependencies installed. The next script audits actual pkg-config module availability.\n'
