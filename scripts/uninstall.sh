#!/usr/bin/env bash
# Remove Pocketbuff and the patched freebuff package. Leaves your projects,
# your Freebuff config and your login alone.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

require_termux

say "This will remove:"
say "  $PREFIX/bin/freebuff        (launcher)"
say "  $PREFIX/bin/pocketbuff      (this tool)"
say "  $FREEBUFF_BIN               (runner binary)"
say "  the freebuff npm package"
say ""
say "Kept: your projects, ~/.config/manicode settings, your account."
say ""
confirm "Continue?" || die "cancelled"

if [ -e "$PREFIX/bin/.freebuff-npm-shim" ]; then
  mv -f "$PREFIX/bin/.freebuff-npm-shim" "$PREFIX/bin/freebuff"
fi
rm -f "$PREFIX/bin/pocketbuff"
rm -f "$FREEBUFF_BIN" "$POCKETBUFF_STAMP"
npm uninstall -g freebuff >/dev/null 2>&1 || true

say ""
ok "removed"
say "To delete the Pocketbuff files as well: rm -rf $POCKETBUFF_HOME"
say "If you installed it as a Termux package, use: pkg uninstall pocketbuff"
