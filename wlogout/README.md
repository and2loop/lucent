<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# wlogout

AB glass fallback session menu (lock, log out, sleep, restart, shut down) in
English or Spanish, for when the shell's own dialog is not running.

`lucent-mode` runs it on every change and writes `~/.config/lucent/wlogout/`;
`lucent-session menu` opens that when the shell does not answer. By hand:

```sh
python3 generate_wlogout.py <out> [--palette NAME] [--mode day|night] [--lang en|es]
python3 generate_wlogout.py <out> --all [--lang en|es]
python3 generate_wlogout.py <out> --palette-json FILE [--lang en|es]
```

Writes `layout` and `style.css` in `<out>`; `--all` writes one directory
`<out>/<palette>-<mode>/` per curated variant. `palette/` must sit next to this
directory.

```sh
python3 generate_wlogout.py ~/.config/wlogout --palette lagoon --mode night --lang es
wlogout -b 5
```

Icons come from `--icons-dir`, else `$LUCENT_SHARE_DIR/wlogout/icons`, else
`icons/` next to the script. A relative `--icons-dir` is relative to the style
sheet, so the directory can be copied together with it.

Each action can be replaced: `--lock-command` (default `lucent-lock`; use
`loginctl lock-session` or your locker elsewhere), `--logout-command`,
`--sleep-command`, `--restart-command`, `--shutdown-command`. Keys: `l`, `e`,
`s`, `r`, `p`.

The style is fixed at generation time: run it again when the palette, mode or
language changes.

```sh
python3 test_wlogout.py
```
