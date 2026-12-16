#!/bin/sh
# platform: host-agnostic
set -eu
. "$MAVERICKS_ROOT/build/lib.sh"
ROOT="$(icu_build_root)"
SRC="${1:?}" CLANG22="${2:?}"
rm -rf "$ROOT/clang22"
ln -s "$CLANG22" "$ROOT/clang22"
LIBDIR="$(sh "$MAVERICKS_ROOT/build/build-icu.sh" "$SRC" "$CLANG22")"
rm -rf "$ROOT/out"
OUT="$ROOT/out/libicucore.dylib"
sh "$MAVERICKS_ROOT/build/link-libicucore.sh" "$CLANG22" "$LIBDIR" "$OUT" >&2
sh "$MAVERICKS_ROOT/build/install-headers.sh" "$(dirname "$LIBDIR")" "$ROOT/out/include" >&2
cp "$SRC/../LICENSE" "$ROOT/out/LICENSE"
cp "$ROOT/build-tools.txt" "$ROOT/out/build-tools.txt"
