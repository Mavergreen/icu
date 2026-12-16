#!/bin/sh
# platform: host-agnostic
set -eu
unset CDPATH MAKEFLAGS MFLAGS MAKEOVERRIDES
cd "$(dirname "$0")/.."
MAVERICKS_ROOT="$(pwd -P)"
export MAVERICKS_ROOT
fail() { echo "icu: $*" >&2; exit 1; }

marker=.icu-contributor
for d in obj out; do
  if [ -L "$d" ] || [ -e "$d" ]; then
    [ ! -L "$d" ] && [ -d "$d" ] && [ ! -L "$d/$marker" ] &&
      [ -f "$d/$marker" ] && [ "$(cat "$d/$marker")" = "$MAVERICKS_ROOT/$d" ] ||
      fail "refusing unowned or linked $d"
  fi
done
for input in "${ICU_SRC:-}" "${CLANG22:-}" "${SDK109:-}"; do
  [ -d "$input" ] || continue
  physical="$(cd -P "$input" && pwd -P)"
  case "$physical/" in
    "$MAVERICKS_ROOT/obj/"*|"$MAVERICKS_ROOT/out/"*) fail "input inside build output: $input" ;;
  esac
done
case "$1" in
  clean) rm -rf obj out; exit ;;
  all|test) ;;
  *) fail "expected all, test or clean" ;;
esac

: "${CLANG22:?set CLANG22 to a clang22 prefix}"
: "${SDK109:?set SDK109 to MacOSX10.9.sdk}"
for path in "$MAVERICKS_ROOT" "$CLANG22" "$SDK109" "${ICU_SRC:-/}"; do
  case "$path" in
    *[!a-zA-Z0-9_./+-]*) fail "unsupported path character in $path" ;;
    /*) ;;
    *) fail "use an absolute path for $path" ;;
  esac
done
[ -x "$CLANG22/bin/clang" ] || fail "missing $CLANG22/bin/clang"
[ -f "$SDK109/usr/include/stdio.h" ] || fail "missing SDK headers in $SDK109"
ICU_CONTRIBUTOR=1
case "$(uname -s):$(uname -r)" in
  Darwin:13.*) ICU_MODE=mavericks ;;
  *) ICU_MODE=modern ;;
esac
export ICU_CONTRIBUTOR ICU_MODE CLANG22 SDK109
if [ "$1" = all ]; then
  : "${ICU_SRC:?set ICU_SRC to the unpacked icu/source directory}"
  [ -f "$ICU_SRC/runConfigureICU" ] && [ -f "$ICU_SRC/../LICENSE" ] ||
    fail "expected an ICU release source directory at $ICU_SRC"
  version="$(awk '$2 == "U_ICU_VERSION" { print $3 }' "$ICU_SRC/common/unicode/uvernum.h")"
  [ "$version" = "\"$(cat UPSTREAM_VERSION)\"" ] || fail "ICU_SRC must match UPSTREAM_VERSION"
  rm -rf obj out
  for d in obj out; do
    mkdir "$d"
    printf '%s\n' "$MAVERICKS_ROOT/$d" > "$d/$marker"
  done
  export TMPDIR="$MAVERICKS_ROOT/obj"
  sh build/stage-library.sh "$ICU_SRC" "$CLANG22"
  sh build/stage-prefix.sh "$TMPDIR/out/libicucore.dylib" "$MAVERICKS_ROOT/out"
else
  ICU_DYLIB="$MAVERICKS_ROOT/out/lib/libicucore.dylib"
  export ICU_DYLIB
  [ -f "$ICU_DYLIB" ] || fail "run make first"
  [ "$(readlink obj/clang22)" = "$CLANG22" ] || fail "CLANG22 changed; rebuild first"
  export TMPDIR="$MAVERICKS_ROOT/obj"
  for check in symbols dylib-shape no-lto smoke; do
    sh "tests/$check-test.sh"
  done
fi
