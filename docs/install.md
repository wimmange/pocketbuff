# Installing Pocketbuff

Two minutes on a good connection. Longer on mobile data, because the Freebuff
runner is a ~125 MB download that has to happen once.

## 1. Get the right Termux

Install Termux **from F-Droid**:

- https://f-droid.org/packages/com.termux/

Do **not** use the Play Store build. It has been unmaintained for years, its
package repositories are stale, and a `pkg install` there fails in ways that
look like Pocketbuff's fault. If you already have the Play Store version, uninstall
it first (this deletes its data — copy anything you need out of `~/storage`).

Android 10 and newer: open Termux once and allow notifications, so you can use
`termux-wake-lock` and Android won't kill a long agent run when the screen
sleeps.

## 2. Run the installer

```bash
pkg update
pkg install -y curl
curl -fsSL https://raw.githubusercontent.com/wimmange/pocketbuff/main/install.sh | bash
```

It prints a plan first, then asks nothing and does:

1. adds the glibc package repo and installs `nodejs`, `proot`, `gcc`, `glibc`,
   `openssl-glibc`, `patchelf`;
2. downloads the `freebuff` npm package, patches two fields, installs it locally;
3. starts the runner once so it downloads its binary (~125 MB);
4. re-points that binary at glibc and fixes the loader scripts;
5. compiles the launcher and installs `freebuff` and `pocketbuff`;
6. runs `pocketbuff doctor` and prints what it found.

If step 3 dies on a bad connection, just re-run the same command — every step
is idempotent and nothing is half-written.

## 3. Check it

```bash
pocketbuff doctor
```

You want `all checks passed`. If not, the output names the failing check and
the command that fixes it. `pocketbuff doctor --fix` tries the obvious ones.

## 4. Use it

```bash
cd ~/some-project
freebuff
```

First run asks you to sign in. Pocketbuff has nothing to do with that step and
never sees your credentials — it's the normal Freebuff flow, on your own account.

## The manual path (if you don't pipe scripts)

Fair enough. Read before you run:

```bash
pkg update
pkg install -y git curl
git clone https://github.com/wimmange/pocketbuff
cd pocketbuff
less install.sh            # read the bootstrap
bash install.sh --dry-run  # see the plan, change nothing
bash scripts/bootstrap.sh  # do it
```

## Takes too long / storage warning

- Runner is ~125 MB; glibc + Node are ~250 MB. Under 400 MB free is not enough.
- On a metered connection, run the install on Wi-Fi. The runner download is
  cached in `~/.config/manicode/` and reused across reinstalls, so this is a
  once-per-device cost.
- `termux-wake-lock` before a long install stops Android from freezing it.

## Uninstall

```bash
pocketbuff uninstall
```

Removes the launcher, the CLI tool, the runner binary and the npm package.
Keeps your projects, your Freebuff settings in `~/.config/manicode`, and your
login. To remove the wrapper files too: `rm -rf ~/.local/share/pocketbuff`.
