#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

section "CACHYOS + CUTEFISH AUTOMATION REPORT"
source /etc/os-release
printf 'Date            : %s\n' "$(date --iso-8601=seconds)"
printf 'OS              : %s\n' "${PRETTY_NAME:-unknown}"
printf 'Kernel          : %s\n' "$(uname -r)"
printf 'CPU             : %s\n' "$(lscpu 2>/dev/null | awk -F: '/Model name/ {sub(/^[ \t]+/, "", $2); print $2; exit}')"
printf 'Logical CPUs    : %s\n' "$NPROC_JOBS"
printf 'RAM             : %s\n' "$(awk '/MemTotal/ {printf \"%.2f GiB\", $2/1024/1024}' /proc/meminfo)"
printf 'Build jobs      : %s\n' "$BUILD_JOBS"
printf 'Build testing   : %s\n' "$BUILD_TESTING"
printf 'Source path     : %s\n' "$CUTEFISH_SRC_DIR"
printf 'Display manager : %s\n' "$DISPLAY_MANAGER"
printf '\nRelevant package versions:\n'
for p in pacman cachyos-keyring cachyos-mirrorlist cmake clang ninja wayland wayland-protocols pipewire sddm qt6-base mpv libical rust cargo; do
    pacman -Q "$p" 2>/dev/null || true
done
printf '\nRepository list:\n'
pacman-conf --repo-list 2>/dev/null || true
printf '\nCutefish sessions:\n'
find /usr/share/wayland-sessions -maxdepth 1 -type f -iname '*cute*' -printf '%p\n' 2>/dev/null || true
printf '\nBuild manifests:\n'
find "$CUTEFISH_SRC_DIR/build" -name install_manifest.txt -print 2>/dev/null | sort || true
printf '\nLogs: %s\nBackups: %s\n' "$LOG_DIR" "$PROJECT_ROOT/backups"
printf '\n[OK] Report complete.\n'
