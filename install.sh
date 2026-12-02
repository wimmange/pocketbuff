#!/usr/bin/env bash
# Pocketbuff bootstrap installer.
#
#   curl -fsSL https://raw.githubusercontent.com/wimmange/pocketbuff/main/install.sh | bash
#
# This file is a bootstrap only: it fetches the rest of the repo into
# ~/.local/share/pocketbuff and hands off to scripts/bootstrap.sh. That keeps
# `curl | bash` honest (nothing is sourced from a pipe) and gives `pocketbuff
# upgrade` a single code path.
#
# Environment:
#   POCKETBUFF_HOME   install root (default ~/.local/share/pocketbuff)
#   POCKETBUFF_REPO   owner/repo to fetch from (default wimmange/pocketbuff)
#   POCKETBUFF_REF    branch or tag (default main)
set -euo pipefail

REPO_SLUG="${POCKETBUFF_REPO:-wimmange/pocketbuff}"
REF="${POCKETBUFF_REF:-main}"
POCKETBUFF_HOME="${POCKETBUFF_HOME:-$HOME/.local/share/pocketbuff}"
DRY_RUN=0
PASSTHRU=()

c_reset=$'\033[0m'
c_bold=$'\033[1m'
if [ ! -t 1 ]; then
  c_reset=''; c_bold=''
fi

say()  { printf '%s\n' "$*"; }
info() { printf '%s==>%s %s\n' "$c_bold" "$c_reset" "$*"; }
warn() { printf '%s!!%s %s\n' "$c_bold" "$c_reset" "$*" >&2; }
die()  { printf '%sxx%s %s\n' "$c_bold" "$c_reset" "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Pocketbuff installer — unofficial Termux setup for the Freebuff CLI.

Usage:
  install.sh [options]

Options:
  --dry-run        Show what would happen, change nothing
  --yes            Do not prompt (same as POCKETBUFF_YES=1)
  --home DIR       Install root (default ~/.local/share/pocketbuff)
  --ref REF        Branch or tag to install (default: main)
  --no-doctor      Skip the post-install health check
  -h, --help       This text

Everything after -- is passed to scripts/bootstrap.sh.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)   DRY_RUN=1 ;;
    --yes|-y)    export POCKETBUFF_YES=1 ;;
    --home)      shift; [ "$#" -gt 0 ] || die "--home needs a directory"; POCKETBUFF_HOME="$1" ;;
    --ref)       shift; [ "$#" -gt 0 ] || die "--ref needs a branch or tag"; REF="$1" ;;
    --no-doctor) PASSTHRU+=(--no-doctor) ;;
    -h|--help)   usage; exit 0 ;;
    --)          shift; PASSTHRU+=("$@"); break ;;
    *)           die "unknown option: $1 (try --help)" ;;
  esac
  shift
done

# ---------------------------------------------------------------- environment

on_termux() {
  [ -n "${TERMUX_VERSION:-}" ] && return 0
  case "${PREFIX:-}" in
    */com.termux/files/usr) return 0 ;;
  esac
  return 1
}

if ! on_termux; then
  if [ "$DRY_RUN" -eq 1 ]; then
    warn "not running inside Termux — dry run will describe the steps only"
  else
    cat >&2 <<'EOF'
xx This installer only runs inside Termux on Android.

  Install Termux from F-Droid (the Play Store build is stale and breaks
  these packages):
      https://f-droid.org/packages/com.termux/

  Then open Termux and run this installer there. See docs/install.md.
EOF
    exit 1
  fi
fi

missing=0
for tool in curl tar; do
  command -v "$tool" >/dev/null 2>&1 || { warn "missing required tool: $tool"; missing=1; }
done
if [ "$missing" -ne 0 ] && [ "$DRY_RUN" -eq 0 ]; then
  die "run 'pkg install curl tar' first"
fi

TARBALL_URL="https://codeload.github.com/${REPO_SLUG}/tar.gz/refs/heads/${REF}"
case "$REF" in
  v*) TARBALL_URL="https://codeload.github.com/${REPO_SLUG}/tar.gz/refs/tags/${REF}" ;;
esac

info "Pocketbuff installer"
say  "    repo:    ${REPO_SLUG}@${REF}"
say  "    home:    ${POCKETBUFF_HOME}"

if [ "$DRY_RUN" -eq 1 ]; then
  cat <<EOF

Would do:
  1. download ${TARBALL_URL}
  2. extract into ${POCKETBUFF_HOME}
  3. run ${POCKETBUFF_HOME}/scripts/bootstrap.sh
     (installs glibc + nodejs + patchelf + proot + gcc, installs the freebuff
      npm package with Android patches, patches the runtime binary, compiles
      the launcher, then runs the health check)
EOF
  exit 0
fi

# ------------------------------------------------------------------- fetching

mkdir -p "$POCKETBUFF_HOME"
tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/pocketbuff.XXXXXX")
trap 'rm -rf "$tmpdir"' EXIT

info "downloading source"
if ! curl -fsSL --retry 3 --connect-timeout 20 "$TARBALL_URL" -o "$tmpdir/src.tar.gz"; then
  die "download failed: $TARBALL_URL
    Check your connection, or pin another ref with --ref."
fi

# Extract into a staging dir, then sync over the install root. This keeps
# user files (and a half-finished install) from being deleted by extraction.
mkdir -p "$tmpdir/src"
tar -xzf "$tmpdir/src.tar.gz" -C "$tmpdir/src" --strip-components=1
[ -f "$tmpdir/src/scripts/bootstrap.sh" ] || die "archive did not contain scripts/bootstrap.sh"

info "installing files"
if command -v rsync >/dev/null 2>&1; then
  rsync -a --exclude '.git' "$tmpdir/src/" "$POCKETBUFF_HOME/"
else
  # No rsync in base Termux; tar-to-tar keeps it to one pass.
  ( cd "$tmpdir/src" && tar -cf - . ) | ( cd "$POCKETBUFF_HOME" && tar -xf - )
fi

info "starting setup"
rm -rf "$tmpdir"
trap - EXIT
exec bash "$POCKETBUFF_HOME/scripts/bootstrap.sh" ${PASSTHRU[@]+"${PASSTHRU[@]}"}
