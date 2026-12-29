# Contributing to Lucent

Linux desktop: Niri + Quickshell. A portable core with an installer, and a thin NixOS layer over it. See README.md for options and layout.

## Workflow
- Stage new files (`git add`) before building, or Nix will not see them.
- Before finishing: `nix flake check` and build `nixosConfigurations.example`.
- To try the core without Nix: `tools/build.sh --prefix DIR`, or `install.sh --no-sddm --prefix DIR` with a temporary `HOME`.
- `qmllint` does not catch wrong property names: also start the shell in a nested Niri and read its log.

## Rules
- Code, comments and docs in English. UI strings live in `shell/I18n.qml` with identical `en` and `es` keys; English phrases coming from Niri or scripts are mapped in `_phrases`.
- Colour literals of the shell only in `shell/Theme.qml`. The curated palettes are repeated in `palette/lucent_color.py` for the generators; `checks.palette` fails when they differ, or when a palette loses its WCAG AA ratios. No `{` before `pragma Singleton`.
- Do not name a component like a Qt type (`Text`, `Row`).
- Use only the durations and curves defined in `Theme.qml`, and honour `Theme.reduceMotion`.
- No `/nix/store/` in the core (`bin lib shell niri systemd config sddm tools palette kvantum wlogout install.sh uninstall.sh`; checked by `checks.portable-install`). Tools come from `PATH`, data from `LUCENT_SHARE_DIR`. What only NixOS needs goes in `nix/` or `modules/`.
- User services do not inherit the session `PATH`: units start `bin/` scripts by their installed path, and `lib/common.sh` sets the `PATH` they use.
- A new program goes in `tools` of `nix/package.nix` and in the table of `install.sh`; `checks.declared-tools` fails without it.
- GTK, Qt and dconf settings are shared with the user's other desktops. Anything new that Lucent writes there is saved and restored by `bin/lucent-session-restore`; variables go in Niri's `environment` block, never in `environment.d`.
- Renaming a file or a field of the user's settings needs a step in `bin/lucent-migrate` and a case in `checks/upgrade-safety.py`.
- Idle cost matters: no polling timers. Refresh on an event, or only while the panel is open.
- Do not test a second shell inside your live session; never kill processes by name in tests.
- No personal data in the tree (checked by `checks.hygiene`).
