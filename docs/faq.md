# FAQ

### Is this official?

No. Pocketbuff is an unofficial community tool for the Freebuff CLI. Freebuff,
Inc. does not endorse or support it, and issues about Pocketbuff belong here,
not in their tracker.

### Is it legal?

The Freebuff CLI, its agents and its SDK are Apache-2.0, which permits
modification and redistribution. Pocketbuff doesn't redistribute the CLI at all:
it downloads the public npm package on your device and applies two small local
edits so the existing Linux ARM build can run under Termux. Attribution is in
[NOTICE](../NOTICE), and the changes are reversible with `pocketbuff uninstall`.

What is *not* covered by the license is Freebuff's hosted service. Which brings
us to:

### Does it remove ads or get around the hour limits?

No, and it won't. Freebuff is free because ads pay for the models; usage is
metered per account. Pocketbuff changes none of that. Attempts to strip ads,
spoof allowance or pool accounts are against their terms and get accounts
banned — usually the account of whoever tried, which is you.

### Can I run one account across a batch of test devices?

No. Free usage is one account per person; Freebuff asks for phone verification
to enforce that. If you're deploying to a device fleet for a team, each person
signs in with their own account — Pocketbuff is fine for setting up the
*machines*, not for sharing the *access*.

### Do I need to pay for anything?

No. Freebuff's free tier works through this install. Paid plans exist upstream
if you want more hours and more models; Pocketbuff neither needs nor sells them.

### Is it safe? It pipes a script into bash.

Then don't pipe it. The supported alternative:

```bash
git clone https://github.com/wimmange/pocketbuff
cd pocketbuff
less install.sh
bash install.sh --dry-run
bash scripts/bootstrap.sh
```

The scripts install Termux packages from the Termux and glibc repos, download
the npm package, compile one small C file with your compiler, and write only
under `$PREFIX`, `~/.config/manicode` and `~/.local/share/pocketbuff`. No
telemetry, no phone-home. Full details in [SECURITY.md](../SECURITY.md).

### Does it work on an iPad?

No. iSH emulates 32-bit x86; the runner is 64-bit ARM. This isn't a bug we can
fix, so it's out of scope rather than "coming soon".

### Why not just fork the CLI?

A fork would be stale within a week — upstream ships constantly and the catalog
of models changes under you. Patching at install time means no merge conflicts
and no fork to maintain. When upstream changes the lines we patch, the installer
stops and tells you, instead of producing a broken install.

### Will my Freebuff settings survive?

Yes. They live in `~/.config/manicode`, which Pocketbuff only touches to add the
runner binary and a `.pocketbuff-stamp` file. `pocketbuff uninstall` leaves the
directory alone.

### Something broke after an update. Again.

`pocketbuff repair`. If that doesn't do it, `pocketbuff doctor` will name the
check that failed, and [troubleshooting.md](troubleshooting.md) has the matching
error message. The launcher is supposed to catch this automatically; if it
didn't, that's a bug worth an issue.

### Can I help?

Yes — install it once and add your device to [devices.md](devices.md). That
table is currently empty, and it's the single most useful thing this project
needs.
