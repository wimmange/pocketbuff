# Updating, and why it used to break

This document is the reason the project exists.

## What happens during an update

Freebuff updates itself: the npm package wrapper fetches a new runner binary and
writes it over `~/.config/manicode/freebuff`. On desktop that's fine. On Android
the new binary arrives **without** the two local modifications it needs:

1. its ELF interpreter points at the desktop glibc loader path, which does not
   exist on Android;
2. nothing re-checks the glibc `.so` symlinks after a glibc package upgrade.

So the pattern is: it works on Monday, an update lands, and Tuesday you get a
bare loader error or `Failed to get CPU information` with no clue why. The fix
is to re-run the whole manual procedure — `patchelf`, the symlink pass, the
wrapper — which is exactly the busywork an adaptation is supposed to remove.

## How Pocketbuff handles it

Two mechanisms, both cheap:

**1. A signature stamp.** After patching, `scripts/repair.sh` writes
`size:mtime` of the runner to `~/.config/manicode/.pocketbuff-stamp`.

**2. The launcher checks it before every start.** `scripts/wrapper.c` compares
the runner's current `size:mtime` against the stamp. If they differ — an update
happened — it runs `pocketbuff repair --quiet` and then starts the CLI. The
repair takes well under a second.

Net effect: an update happens inside a normal launch, not as a separate chore.

## The commands

```bash
pocketbuff upgrade       # update on purpose: reinstall patched package + re-patch
pocketbuff doctor        # check whether the stamps still match
pocketbuff repair        # re-apply patches now
```

`pocketbuff upgrade` is the explicit path: it re-packs the latest npm release
with the Android edits and re-patches. Use it when you want the new version now
rather than whenever upstream decides to push it.

## When an update breaks the patching itself

Upstream can change the package layout — a renamed entry point, a restructured
platform table. Pocketbuff refuses to guess: `scripts/upstream-package.sh`
checks for the exact lines it edits, and if they're gone it stops with

```
no linux-arm64 entry in package/index.js — upstream layout changed
```

rather than producing a half-patched install that fails mysteriously later.
That message is a bug report, not your fault — open an issue with your
`freebuff` version and the output of `pocketbuff doctor`.

## Pinning a version

If a new release is broken for you, install a known-good one and stop auto
upgrading:

```bash
npm view freebuff versions --json | tail -20   # pick one
POCKETBUFF_VERSION=0.4.2 bash scripts/upstream-package.sh --force
```

Then don't run `pocketbuff upgrade` until a fix ships. (Automatic pinning is on
the roadmap; see `CHANGELOG.md`.)
