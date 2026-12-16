#!/bin/sh
# platform: host-agnostic
#   usage: build.sh DYLIB OUT     compiles icu-smoke.c with clang22 for x86_64 10.9 against DYLIB and the include/
#          beside it, linked by DYLIB's @rpath install name, into OUT, with rpaths to DYLIB's directory and the pkg's lib
#          directory (release only). Running OUT prints expected.txt.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
MAVERICKS_ROOT="$(cd "$HERE/../.." && pwd)"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
[ $# -eq 2 ] || { echo "usage: build.sh DYLIB OUT" >&2; exit 2; }
DYLIB="$1"; OUT="$2"
INC="$(dirname "$DYLIB")/include"
[ -d "$INC" ] || INC="$(dirname "$DYLIB")/../include"
[ -f "$INC/unicode/uconfig.h" ] || { echo "smoke build: no headers at $INC" >&2; exit 1; }
set --
if [ "${ICU_CONTRIBUTOR:-}" != 1 ]; then
  set -- -Wl,-rpath,/usr/local/mavergreen/icu/lib
  CLANG22="$(sh "$MAVERICKS_ROOT/build/fetch-clang22.sh")"
fi
SDK="$(icu_sdk)"
mkdir -p "$(dirname "$OUT")"
# platform: the dylib's install name is @rpath/libicucore.dylib, so dyld finds it through the program's LC_RPATH entries
LIBDIR="$(cd "$(dirname "$DYLIB")" && pwd)"
"$CLANG22/bin/clang" --no-default-config --target=x86_64-apple-macos10.9 -mmacosx-version-min=10.9 -isysroot "$SDK" \
  --ld-path="$CLANG22/bin/ld64.lld" -I "$INC" -Wl,-rpath,"$LIBDIR" "$@" -o "$OUT" "$HERE/icu-smoke.c" "$DYLIB" -framework CoreFoundation
