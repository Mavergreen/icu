#!/bin/sh
# platform: host-agnostic -- shipyard's stage_standalone.sh, check-standalone-archive.sh and pkg scripts run on any host
#   usage: standalone-test.sh
#          build-standalone.sh makes icu-VERSION-macos-x86_64.tar.gz from a stand-in dylib, headers, LICENSE
#          and updater; it holds lib/libicucore.dylib, include/unicode/uconfig.h and share/doc/icu/LICENSE
#          and no manifest; build-pkg.sh, given that archive, installs the files it always installed.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/tests/helpers/assert.sh"
. "$ROOT/build/msc.sh"
t_tmp T
mkdir -p "$T/out/include/unicode" "$T/updater/icu-updater.app/Contents/MacOS" "$T/dist"
# platform: a stand-in, not a host Mach-O: a modern host's binaries fail the archive's 10.9 pin
printf 'not a dylib\n' > "$T/out/libicucore.dylib"; chmod 755 "$T/out/libicucore.dylib"
printf '#define U_DISABLE_RENAMING 1\n' > "$T/out/include/unicode/uconfig.h"; printf 'ICU license\n' > "$T/out/LICENSE"
printf 'build-make=GNU Make 9\n' > "$T/out/build-tools.txt"; printf 'updater-cmake=cmake version 9\n' > "$T/updater/build-tools.txt"
printf '#!/bin/sh\n' > "$T/updater/icu-updater.app/Contents/MacOS/icu-updater"; chmod +x "$T/updater/icu-updater.app/Contents/MacOS/icu-updater"
cat > "$T/updater/icu-updater.app/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$(sh "$SHIPYARD_SCRIPTS/product-name.sh" updater-bundle-id icu)</string>
<key>SUFeedURL</key><string>$(sh "$SHIPYARD_SCRIPTS/product-name.sh" feed icu)</string>
<key>CFBundleExecutable</key><string>icu-updater</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PL
V=78.3-mavericks.1
APP="$T/updater/icu-updater.app"
SA="$(sh "$ROOT/packaging/build-standalone.sh" "$APP" "$T/out/libicucore.dylib" "$V" "$T/dist")"
a_eq "$T/dist/icu-$V-macos-x86_64.tar.gz" "$SA" "build-standalone.sh prints the archive's path"
a_file_exists "the archive exists" "$SA"
tar tzf "$SA" | sed 's|/$||' | LC_ALL=C sort > "$T/members"
for m in lib/libicucore.dylib include/unicode/uconfig.h share/doc/icu/LICENSE share/doc/icu/README.md; do
  a_eq 1 "$(grep -c "^icu-$V/$m\$" "$T/members")" "the archive holds $m"
done
a_eq 0 "$(grep -c 'mavergreen\.plist' "$T/members")" "the archive has no manifest"
a_eq 0 "$(grep -c 'updater' "$T/members")" "the archive has no updater"

PKG="$(sh "$ROOT/packaging/build-pkg.sh" "$APP" "$T/out/libicucore.dylib" "$V" "$T/dist" "$SA" 2>"$T/pkg-err")" || { cat "$T/pkg-err" >&2; _a_fail "build-pkg.sh failed"; }
a_eq "$T/dist/icu-$V.pkg" "$PKG" "build-pkg.sh prints the pkg's path"
a_file_exists "build-info-release.txt is still written" "$T/dist/build-info-release.txt"
# spec: shipyard scripts/pkg_read.sh list -- MODE 100xxx is a regular file; directories and the updater (Library/...) are not in the pkg's icu tree
sh "$SHIPYARD_SCRIPTS/pkg_read.sh" list "$PKG" dev.mavergreen.icu | awk -F'\t' '$2 ~ /^100/ {print $1}' | grep '^\./usr/local/mavergreen/icu/' > "$T/list"
a_eq "./usr/local/mavergreen/icu/include/unicode/uconfig.h
./usr/local/mavergreen/icu/lib/libicucore.dylib
./usr/local/mavergreen/icu/mavergreen.plist
./usr/local/mavergreen/icu/share/doc/icu/LICENSE
./usr/local/mavergreen/icu/share/doc/icu/README.md" "$(cat "$T/list")" "the pkg installs the files it always did"
a_done
