#!/usr/bin/env bash
# Re-point the runner at glibc and keep the loader honest. Idempotent.
#
# This is the part that has to run after every upstream update: the updater
# drops a fresh glibc binary in place of the patched one, which on Android
# fails with a bare "not executable" or a loader error. The launcher calls
# this automatically when it notices the binary changed.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

QUIET=0
[ "${1:-}" = "--quiet" ] && QUIET=1
step() { [ "$QUIET" -eq 1 ] || say "    $*"; }

require_termux

[ -f "$FREEBUFF_BIN" ] || die "runner binary not found at $FREEBUFF_BIN
    Run freebuff once (npm shim) so it downloads, then retry:
      node $PREFIX/lib/node_modules/freebuff/index.js --version"

loader=$(glibc_loader)
[ -n "$loader" ] || die "unsupported architecture: $(uname -m)"
command -v patchelf >/dev/null 2>&1 || die "patchelf is missing; run: pkg install patchelf"

# ---- 1. convert glibc *.so linker scripts into symlinks ----------------
# Termux's glibc package ships libc.so as an ASCII ld script. The runner
# dlopen()s "libc.so" and gets "invalid ELF header". Symlinking to the real
# versioned object fixes it.
fixed=0
for so in "$PREFIX"/glibc/lib/*.so; do
  [ -f "$so" ] || continue
  # Skip real ELF files: magic \x7fELF.
  [ "$(head -c 4 "$so" | od -An -tx1 | tr -d ' \n')" = "7f454c46" ] && continue
  target=$(grep -oE 'lib[^ ()]*\.so\.[0-9]+(\.[0-9]+)*' "$so" 2>/dev/null | head -1 || true)
  [ -n "$target" ] || continue
  [ -e "$PREFIX/glibc/lib/$target" ] || continue
  rm -f "$so"
  ln -s "$target" "$so"
  fixed=$((fixed + 1))
done
step "glibc linker scripts converted: $fixed"

# ---- 2. point the runner's interpreter at the glibc loader -------------
current=$(patchelf --print-interpreter "$FREEBUFF_BIN" 2>/dev/null || true)
if [ "$current" = "$loader" ]; then
  step "interpreter already set"
else
  chmod u+w "$FREEBUFF_BIN"
  patchelf --set-interpreter "$loader" "$FREEBUFF_BIN"
  step "interpreter -> $loader"
fi

# ---- 3. fetch glibc libs for the runner where patchelf can add them ----
# Only when the runner is missing a direct dependency; harmless otherwise.
if command -v patchelf >/dev/null 2>&1; then
  for lib in libc.so.6 libm.so.6 libpthread.so.0 libdl.so.2; do
    [ -e "$PREFIX/glibc/lib/$lib" ] || warn "glibc lib missing: $lib (try: apt install --reinstall glibc)"
  done
fi

# ---- 4. stamp so the launcher knows this binary is patched -------------
sig=$(binary_signature || true)
mkdir -p "$(dirname "$POCKETBUFF_STAMP")"
[ -n "$sig" ] && printf '%s\n' "$sig" > "$POCKETBUFF_STAMP"

[ "$QUIET" -eq 1 ] || ok "runner patched for Android"
log_line "repair: symlinks=$fixed sig=${sig:-unknown}"
