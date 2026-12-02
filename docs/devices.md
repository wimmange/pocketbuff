# Devices

## Verified

| Device | SoC | Android | Termux source | Result | Reported by |
|---|---|---|---|---|---|
| _(none yet)_ | | | | | |

The table is empty at v0.1.0 on purpose. Pocketbuff's Android fixes are
automated from the approach documented in
[Hope2333/freebuff-termux](https://github.com/Hope2333/freebuff-termux), which
reports those steps passing on Android 11+, but this repository's installer has
not been run end to end on physical hardware by its maintainer. Rather than
invent rows, we're asking for them.

**If it worked, or didn't:** open an issue with the device template. One line
per install is genuinely the most valuable contribution to this project right
now.

## Expected to work

| Category | Notes |
|---|---|
| `arm64-v8a`, Android 8–16 | The primary target. Runner, glibc packages and `proot` all have arm64 builds. |
| `armeabi-v7a`, Android 8+ | Implemented (`ld-linux-armhf.so.3` loader path) but untested. Expect it to need a fix; report it. |
| Emulators (x86_64 AVD) | The installer handles `x86_64`, but ARM translation performance makes this useful only for testing the install path. |

## Known not to work

| Platform | Why |
|---|---|
| **iPad / iPhone (iSH, a-Shell)** | iSH emulates 32-bit x86. The runner is a 64-bit ARM glibc binary. There is no path, and none is planned. |
| **Play Store Termux** | Stale package repos; `pkg install glibc-repo` and friends fail. Use F-Droid. |
| **Android 7 and older** | Missing syscalls and SELinux behaviour the `proot` workaround depends on. |
| **OpenWrt / routers** | The runner plus glibc is ~250 MB with `ptrace` overhead on a device where flash is often 16–128 MB. Not a supported target. |
| **Root-only installs (Magisk modules)** | Out of scope: the audience for this tool shouldn't need root, and a system-wide patch is a much bigger blast radius than a Termux prefix. |

## What to include in a report

```bash
pocketbuff doctor
pocketbuff version
getprop ro.product.model
getprop ro.build.version.release
uname -m
termux-info | head -20
```
