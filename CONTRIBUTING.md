# Contributing

The most useful thing you can do for this project right now is **report whether
it installed on your device**. Open an issue with the device template; that
populates `docs/devices.md`, which is currently empty.

## Ground rules

- This project wraps the Freebuff CLI. It does not remove ads, bypass usage
  limits, share accounts, or patch the TUI. PRs that do any of those will be
  closed.
- Keep the install path non-destructive: nothing outside `$PREFIX`, `$HOME` and
  Pocketbuff's own directories.
- Patch upstream at install time. **Do not vendor or fork the Freebuff package.**
  A hard-coded fork goes stale within weeks and shifts the maintenance burden
  onto you.

## Development

You do not need Android to work on most of this:

```bash
git clone https://github.com/wimmange/pocketbuff
cd pocketbuff
make check              # bash -n on every script, shellcheck if present, C build
bash ./install.sh --dry-run
```

`--dry-run` is the main test harness: it exercises argument parsing and the
plan without touching anything. (Scripts are invoked through `bash` on purpose;
a clone does not always carry the executable bit.)

Testing on a device is the real test:

```bash
# inside Termux, from a clone
bash scripts/bootstrap.sh
pocketbuff doctor
```

## Sending a change

1. One concern per PR. "Fix armv7" and "rewrite the docs" are two PRs.
2. Say which device and Android version you verified on, or state that you
   didn't verify on hardware. Both are acceptable; silence is not.
3. Update `CHANGELOG.md` under `[Unreleased]`.
4. If a change touches how the package is patched, explain how you confirmed it
   still applies to the current upstream version — upstream moves, and a patch
   that silently no-ops is worse than one that fails loudly.

## Style

- Bash: `set -euo pipefail`, quote everything, `shellcheck`-clean, no `eval`.
- Errors must say what to do next, not just what broke. Every `die` in this
  repo names the command that fixes the problem.
- Prose: plain English, no marketing. Chinese docs mirror the English ones
  section by section.
