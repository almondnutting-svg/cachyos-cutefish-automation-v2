#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

section "CACHYOS HOST / HARDWARE AUDIT"
require_pacman
need_cmd lscpu

source /etc/os-release
printf 'OS              : %s\n' "${PRETTY_NAME:-unknown}"
printf 'Kernel          : %s\n' "$(uname -r)"
printf 'Architecture    : %s\n' "$(uname -m)"
printf 'CPU             : %s\n' "$(lscpu | awk -F: '/Model name/ {sub(/^[ \t]+/, "", $2); print $2; exit}')"
printf 'Logical CPUs    : %s\n' "$NPROC_JOBS"
printf 'RAM             : %s\n' "$(awk '/MemTotal/ {printf \"%.2f GiB\", $2/1024/1024}' /proc/meminfo)"
printf 'Free space HOME : %s\n' "$(df -h --output=avail "$HOME" | tail -n 1 | xargs)"
printf 'Source directory: %s\n' "$CUTEFISH_SRC_DIR"
printf 'Build jobs      : %s (maximum = nproc)\n' "$BUILD_JOBS"
printf 'Build tests     : %s\n' "$BUILD_TESTING"
printf 'Computer-use    : %s\n' "$BUILD_COMPUTER_USE"
printf 'Cutefish DM     : %s\n' "$BUILD_CUTEFISH_DM"
printf 'All apps        : %s\n' "$BUILD_ALL_APPS"
printf 'Display manager : %s\n' "$DISPLAY_MANAGER"

printf '\nCPU ABI support:\n'
if [[ -x /lib/ld-linux-x86-64.so.2 ]]; then
    /lib/ld-linux-x86-64.so.2 --help | grep -E 'x86-64-v[234].*(supported|searched)' || true
else
    warn "Could not inspect x86-64 ABI levels via glibc loader."
fi

printf '\nGPU / DRM devices:\n'
ls -l /dev/dri 2>/dev/null || warn "No /dev/dri device currently visible. Check GPU driver/KMS after reboot."
printf '\nPacman repositories:\n'
pacman-conf --repo-list || true
printf '\nCurrent display manager:\n'
systemctl status display-manager.service --no-pager 2>/dev/null | head -n 12 || true

RAM_MIB="$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)"
FREE_GIB="$(df -BG --output=avail "$HOME" | tail -n 1 | tr -dc '0-9')"
(( RAM_MIB >= 8192 )) || warn "RAM is below 8 GiB. You asked for nproc parallelism; full Skia/PDFium build may be killed by OOM."
(( FREE_GIB >= 50 )) || warn "Less than 50 GiB free under HOME. Full source + vendor trees + build outputs can consume substantial disk space."

printf '\n[OK] Audit complete. No system changes were made.\n'
