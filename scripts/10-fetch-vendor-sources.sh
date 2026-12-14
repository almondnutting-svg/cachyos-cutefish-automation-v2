#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "$0")" && pwd -P)/../lib/common.sh"
init_log

need_workspace
section "FETCH UPSTREAM-PINNED SKIA / PDFIUM"
[[ -x "$CUTEFISH_SRC_DIR/cutefish-toolkit/scripts/fetch-skia.sh" ]] || [[ -f "$CUTEFISH_SRC_DIR/cutefish-toolkit/scripts/fetch-skia.sh" ]] \
    || die "Skia fetch script is missing."
[[ -f "$CUTEFISH_SRC_DIR/cutefish-framework/scripts/fetch-pdfium.sh" ]] || die "PDFium fetch script is missing."

cd "$CUTEFISH_SRC_DIR"
bash ./cutefish-toolkit/scripts/fetch-skia.sh
bash ./cutefish-framework/scripts/fetch-pdfium.sh
printf '\n[OK] Skia and PDFium source fetch completed.\n'
