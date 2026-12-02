# shellcheck shell=bash
# Shared paths, logging and probes for every Pocketbuff script.
# Source this; do not execute it.

POCKETBUFF_HOME="${POCKETBUFF_HOME:-$HOME/.local/share/pocketbuff}"
POCKETBUFF_STATE="${POCKETBUFF_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/pocketbuff}"
POCKETBUFF_LOG="$POCKETBUFF_STATE/install.log"

# Where the upstream CLI keeps its runtime binary. Verified against
# freebuff >= 0.4; see docs/troubleshooting.md if upstream moves it.
FREEBUFF_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/manicode"
FREEBUFF_BIN="${FREEBUFF_BIN:-$FREEBUFF_CONFIG_DIR/freebuff}"
# shellcheck disable=SC2034  # consumed by the scripts that source this file
POCKETBUFF_STAMP="$FREEBUFF_CONFIG_DIR/.pocketbuff-stamp"

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"

if [ -t 1 ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_RED=$'\033[31m'; C_GREEN=$'\033[32m'
else
  C_RESET=''; C_BOLD=''; C_RED=''; C_GREEN=''
fi

say()   { printf '%s\n' "$*"; }
info()  { printf '%s==>%s %s\n' "$C_BOLD" "$C_RESET" "$*"; }
ok()    { printf '%s ok %s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '%s !! %s %s\n' "$C_BOLD" "$C_RESET" "$*" >&2; }
fail()  { printf '%s xx %s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { fail "$*"; exit 1; }

log_line() {
  mkdir -p "$POCKETBUFF_STATE"
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$POCKETBUFF_LOG"
}

on_termux() {
  [ -n "${TERMUX_VERSION:-}" ] && return 0
  case "$PREFIX" in
    */com.termux/files/usr) return 0 ;;
  esac
  return 1
}

# Print the glibc dynamic loader for this device, or nothing if unsupported.
glibc_loader() {
  local arch loader=''
  arch=$(uname -m 2>/dev/null || echo unknown)
  case "$arch" in
    aarch64|arm64) loader="$PREFIX/glibc/lib/ld-linux-aarch64.so.1" ;;
    armv7l|armv8l|arm) loader="$PREFIX/glibc/lib/ld-linux-armhf.so.3" ;;
    x86_64|amd64) loader="$PREFIX/glibc/lib/ld-linux-x86-64.so.2" ;;
  esac
  [ -n "$loader" ] && printf '%s\n' "$loader"
}

# Newest mtime+size signature of the runtime binary, used to detect that
# upstream replaced it during an update.
binary_signature() {
  [ -f "$FREEBUFF_BIN" ] || return 1
  stat -c '%s:%Y' "$FREEBUFF_BIN" 2>/dev/null || stat -f '%z:%m' "$FREEBUFF_BIN" 2>/dev/null
}

# Termux's coreutils does not always ship `install -D`; do it by hand.
install_file() { # install_file <src> <dest> [mode]
  local src=$1 dest=$2 mode=${3:-755}
  mkdir -p "$(dirname "$dest")"
  cp -f "$src" "$dest"
  chmod "$mode" "$dest"
}

confirm() {
  [ "${POCKETBUFF_YES:-0}" = "1" ] && return 0
  [ -t 0 ] || return 0
  printf '%s [y/N] ' "$1"
  local reply
  read -r reply
  case "$reply" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

require_termux() {
  on_termux || die "this command only works inside Termux on Android (see docs/install.md)"
}
