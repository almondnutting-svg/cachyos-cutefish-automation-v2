#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

require_pacman
section "INSTALL CUTEFISH RUNTIME DEPENDENCIES"
PACKAGES=(
    accountsservice polkit gsettings-desktop-schemas xdg-user-dirs
    networkmanager bluez bluez-utils upower power-profiles-daemon udisks2
    fuse3 pipewire pipewire-pulse wireplumber gnome-keyring libsecret
    xdg-desktop-portal xdg-desktop-portal-gtk xorg-xwayland
    adwaita-icon-theme hicolor-icon-theme sddm qt6-wayland
    e2fsprogs exfatprogs dosfstools ntfs-3g btrfs-progs xfsprogs
)
sudo pacman -S --needed "${PACKAGES[@]}"
printf '\n[OK] Runtime dependencies installed.\n'
