#!/bin/sh
# platform: host-agnostic -- shipyard's stage_standalone.sh and check-standalone-archive.sh run on any host
#   usage: build-standalone.sh UPDATER-APP DYLIB VERSION OUT-DIR
#          The standalone archive, the release's primary form: OUT-DIR/icu-VERSION-macos-x86_64.tar.gz,
#          whose path it prints. It holds libicucore.dylib (byte for byte as built and tested) under lib,
#          the include/unicode directory beside the dylib, and ICU's LICENSE and the README under
#          share/doc/icu. Unpacked anywhere, the dylib loads from there by its @rpath install name.
#          build-pkg.sh derives the pkg from it. UPDATER-APP is checked, not archived: only the pkg
#          carries the updater.
set -eu
U="usage: build-standalone.sh UPDATER-APP DYLIB VERSION OUT-DIR"
[ $# -eq 4 ] || { echo "$U" >&2; exit 2; }
APP=$1
DYLIB=$2
V=$3
OUTDIR=$4
REPO=$(cd "$(dirname "$0")/.." && pwd)
# spec: shipyard scripts/source-date-epoch.sh -- the archive's mtime is this repo's commit time
export MAVERICKS_ROOT="${MAVERICKS_ROOT:-$REPO}"
die() { echo "build-standalone: $*" >&2; exit 1; }
. "$REPO/build/msc.sh"
[ -f "$DYLIB" ] || die "no $DYLIB"
[ -d "$APP" ] || die "$APP does not exist -- no updater app to package; run build/build-updater.sh"
[ -x "$APP/Contents/MacOS/icu-updater" ] || die "$APP has no executable Contents/MacOS/icu-updater -- not a built updater"
HEADERS_SRC="$(dirname "$DYLIB")/include/unicode"
[ -f "$HEADERS_SRC/uconfig.h" ] || die "no $HEADERS_SRC; run build/build.sh"
LICENSE_SRC="$(dirname "$DYLIB")/LICENSE"
[ -f "$LICENSE_SRC" ] || die "no $LICENSE_SRC; run build/build.sh"
for f in "$(dirname "$DYLIB")/build-tools.txt" "$(dirname "$APP")/build-tools.txt"; do
  [ -s "$f" ] || die "no $f -- the build tools that built what ships must be recorded"
done
# platform: without it, cp on a Mac carries AppleDouble ._ files and extended attributes into the payload
COPYFILE_DISABLE=1; export COPYFILE_DISABLE
work=$(mktemp -d "${TMPDIR:-/tmp}/icu-standalone.XXXXXX")
trap 'rm -rf "$work"' EXIT
ROOT=$work/root
T=$ROOT/usr/local/mavergreen/icu
install -d "$T/lib" "$T/include/unicode" "$T/share/doc/icu"
cp -p "$DYLIB" "$T/lib/libicucore.dylib"
cp -p "$HEADERS_SRC"/*.h "$T/include/unicode/"
cp "$LICENSE_SRC" "$T/share/doc/icu/LICENSE"
cp "$REPO/README.md" "$T/share/doc/icu/"
find "$ROOT" -name '._*' -delete
mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/icu-*-macos-*.tar.gz
OUT=$OUTDIR/icu-$V-macos-x86_64.tar.gz
sh "$SHIPYARD_SCRIPTS/stage_standalone.sh" "$ROOT" icu "$V" x86_64 "$OUT" >&2
sh "$SHIPYARD_SCRIPTS/check-standalone-archive.sh" --repo "$REPO" "$OUT" >&2 || { rm -f "$OUT"; die "check-standalone-archive.sh refused $OUT"; }
echo "$OUT"
