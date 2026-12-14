#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_cmd curl
need_cmd minisign
need_cmd tar
need_cmd pkg-config
section "BUILD SIGNED libghostty-vt 1.0.1 FOR CUTEFISH TERMINAL"
need_workspace
if pkg-config --exists cutefish-ghostty-vt && [[ "$(pkg-config --modversion cutefish-ghostty-vt)" == "1.0.1" ]]; then
    log "cutefish-ghostty-vt 1.0.1 already installed; skipping."
    exit 0
fi

WORK="$CUTEFISH_SRC_DIR/ghostty-vt"
mkdir -p "$WORK"
cd "$WORK"
ZIG="zig-$(uname -m)-linux-0.17.1"
ZIG_ARCHIVE="$ZIG.tar.xz"
ZIG_URL="https://ziglang.org/download/0.17.1/$ZIG_ARCHIVE"
for file in "$ZIG_ARCHIVE" "$ZIG_ARCHIVE.minisig"; do
    [[ -s "$file" ]] || curl -fL --retry 3 --retry-delay 2 -o "$file" "${ZIG_URL%$ZIG_ARCHIVE}$file"
done
minisign -Vm "$ZIG_ARCHIVE" -P 'RWSGOq2NVecA2UPNdBUZykf1CCb147pkmdtYxgb3Ti+JO/wCYvhbAb/U'
[[ -x "$WORK/$ZIG/zig" ]] || tar -xJf "$ZIG_ARCHIVE"

BASE='https://release.files.ghostty.org/libghostty-vt/1.0.1'
ARCHIVES=(libghostty-vt-1.0.1.tar.gz libghostty-vt-1.0.1-deps.tar.gz)
for file in "${ARCHIVES[@]}"; do
    [[ -s "$file" ]] || curl -fL --retry 3 --retry-delay 2 -o "$file" "$BASE/$file"
    [[ -s "$file.minisig" ]] || curl -fL --retry 3 --retry-delay 2 -o "$file.minisig" "$BASE/$file.minisig"
    minisign -Vm "$file" -P 'RWQlAjJC23149WL2sEpT/l0QKy7hMIFhYdQOFy0Z7z7PbneUgvlsnYcV'
    [[ -d "${file%.tar.gz}" ]] || tar -xzf "$file"
done

cd "$WORK/libghostty-vt-1.0.1"
DESTDIR="$WORK/stage" "$WORK/$ZIG/zig" build \
    --prefix /usr \
    --prefix-lib-dir lib/cutefish-ghostty-vt \
    --prefix-include-dir include/cutefish-ghostty-vt \
    --system "$WORK/libghostty-vt-1.0.1-deps" \
    -Doptimize=ReleaseFast

STAGED="$WORK/stage/usr"
[[ -s "$STAGED/lib/cutefish-ghostty-vt/libghostty-vt.a" ]] || die "Staged libghostty-vt.a is missing."
[[ -d "$STAGED/include/cutefish-ghostty-vt" ]] || die "Staged headers are missing."
sudo install -Dm644 -t /usr/lib/cutefish-ghostty-vt "$STAGED/lib/cutefish-ghostty-vt/libghostty-vt.a"
sudo install -d /usr/include
sudo cp -a "$STAGED/include/cutefish-ghostty-vt" /usr/include/
sudo install -d /usr/share/pkgconfig
sudo tee /usr/share/pkgconfig/cutefish-ghostty-vt.pc >/dev/null <<'PC'
libdir=/usr/lib/cutefish-ghostty-vt
includedir=/usr/include/cutefish-ghostty-vt

Name: cutefish-ghostty-vt
Description: libghostty-vt, static, for building Cutefish
Version: 1.0.1
Cflags: -I${includedir} -DGHOSTTY_STATIC
Libs: -L${libdir} -lghostty-vt -lm
PC
pkg-config --modversion cutefish-ghostty-vt | grep -Fx 1.0.1
printf '\n[OK] Signed libghostty-vt 1.0.1 built and installed.\n'
