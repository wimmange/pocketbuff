# Pocketbuff

**The Freebuff CLI, set up properly on Android.**

One command installs it, one command fixes it, and updates stop breaking it.

```bash
pkg install curl
curl -fsSL https://raw.githubusercontent.com/wimmange/pocketbuff/main/install.sh | bash
```

Then open any project in Termux and run `freebuff`.

[![License: Apache 2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Platform: Termux](https://img.shields.io/badge/platform-Termux%20%2F%20Android-3ddc84.svg)](docs/install.md)
[![Status: v0.1.0](https://img.shields.io/badge/status-v0.1.0-orange.svg)](CHANGELOG.md)

> **Unofficial.** Pocketbuff is a community setup and maintenance tool for the
> [Freebuff CLI](https://freebuff.com/cli). It is not affiliated with, endorsed
> by, or supported by Freebuff, Inc. Freebuff is free and ad-funded; this
> project does not remove ads, pool accounts, or resell access to it.

---

## Why this exists

The Freebuff CLI is a glibc binary wrapped in an npm package that officially
targets desktop operating systems. Android is not one of them, so getting it
running in Termux means solving five separate problems: the npm `os` field
rejects `android`, the platform map has no `android-arm64` entry, the binary's
interpreter has to be re-pointed at glibc, Termux's glibc ships `.so` files as
ASCII linker scripts that break `dlopen`, and Android 11+ blocks `/proc/stat`
so libuv's CPU probe dies on startup.

Those fixes are known. What was missing was a way to **keep** them applied.
Upstream auto-updates replace the patched binary with a fresh one, and the
install silently stops working until you notice and re-run everything by hand.

That is what Pocketbuff adds: the patches are re-applied automatically, by the
launcher itself, before the CLI starts.

## What it handles

| Problem | What you'd see | What Pocketbuff does |
|---|---|---|
| npm refuses `android` | `EBADPLATFORM` | Patches the packed tarball, installs it locally |
| No `android-arm64` target | `Unsupported platform` | Adds the mapping to the platform table |
| Binary is glibc-linked | `not executable` / loader error | `patchelf` sets the glibc interpreter |
| `.so` files are linker scripts | `invalid ELF header` | Converts them to symlinks to the real objects |
| Android 11+ blocks `/proc/stat` | `Failed to get CPU information` | Launcher feeds `libuv` a synthetic file via `proot` |
| Loader variable leaks | Random `cannot open shared object` | Launcher scrubs `LD_*` before exec |
| **Updates undo the patching** | Works today, broken tomorrow | **Launcher detects the new binary and re-patches it** |

## Commands

```bash
freebuff                 # the CLI itself (launched through Pocketbuff)
pocketbuff doctor        # health check with a fix hint per problem
pocketbuff doctor --fix   # check and repair
pocketbuff repair        # re-apply the Android patches
pocketbuff upgrade       # update Freebuff, keep the patches
pocketbuff uninstall     # remove it, keep your projects and your login
```

## Requirements

- Termux **from [F-Droid](https://f-droid.org/packages/com.termux/)**, not the
  Play Store build (that one is stale and its packages fail).
- Android 8 or newer, `arm64-v8a` or `armeabi-v7a`.
- ~400 MB free: glibc and Node come to roughly 250 MB, the runner is ~125 MB.
- No root. No Magisk. Nothing is modified outside Termux's own prefix and your
  home directory.

## What this project will not do

Saying no up front saves everyone time:

- **No ad removal, no rate-limit tricks.** Freebuff is funded by ads and
  metered in hours per account. Wrapping it does not change that, and beating
  those limits is both against their terms and a good way to lose your account.
- **No shared or pooled accounts.** One person, one account. The "deploy it to
  a shelf of test devices on one login" idea doesn't work and shouldn't.
- **No iPad / iSH support.** iSH emulates 32-bit x86; the runner is a 64-bit
  ARM binary. There is no path there, so it isn't on the roadmap.
- **No TUI rewrite.** The interface belongs to upstream. Pocketbuff makes the
  *terminal around it* usable on a phone (extra keys, sizing, split screen —
  see [docs/touch.md](docs/touch.md)).

## Status

`v0.1.0`. The install path is automated end to end and the scripts pass lint
and a dry-run in CI, but **the full flow has not yet been verified on physical
hardware from this repo alone** — the Android-specific fixes are inherited from
the documented work in
[Hope2333/freebuff-termux](https://github.com/Hope2333/freebuff-termux), which
reports them passing on Android 11+. If you install it, please
[add your device](docs/devices.md); that table is the most useful thing this
repo can collect right now.

## Documentation

| | |
|---|---|
| [docs/install.md](docs/install.md) | Step-by-step, copy-paste, plus a manual path |
| [docs/updating.md](docs/updating.md) | How updates work now, and what changed |
| [docs/touch.md](docs/touch.md) | Making the TUI pleasant on a phone keyboard |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Every error message we know, and its fix |
| [docs/devices.md](docs/devices.md) | Tested devices and reported Android versions |
| [docs/faq.md](docs/faq.md) | Account questions, licensing, "is this safe" |

## Credits

Pocketbuff builds directly on two upstream projects and stands on the shoulders
of an earlier community adaptation:

- [CodebuffAI/freebuff](https://github.com/CodebuffAI/freebuff) — the CLI, agents
  and SDK (Apache-2.0).
- [Hope2333/freebuff-termux](https://github.com/Hope2333/freebuff-termux) — the
  original Termux adaptation whose `/proc/stat` and `patchelf` approach this
  automates.
- [termux/proot](https://github.com/termux/proot) — path redirection without root.

See [NOTICE](NOTICE) for the full attribution.

## License

Apache-2.0. See [LICENSE](LICENSE) for the terms, and [NOTICE](NOTICE) plus
[COPYRIGHT](COPYRIGHT) for attribution.

---

© 2026 Wim Mangé. Freebuff is a trademark of Freebuff, Inc.; this is an
unofficial community project.
