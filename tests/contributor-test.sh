#!/bin/sh
# platform: host-agnostic
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/helpers/assert.sh"
T="$(mktemp -d /tmp/icu-contributor.XXXXXX)"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/repo/build" "$T/inputs/source/common/unicode" "$T/inputs/bin" "$T/inputs/usr/include"
cp "$HERE/../Makefile" "$HERE/../UPSTREAM_VERSION" "$HERE/../README.md" "$T/repo"
cp "$HERE/../build/contributor.sh" "$HERE/../build/stage-prefix.sh" "$T/repo/build"
cd "$T/repo"
export ICU_SRC="$T/inputs/source" SDK109="$T/inputs" CLANG22="$T/inputs"
touch "$ICU_SRC/runConfigureICU" "$T/inputs/LICENSE" "$SDK109/usr/include/stdio.h" "$CLANG22/bin/clang"
chmod +x "$CLANG22/bin/clang"
printf '#define U_ICU_VERSION "%s"\n' "$(cat UPSTREAM_VERSION)" > "$ICU_SRC/common/unicode/uvernum.h"
cat > build/stage-library.sh <<'SH'
set -eu
[ "$1" = "$ICU_SRC" ] && [ "$2" = "$CLANG22" ] || exit 1
mkdir -p obj/out/include/unicode
touch obj/compiled obj/out/libicucore.dylib obj/out/include/unicode/uconfig.h obj/out/LICENSE
SH
make clean
a_fails "an explicit source is required" make ICU_SRC=
a_fails "an explicit toolchain is required" make CLANG22=
a_fails "an explicit SDK is required" make SDK109=
echo invalid > UPSTREAM_VERSION
a_fails "wrong ICU version rejected" make
a_no_file "preflight failure leaves no build tree" obj
cp "$HERE/../UPSTREAM_VERSION" .
make
a_file_exists "make stages the library" out/lib/libicucore.dylib
a_file_exists "make builds in obj" obj/compiled
ln -s "$(pwd)/out/include" "$T/nested"
a_fails "clean protects inputs inside output" make clean ICU_SRC="$T/nested"
a_file_exists "preserves overlapping input" out/include/unicode/uconfig.h
mv out saved
mkdir out
touch out/keep
a_fails "make refuses unowned output" make
a_fails "clean refuses unowned output" make clean
a_file_exists "checks both before deleting either" obj/compiled
a_file_exists "preserves unowned files" out/keep
ln -s ../saved/.icu-contributor out/.icu-contributor
a_fails "a symlink to a valid marker confers no ownership" make clean
mv out unowned
ln -s saved out
a_fails "make refuses linked output" make
a_fails "clean refuses linked output" make clean
a_file_exists "linked files untouched" saved/lib/libicucore.dylib
unlink out
mv saved out
mv obj saved
ln -s missing obj
a_fails "make refuses dangling link" make
a_fails "clean refuses dangling link" make clean
unlink obj
mv saved obj
ln -s "$T/inputs" obj/inputs
make clean
a_no_file "removes obj" obj
a_no_file "removes out" out
a_file_exists "preserves nested symlink targets" "$T/inputs/LICENSE"
make clean
a_done
