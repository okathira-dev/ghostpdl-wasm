#!/usr/bin/env bash
set -euo pipefail

DIST_DIR="${DIST_DIR:-$(dirname "${BASH_SOURCE[0]}")/dist}"
INPUT_WASM="${1:-$DIST_DIR/gs.wasm}"
OUTPUT_WASM="${2:-$DIST_DIR/gs.binaryen.wasm}"

# Prefer the Binaryen version paired with the active Emscripten toolchain.
if [[ -z "${WASM_OPT_BIN:-}" ]] && command -v em-config >/dev/null; then
  WASM_OPT_BIN="$(em-config BINARYEN_ROOT)/bin/wasm-opt"
fi
WASM_OPT_BIN="${WASM_OPT_BIN:-wasm-opt}"
if ! command -v "$WASM_OPT_BIN" >/dev/null; then
  echo "Activate Emscripten or set WASM_OPT_BIN to a wasm-opt executable." >&2
  exit 1
fi

read -r -a features <<< "${WASM_OPT_FEATURE_FLAGS:---detect-features --enable-bulk-memory --enable-nontrapping-float-to-int}"
read -r -a flags <<< "${WASM_OPT_FLAGS:--Os --strip-debug --strip-producers --dce --remove-unused-module-elements --vacuum --converge}"
mkdir -p "$(dirname "$OUTPUT_WASM")"
"$WASM_OPT_BIN" "${features[@]}" "${flags[@]}" "$INPUT_WASM" -o "$OUTPUT_WASM"
ls -l "$INPUT_WASM" "$OUTPUT_WASM"
