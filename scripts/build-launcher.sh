#!/usr/bin/env bash
# Compile the C launcher for Bionic and drop it in bin/.
# Static linking matters: the launcher must start before any glibc loader
# rewriting exists, so it cannot depend on glibc at all.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

SRC="$SCRIPT_DIR/wrapper.c"
OUT="$POCKETBUFF_HOME/bin/freebuff-launcher"

command -v cc >/dev/null 2>&1 || die "no C compiler; run: pkg install gcc"

mkdir -p "$(dirname "$OUT")"
if ! cc -O2 -Wall -Wextra -static -o "$OUT" "$SRC" 2>"$SCRIPT_DIR/.build.log"; then
  # Static linking is unavailable on some builds; dynamic is a fine fallback
  # because we are not yet under glibc's loader.
  if ! cc -O2 -Wall -Wextra -o "$OUT" "$SRC" 2>"$SCRIPT_DIR/.build.log"; then
    cat "$SCRIPT_DIR/.build.log" >&2
    rm -f "$SCRIPT_DIR/.build.log"
    die "launcher build failed (see the compiler output above)"
  fi
fi
rm -f "$SCRIPT_DIR/.build.log"
chmod 755 "$OUT"
ok "launcher built: $OUT"
