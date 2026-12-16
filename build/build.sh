#!/bin/sh
# platform: host-agnostic
set -eu
unset ICU_CONTRIBUTOR
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"

ROOT="$(icu_build_root)"
SRC="$(sh "$MAVERICKS_ROOT/build/fetch-icu.sh")"
CLANG22="$(sh "$MAVERICKS_ROOT/build/fetch-clang22.sh")"
sh "$MAVERICKS_ROOT/build/stage-library.sh" "$SRC" "$CLANG22" >&2
OUT="$ROOT/out/libicucore.dylib"

MAVERICKS_DEVIATIONS_ROOT="$MAVERICKS_ROOT" \
OTOOL="$CLANG22/bin/llvm-otool" NM="$CLANG22/bin/llvm-nm" \
LIPO="$CLANG22/bin/llvm-lipo" STRINGS="$CLANG22/bin/llvm-strings" \
  sh "$SHIPYARD/assert_binary_compatible.sh" "$OUT" >&2
sh "$MAVERICKS_ROOT/build/check-symbols.sh" "$CLANG22/bin/llvm-nm" "$OUT" "$MAVERICKS_ROOT/symbols.txt" >&2
printf '%s\n' "$OUT"
