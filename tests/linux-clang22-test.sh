#!/bin/sh
# platform: host-agnostic
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
t="$(mktemp -d "${TMPDIR:-/tmp}/linux-host.XXXXXX")"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/repo" "$t/sy" "$t/cl/bin" "$t/cl/lib"
cp -R "$ROOT/build" "$ROOT/components" "$t/repo/"; cp "$ROOT/UPSTREAM_VERSION" "$t/repo/"
for b in clang clang++ ld64.lld llvm-lipo llvm-ar llvm-ranlib llvm-otool llvm-nm llvm-strings; do
  printf '#!/bin/sh\nexit 0\n' > "$t/cl/bin/$b"; chmod +x "$t/cl/bin/$b"
done
: > "$t/cl/lib/libc++.a"; : > "$t/cl/lib/librecaulk.a"
printf '#!/bin/sh\nprintf "%%s\\n" "$1" > "$CALLS"; printf "%%s\\n" "$PREFIX"\n' > "$t/sy/fetch_clang22.sh"
export CALLS="$t/calls" PREFIX="$t/cl" SHIPYARD_SCRIPTS="$t/sy"
[ "$(sh "$t/repo/build/fetch-clang22.sh")" = "$t/cl" ] || fail "fetch-clang22.sh must print the prefix shipyard's fetch_clang22.sh gives"
[ "$(cd "$(cat "$CALLS")" && pwd -P)" = "$(cd "$t/repo/components/clang22" && pwd -P)" ] || fail "fetch-clang22.sh must hand shipyard the components/clang22 pin (calls: $(cat "$CALLS"))"
rm "$t/cl/lib/librecaulk.a"
if sh "$t/repo/build/fetch-clang22.sh" >/dev/null 2>&1; then fail "a prefix lacking lib/librecaulk.a must be refused"; fi
echo 'PASS: fetch-clang22.sh takes shipyard'"'"'s clang22 prefix and refuses one missing a tool or library'
