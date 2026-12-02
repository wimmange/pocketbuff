# Troubleshooting

Start here:

```bash
pocketbuff doctor
```

Every check prints either `ok` or the failing item plus the command that fixes
it. Below is the same information, by error message.

---

### `EBADPLATFORM` / `Unsupported platform: android`

The npm package refused to install because its `package.json` lists only
`darwin`, `linux`, `win32`.

You're probably installing the package by hand instead of through Pocketbuff.
Run `bash scripts/upstream-package.sh` — it patches the packed tarball. If you
already did and still see this, `pocketbuff upgrade --force`.

---

### `Failed to get CPU information` / `ERR_SYSTEM_ERROR`

Android 11+ denies apps read access to `/proc/stat`, so libuv's CPU probe fails
and the CLI exits on startup.

```bash
pkg install proot
pocketbuff repair
```

The launcher feeds a synthetic `/proc/stat` through `proot`. If `proot` is
missing it falls back to a direct start, which is why `--version` works but a
real session dies.

---

### `invalid ELF header`

Termux's glibc package ships `libc.so` and friends as ASCII `ld` linker scripts,
not ELF files. The runner `dlopen()`s `libc.so`, gets text, and gives up.

```bash
pocketbuff repair
```

That converts the scripts to symlinks to the real versioned objects
(`libc.so` → `libc.so.6`). Re-run it after any `apt upgrade` of glibc.

---

### `not executable` / `cannot execute: required file not found` / loader error

The runner's ELF interpreter is pointing at a desktop glibc path.

```bash
pocketbuff repair
```

Usually this appears right after a Freebuff update. The launcher should have
caught it automatically; if you see it, the stamp got out of sync — `pocketbuff
doctor` will show it.

---

### Works today, broken after an update

That's the case this project was built for. `pocketbuff repair`, then check
[docs/updating.md](updating.md) for why it happened and how the launcher is
meant to prevent it.

---

### `CouldntReadCurrentDirectory`

SELinux restricts some `/data/` reads, and certain runner builds scan parent
directories at startup. Partial workaround: run the CLI from your home
directory rather than a deep path under `/data/`:

```bash
cd ~ && freebuff
```

Still open upstream. Report your device in the device table if you hit it.

---

### `pkg install` fails, or `apt` can't find `glibc`

You're on the Play Store Termux build. Uninstall it and install from
[F-Droid](https://f-droid.org/packages/com.termux/). Then:

```bash
pkg update && pkg install glibc-repo && apt update
```

---

### The download stalls at ~125 MB

Mobile data, a captive portal, or Android freezing the background session.
Wi-Fi plus `termux-wake-lock`, then re-run the installer — the partial file is
discarded and the download restarts cleanly.

---

### `proot` is very slow

`proot` works by `ptrace`, which adds overhead on file-heavy operations. During
interactive use this is not noticeable; during a large build inside an agent run
it can be. There is no faster substitute on stock Android — `POCKETBUFF_NO_PROOT=1
freebuff` skips it if you're on a device where `/proc/stat` is readable, but
most Android 11+ devices will then crash on startup.

---

### Nothing here matches

```bash
pocketbuff doctor
pocketbuff version
getprop ro.product.model; getprop ro.build.version.release; uname -m
```

Paste all of that into a new issue using the device template. Those four lines
are what makes a report actionable.
