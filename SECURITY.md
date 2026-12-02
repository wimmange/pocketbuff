# Security

## Reporting

Open a private advisory via **Security → Report a vulnerability** on this
repository, or email the maintainer listed in the GitHub profile. Please do not
open a public issue for anything that could be abused before a fix exists.

## What this project runs

Pocketbuff is a set of shell scripts and one small C launcher. It:

- downloads the `freebuff` package from the public npm registry;
- downloads its own source from this repository's GitHub releases/branches;
- installs Termux packages via `pkg` and `apt` (from the Termux and glibc repos);
- compiles one C file with the device's `cc` and installs it to `$PREFIX/bin`;
- modifies files only under `$PREFIX`, `$HOME/.config/manicode` and
  `$HOME/.local/share/pocketbuff`.

It does not phone home, collect telemetry, or talk to any server other than
GitHub, npm and the Termux package mirrors.

## Things to know before you run it

`curl … | bash` installers deserve suspicion, including this one. If you would
rather not pipe a remote script into a shell, do it the boring way:

```bash
git clone https://github.com/wimmange/pocketbuff
cd pocketbuff
less install.sh          # read it
bash install.sh --dry-run
bash scripts/bootstrap.sh
```

That is the supported path, not a workaround — `install.sh --dry-run` exists
precisely so you can see the plan before anything changes.

## Out of scope

The following are interesting but not vulnerabilities in this project; report
them to the relevant upstream instead:

- Prompt-injection, data handling, or model behaviour in Freebuff itself →
  Freebuff, Inc.
- Ad or usage-limit bypass → please don't; see `docs/faq.md`.
- Advisories in `nodejs`, `proot`, `glibc` or the npm package → their projects.
