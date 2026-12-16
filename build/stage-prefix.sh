#!/bin/sh
# platform: host-agnostic
set -eu
REPO="$(cd "$(dirname "$0")/.." && pwd)"
DYLIB="${1:?}" T="${2:?}"
HEADERS_SRC="$(dirname "$DYLIB")/include/unicode"
LICENSE_SRC="$(dirname "$DYLIB")/LICENSE"
export COPYFILE_DISABLE=1
install -d "$T/lib" "$T/include/unicode" "$T/share/doc/icu"
cp -p "$DYLIB" "$T/lib/libicucore.dylib"
cp -p "$HEADERS_SRC"/*.h "$T/include/unicode/"
cp "$LICENSE_SRC" "$T/share/doc/icu/LICENSE"
cp "$REPO/README.md" "$T/share/doc/icu/"
