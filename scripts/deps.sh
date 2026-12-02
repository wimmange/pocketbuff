#!/usr/bin/env bash
# Install the Termux packages Pocketbuff needs. Idempotent.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

require_termux

# Termux ships two repos: its own (pkg) and the glibc one (apt). The freebuff
# runner is a glibc binary, so we need both.
have_pkg() { command -v "$1" >/dev/null 2>&1; }

install_termux() {
  local missing=()
  local p
  for p in "$@"; do
    have_pkg "$p" || missing+=("$p")
  done
  [ "${#missing[@]}" -eq 0 ] && return 0
  say "    pkg install ${missing[*]}"
  pkg install -y "${missing[@]}"
}

if ! grep -qs 'glibc' "$PREFIX/etc/apt/sources.list" 2>/dev/null; then
  say "    adding the glibc package repo (provides the loader the runner needs)"
  pkg install -y glibc-repo
  pkg update -y >/dev/null 2>&1 || apt update -y >/dev/null 2>&1 || true
fi

# glibc, openssl-glibc and patchelf come from apt (glibc repo);
# nodejs, proot, gcc and binutils from pkg (Termux repo).
install_termux nodejs proot gcc

missing_apt=()
command -v patchelf   >/dev/null 2>&1 || missing_apt+=(patchelf)
command -v ldconfig   >/dev/null 2>&1 || true
[ -e "$PREFIX/glibc/lib/libc.so.6" ] || missing_apt+=(glibc)
[ -e "$PREFIX/glibc/lib/libssl.so.3" ] || missing_apt+=(openssl-glibc)
if [ "${#missing_apt[@]}" -gt 0 ]; then
  say "    apt install ${missing_apt[*]}"
  apt install -y "${missing_apt[@]}"
fi

[ -e "$(glibc_loader)" ] || die "glibc loader still missing at $(glibc_loader)
    Try: apt update && apt install -y glibc openssl-glibc
    If apt cannot find glibc, run: pkg install glibc-repo"

command -v proot >/dev/null 2>&1 || warn "proot is missing; the CLI will start but may crash when it queries CPU info"
ok "dependencies ready"
