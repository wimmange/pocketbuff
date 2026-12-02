#!/usr/bin/env bash
# Smoke tests that run anywhere: syntax, installer plan, CLI behaviour.
# Device-specific behaviour is deliberately out of scope — see CONTRIBUTING.md.
set -euo pipefail

cd "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0
fail=0

t() { # t <description> <command...>
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then
    printf ' ok  %s\n' "$desc"; pass=$((pass + 1))
  else
    printf ' xx  %s\n' "$desc"; fail=$((fail + 1))
  fi
}

echo "== syntax"
for f in install.sh bin/pocketbuff scripts/*.sh scripts/lib/*.sh test/smoke.sh; do
  [ -f "$f" ] || continue
  t "bash -n $f" bash -n "$f"
done

echo "== installer"
t "install.sh --help exits 0" bash ./install.sh --help
t "install.sh --dry-run on non-Termux warns but succeeds" \
  bash ./install.sh --dry-run
t "install.sh rejects unknown flags" \
  bash -c 'bash ./install.sh --nope 2>/dev/null; [ $? -ne 0 ]'

echo "== cli"
t "pocketbuff help" bash ./bin/pocketbuff help
t "pocketbuff version" bash ./bin/pocketbuff version
# Outside Termux the doctor must fail loudly, not pretend to pass.
t "pocketbuff doctor fails outside Termux" \
  bash -c '! bash ./bin/pocketbuff doctor'

echo
if [ "$fail" -gt 0 ]; then
  printf '%s%d failed%s, %d passed\n' $'\033[31m' "$fail" $'\033[0m' "$pass"
  exit 1
fi
printf '%s%d passed%s\n' $'\033[32m' "$pass" $'\033[0m'
