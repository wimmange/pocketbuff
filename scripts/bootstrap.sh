#!/usr/bin/env bash
# Full setup: dependencies -> patched npm package -> runner binary -> launcher.
# Idempotent: safe to re-run, which is exactly what `pocketbuff upgrade` does.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

SKIP_DOCTOR=0
FORCE=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-doctor) SKIP_DOCTOR=1 ;;
    --force)     FORCE=1 ;;
    --help|-h)   say "usage: bootstrap.sh [--no-doctor] [--force]"; exit 0 ;;
    *)           die "unknown option: $1" ;;
  esac
  shift
done

require_termux
mkdir -p "$POCKETBUFF_STATE"
log_line "bootstrap start (force=$FORCE)"

if [ -z "$(glibc_loader)" ]; then
  die "unsupported CPU architecture: $(uname -m)
    Pocketbuff supports aarch64 and armv7 Android devices.
    Please open an issue with the output of: uname -m && getprop ro.product.model"
fi

info "1/5  dependencies"
bash "$SCRIPT_DIR/deps.sh"

info "2/5  freebuff package (patched for Android)"
if [ "$FORCE" -eq 1 ]; then
  bash "$SCRIPT_DIR/upstream-package.sh" --force
else
  bash "$SCRIPT_DIR/upstream-package.sh"
fi

info "3/5  runtime binary"
# First launch makes the JS wrapper download the ~125 MB runner, then we
# re-point its interpreter at glibc. Keep this explicit: it is the slow step.
if [ ! -f "$FREEBUFF_BIN" ]; then
  say "    downloading the runner (~125 MB, one time). This can take a while"
  say "    on mobile data — you can stop now and re-run later."
  if ! "$PREFIX/bin/node" "$PREFIX/lib/node_modules/freebuff/index.js" --version >/dev/null 2>&1; then
    warn "the runner did not download cleanly on the first try"
    say  "    retrying once with a longer timeout…"
    NODE_OPTIONS="${NODE_OPTIONS:-} --dns-result-order=ipv4first" \
      "$PREFIX/bin/node" "$PREFIX/lib/node_modules/freebuff/index.js" --version >/dev/null 2>&1 || true
  fi
fi
[ -f "$FREEBUFF_BIN" ] || die "runner binary missing at $FREEBUFF_BIN
    Run the CLI once by hand to see the error:
      node $PREFIX/lib/node_modules/freebuff/index.js --version"

info "4/5  patching runner"
bash "$SCRIPT_DIR/repair.sh"

info "5/5  launcher + command line tool"
bash "$SCRIPT_DIR/build-launcher.sh"
# Keep the npm shim so `pocketbuff uninstall` can put it back.
if [ ! -e "$PREFIX/bin/.freebuff-npm-shim" ] && [ -e "$PREFIX/bin/freebuff" ]; then
  cp -P "$PREFIX/bin/freebuff" "$PREFIX/bin/.freebuff-npm-shim" 2>/dev/null || true
fi
install_file "$POCKETBUFF_HOME/bin/freebuff-launcher" "$PREFIX/bin/freebuff"
install_file "$POCKETBUFF_HOME/bin/pocketbuff" "$PREFIX/bin/pocketbuff"

log_line "bootstrap done"
ok "installed"

if [ "$SKIP_DOCTOR" -eq 0 ]; then
  say ""
  bash "$POCKETBUFF_HOME/bin/pocketbuff" doctor || true
fi

cat <<EOF

Next:
  freebuff             start the agent in a project
  pocketbuff doctor    re-check the install at any time
  pocketbuff upgrade   update Freebuff (patches are re-applied automatically)
  pocketbuff uninstall remove everything

Docs: $POCKETBUFF_HOME/docs/install.md
EOF
