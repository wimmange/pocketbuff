# Making it usable on a phone

The CLI is a terminal UI built for a 100-column desktop terminal and a physical
keyboard. On a 6" phone you have neither. Pocketbuff doesn't touch the
interface — that's upstream's — but the terminal around it is yours to set up,
and these four changes are most of the difference between "unusable" and
"actually fine".

## 1. An extra keys row

Paste this into `~/.termux/termux.properties`:

```properties
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
```

Then:

```bash
termux-reload-settings
```

Esc, Tab, Ctrl, the arrows and the paging keys are what the TUI asks for
constantly, and on a phone keyboard each is otherwise two taps deep behind a
menu. This one change does more than everything else on this page.

The ready-to-paste file is [../config/termux-extra-keys.properties](../config/termux-extra-keys.properties).

## 2. Landscape, and split screen

Landscape roughly doubles your columns and is the single biggest readability
win. Long-press the Termux notification → **Style** to set font size, and use
Android's split screen with your browser or editor above the terminal.

The TUI reflows on resize, so rotate freely; it does not need a restart.

## 3. Keep the session alive

```bash
termux-wake-lock
```

Without it, backgrounding Termux to read documentation can let Android freeze
the process mid-run. `termux-wake-unlock` when you're done — it costs battery.

## 4. Software keyboard that doesn't eat the screen

- Gboard in **floating** mode leaves the whole terminal visible.
- Hacker's Keyboard or Unexpected Keyboard give you real Ctrl/Alt/Esc and
  arrow keys, which pairs well with the extra keys row.
- Disable autocorrect/suggestions in the keyboard's own settings; they fire on
  every word in a prompt and on every line of code.

## What we deliberately don't do

There is no Pocketbuff "mobile theme", patched prompt, or resized TUI. Skin
patches to upstream's interface break on every release and put the maintenance
cost on the wrong project. If upstream adds a compact layout, this page will
document it instead.
