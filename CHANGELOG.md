# Changelog

All notable changes are documented here. Format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Attribution: the copyright holder is now named Wim Mangé, recorded in the new
  `COPYRIGHT` file, in `NOTICE`, and in both READMEs

### Planned
- Verified device matrix (the table in `docs/devices.md` is empty at v0.1.0)
- `pocketbuff doctor --json` for issue reports
- Optional Termux package (`pkg install pocketbuff`) so upgrades go through `pkg`

## [0.1.0] — 2026-12-02

First release. Scope is deliberately narrow: install it, keep it working.

### Added
- `install.sh` bootstrap: fetches the repo, then hands off to `scripts/bootstrap.sh`
- `scripts/bootstrap.sh`: dependencies, package install, binary patch, launcher, health check
- `scripts/deps.sh`: installs `nodejs`, `proot`, `gcc`, `glibc`, `openssl-glibc`, `patchelf`
  from the Termux and glibc repositories
- `scripts/upstream-package.sh`: patches the packed npm tarball (adds `android` to `os`,
  adds an `android-arm64` platform target) instead of maintaining a fork
- `scripts/repair.sh`: converts glibc `.so` linker scripts to symlinks, sets the
  runner's ELF interpreter, writes a signature stamp
- `scripts/wrapper.c`: static C launcher that scrubs `LD_*`, provides a synthetic
  `/proc/stat` through `proot`, and re-patches the runner when its signature changes
- `pocketbuff` CLI: `doctor`, `doctor --fix`, `repair`, `upgrade`, `reinstall`, `uninstall`, `version`
- Automatic repair on update — the launcher compares the runner's size and mtime
  against a stamp and re-runs the patch before starting

### Known limitations
- The runner's own auto-update path still goes through the launcher, so an update takes
  one extra start to re-patch; `pocketbuff upgrade` does it in one step
- armv7 (`armeabi-v7a`) is implemented but untested — report results in the device table
- No iPad / iSH support, by design (32-bit x86 emulation cannot run a 64-bit ARM binary)
- Root/Magisk install is not supported; Termux only
