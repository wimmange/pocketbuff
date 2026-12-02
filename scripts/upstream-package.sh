#!/usr/bin/env bash
# Install the `freebuff` npm package with the two Android edits it needs.
#
# Upstream declares os: [darwin, linux, win32], and its platform map has no
# android-arm64 entry. Both edits live in released JS, so we patch the packed
# tarball instead of forking: no merge conflicts, no stale fork, and it keeps
# working when upstream ships. If a future release changes shape and we cannot
# find the target, we stop and say so rather than half-patch it.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/common.sh
. "$SCRIPT_DIR/lib/common.sh"

require_termux
FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

work=$(mktemp -d "${TMPDIR:-/tmp}/pocketbuff-pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
cd "$work"

info "packing freebuff from npm"
version=$(npm view freebuff version 2>/dev/null || true)
[ -n "$version" ] || die "could not reach the npm registry (check your connection)"
say "    latest: $version"

npm pack "freebuff@$version" --silent >/dev/null
tarball=$(ls freebuff-*.tgz 2>/dev/null | head -1)
[ -n "$tarball" ] || die "npm pack produced no tarball"

tar -xzf "$tarball"

# ---- edit 1: allow the android platform -------------------------------
node -e '
const fs = require("fs");
const p = "package/package.json";
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.os = Array.isArray(j.os) ? j.os : [];
if (!j.os.includes("android")) j.os.push("android");
if (Array.isArray(j.cpu) && !j.cpu.includes("arm64")) j.cpu.push("arm64");
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
' || die "could not rewrite package.json"

# ---- edit 2: map android-arm64 to the linux-arm64 runner --------------
jsfile=""
for candidate in package/index.js package/cli.js package/bin/freebuff.js; do
  [ -f "$candidate" ] && jsfile="$candidate" && break
done
[ -n "$jsfile" ] || die "no entry point found in the package — upstream layout changed
    Please open an issue: ${POCKETBUFF_ISSUES:-https://github.com/wimmange/pocketbuff/issues}"

if grep -q "'android-arm64'\|\"android-arm64\"" "$jsfile"; then
  say "    platform map already contains android-arm64"
else
  # Copy the linux-arm64 line and rename only the key — the value stays the
  # same release artifact, which is what we actually run under glibc.
  lineline=$(grep -m1 "linux-arm64['\"]*:" "$jsfile" || true)
  [ -n "$lineline" ] || die "no linux-arm64 entry in $jsfile — upstream layout changed
    Please open an issue with your freebuff version ($version)."
  # First occurrence only: the key is renamed, the artifact value is kept.
  androidline=${lineline/linux-arm64/android-arm64}
  awk -v ins="$androidline" '
    { print }
    !done && /linux-arm64/ { print ins; done = 1 }
  ' "$jsfile" > "$jsfile.new"
  mv "$jsfile.new" "$jsfile"
fi

count=$(grep -c "android-arm64" "$jsfile" || true)
[ "$count" -ge 1 ] || die "platform patch did not apply to $jsfile"

# ---- install ----------------------------------------------------------
info "installing patched package"
if [ "$FORCE" -eq 1 ]; then
  npm uninstall -g freebuff >/dev/null 2>&1 || true
fi
npm install -g "./$tarball" --force --no-audit --no-fund >/dev/null 2>&1 || \
  npm install -g "./$tarball" --force --no-audit --no-fund

command -v termux-fix-shebang >/dev/null 2>&1 && termux-fix-shebang "$PREFIX/lib/node_modules/freebuff" >/dev/null 2>&1 || true

installed=$(npm ls -g --depth=0 freebuff 2>/dev/null | grep -o '[0-9][0-9.]*' | head -1 || true)
ok "freebuff ${installed:-$version} installed with Android patches"
printf '%s\n' "${installed:-$version}" > "$POCKETBUFF_STATE/package-version"
log_line "installed freebuff ${installed:-$version}"
