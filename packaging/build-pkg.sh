#!/bin/sh
# platform: host-agnostic -- shipyard's stage_pkg_from_archive.sh, stage_product.sh, build_component_pkg.sh and set_install_floor.sh run on any host
#   usage: build-pkg.sh UPDATER-APP DYLIB VERSION OUT-DIR STANDALONE-ARCHIVE
#          The pkg is derived from the standalone archive build-standalone.sh made for VERSION:
#          shipyard's stage_pkg_from_archive.sh checks it and stages its tree (the dylib, the
#          include/unicode directory, ICU's LICENSE and the README) under /usr/local/mavergreen/icu.
#          With the manifest and the updater it is wrapped in a 10.9.5-floored product archive,
#          OUT-DIR/icu-VERSION.pkg, whose path it prints.
#          OUT-DIR/build-info-release.txt records the build tools that build-tools.txt beside the dylib
#          and beside the updater name.
set -eu
U="usage: build-pkg.sh UPDATER-APP DYLIB VERSION OUT-DIR STANDALONE-ARCHIVE"
[ $# -eq 5 ] || { echo "$U" >&2; exit 2; }
APP=$1
DYLIB=$2
V=$3
OUTDIR=$4
SA=$5
REPO=$(cd "$(dirname "$0")/.." && pwd)
MAVERICKS_ROOT=$REPO; export MAVERICKS_ROOT
. "$REPO/build/lib.sh"
[ -f "$DYLIB" ] || { echo "build-pkg: no $DYLIB" >&2; exit 1; }
[ -d "$APP" ] || { echo "build-pkg: $APP does not exist -- no updater app to package; run build/build-updater.sh" >&2; exit 1; }
[ -x "$APP/Contents/MacOS/icu-updater" ] || { echo "build-pkg: $APP has no executable Contents/MacOS/icu-updater -- not a built updater" >&2; exit 1; }
[ "${SA##*/}" = "icu-$V-macos-x86_64.tar.gz" ] || { echo "build-pkg: $SA is not icu-$V-macos-x86_64.tar.gz" >&2; exit 1; }
[ -f "$SA" ] || { echo "build-pkg: no standalone archive at $SA" >&2; exit 1; }
for f in "$(dirname "$DYLIB")/build-tools.txt" "$(dirname "$APP")/build-tools.txt"; do
  [ -s "$f" ] || { echo "build-pkg: no $f -- the build tools that built what ships must be recorded" >&2; exit 1; }
done
rm -f "$OUTDIR"/icu-*.pkg
# platform: without it, cp on a Mac carries AppleDouble ._ files and extended attributes into the payload
COPYFILE_DISABLE=1; export COPYFILE_DISABLE
work=$(mktemp -d "${TMPDIR:-/tmp}/icu-pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
ROOT=$work/root
mkdir -p "$ROOT"
sh "$SHIPYARD/stage_pkg_from_archive.sh" --repo "$REPO" "$SA" "$REPO/packaging/icu.standalone-bundled" "$ROOT" >&2
find "$ROOT" -name '._*' -delete
sh "$SHIPYARD/stage_product.sh" --stage "$ROOT" --product icu --name "ICU for Mavericks" --version "$V" \
  --scripts-out "$work/scripts" --updater-app "$APP" >&2
sh "$SHIPYARD/build_component_pkg.sh" --root "$ROOT" --identifier dev.mavergreen.icu \
  --version "$V" --install-location / --scripts "$work/scripts" --out "$work/icu-component.pkg" >&2
mkdir -p "$OUTDIR"
OUT=$OUTDIR/icu-$V.pkg
sh "$SHIPYARD/set_install_floor.sh" --identifier dev.mavergreen.icu --title "ICU for Mavericks" \
  --component "$work/icu-component.pkg" --out "$OUT" --require-scripts --host-arch x86_64 >&2
set -- variant=release arch=x86_64 prefix=/usr/local/mavergreen/icu pkg="icu-$V.pkg" identifier=dev.mavergreen.icu \
  icu="$(upstream_version)" clang22="$(tr -d ' \t\n' < "$REPO/components/clang22/version")"
for f in "$(dirname "$DYLIB")/build-tools.txt" "$(dirname "$APP")/build-tools.txt"; do
  while IFS= read -r l; do set -- "$@" "$l"; done < "$f"
done
rm -f "$OUTDIR"/build-info-*.txt
sh "$SHIPYARD/build-info.sh" "$OUTDIR/build-info-release.txt" "$@"
echo "$OUT"
