#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/ghostpdl"
if [[ ! -f autogen.sh ]]; then
  echo "Initialize GhostPDL with git submodule update --init first." >&2
  exit 1
fi
emcc --version

if [[ -f Makefile ]]; then
  make distclean
fi

# Docker builds can generate configure before entering the SDK container.
if [[ ! -x configure || configure.ac -nt configure ]]; then
  NOCONFIGURE=1 ./autogen.sh
fi

BINARYEN_EXTRA_PASSES="${BINARYEN_EXTRA_PASSES:---strip-debug,--strip-producers,--dce,--remove-unused-module-elements,--vacuum,--converge}"
CLOSURE_MODE="${CLOSURE_MODE:-${CLOSURE_MODE_DEFAULT:-1}}"
EM_OPT_FLAGS="${EM_OPT_FLAGS:--Os -g0 -flto -ffunction-sections -fdata-sections}"
EM_LD_FLAGS="${EM_LD_FLAGS:--sFILESYSTEM=1 -sEXPORTED_RUNTIME_METHODS=FS,callMain -sMODULARIZE=1 -sEXPORT_ES6=1 -sINVOKE_RUN=0 -sALLOW_MEMORY_GROWTH=1}"
EM_LD_FLAGS+=" -sBINARYEN_EXTRA_PASSES=${BINARYEN_EXTRA_PASSES}"
if [[ "$CLOSURE_MODE" != 0 ]]; then
  EM_LD_FLAGS+=" --closure $CLOSURE_MODE"
fi

configure_flags=(
  --disable-contrib --disable-cups --disable-dbus --disable-fontconfig --disable-gtk
  --without-libpaper --without-libidn --without-pdftoraster --without-ijs --without-x
  "--with-drivers=${GS_SELECTED_DRIVERS:-BMP,JPEG,PNG,PS,TIFF}"
)
if [[ -n "${GS_CONFIGURE_FLAGS:-}" ]]; then
  read -r -a configure_flags <<< "$GS_CONFIGURE_FLAGS"
fi

emconfigure ./configure \
  --host="$(emcc -dumpmachine)" \
  --build="$(./config.guess)" \
  "${configure_flags[@]}" \
  CFLAGS="$EM_OPT_FLAGS" \
  CXXFLAGS="$EM_OPT_FLAGS" \
  LDFLAGS="$EM_OPT_FLAGS $EM_LD_FLAGS"

# The default target also links the standalone PCL, XPS, PDF and PDL executables.
emmake make -j"$(nproc)" gs

for file in bin/gs bin/gs.wasm; do
  if [[ ! -s "$file" ]]; then
    echo "Missing or empty build output: $file" >&2
    exit 1
  fi
done
mkdir -p ../dist
cp bin/gs ../dist/gs.js
cp bin/gs.wasm ../dist/gs.wasm
