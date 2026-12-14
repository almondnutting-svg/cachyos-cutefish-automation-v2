#!/usr/bin/env bash
set -Eeuo pipefail

LIB_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$LIB_DIR/.." && pwd -P)"
CONFIG_FILE="$PROJECT_ROOT/config/build.conf"

# shellcheck source=/dev/null
[[ -f "$CONFIG_FILE" ]] && source "$CONFIG_FILE"

log()  { printf '[INFO] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

: "${CUTEFISH_SRC_DIR:=$HOME/cutefish}"
: "${BUILD_TESTING:=ON}"
: "${BUILD_COMPUTER_USE:=1}"
: "${BUILD_CUTEFISH_DM:=1}"
: "${BUILD_ALL_APPS:=1}"
: "${ENABLE_MULTILIB:=1}"
: "${ENABLE_CHAOTIC_AUR:=1}"
: "${RATE_CHAOTIC_MIRRORS:=1}"
: "${DISPLAY_MANAGER:=sddm}"

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "Required command is missing: $1"
}

NPROC_JOBS="$(nproc)"
: "${BUILD_JOBS:=$NPROC_JOBS}"
[[ "$BUILD_JOBS" =~ ^[1-9][0-9]*$ ]] || die "BUILD_JOBS must be a positive integer."
if (( BUILD_JOBS > NPROC_JOBS )); then
    warn "BUILD_JOBS=$BUILD_JOBS exceeds nproc=$NPROC_JOBS; capping parallelism to nproc."
    BUILD_JOBS="$NPROC_JOBS"
fi

LOG_DIR="$PROJECT_ROOT/logs"
mkdir -p "$LOG_DIR"

init_log() {
    local script_name stamp
    script_name="$(basename -- "${BASH_SOURCE[1]:-$0}" .sh)"
    stamp="$(date +%Y%m%d-%H%M%S)"
    LOG_FILE="$LOG_DIR/${stamp}-${script_name}.log"
    exec > >(tee -a "$LOG_FILE") 2>&1
    printf '\n[%s] START %s\n' "$(date --iso-8601=seconds)" "$script_name"
    printf '[INFO] Log: %s\n' "$LOG_FILE"
    printf '[INFO] Build parallelism: %s (nproc=%s)\n' "$BUILD_JOBS" "$NPROC_JOBS"
}

on_error() {
    local status=$?
    printf '\n[ERROR] Exit status %s near line %s.\n' "$status" "${BASH_LINENO[0]:-unknown}" >&2
    printf '[ERROR] Log: %s\n' "${LOG_FILE:-not initialized}" >&2
    exit "$status"
}
trap on_error ERR

confirm() {
    local prompt="${1:-Continue?}" answer
    read -r -p "$prompt [y/N] " answer
    [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

require_pacman() {
    need_cmd pacman
    need_cmd sudo
    [[ -r /etc/os-release ]] || die "/etc/os-release is not readable."
    # shellcheck source=/dev/null
    source /etc/os-release
    [[ "${ID:-}" == "cachyos" || "${PRETTY_NAME:-}" == *CachyOS* || "${NAME:-}" == *CachyOS* ]] \
        || die "This script targets CachyOS. Detected: ${PRETTY_NAME:-${NAME:-unknown}}"
}

section() {
    printf '\n============================================================\n%s\n============================================================\n' "$1"
}

need_workspace() {
    [[ -d "$CUTEFISH_SRC_DIR/.git" ]] || die "Cutefish workspace not found: $CUTEFISH_SRC_DIR (run 09-clone-upstream.sh first)."
}
