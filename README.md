# Lucent

A glass desktop for Linux built on [Niri](https://github.com/YaLTeR/niri) and [Quickshell](https://quickshell.org/): top bar, dock with window cards, start menu, Control Center, Spotlight-like search, notifications, clipboard history, screen capture and recording, lock screen, login theme and a settings window. Day and night modes, five palettes plus one taken from your wallpaper, English (default) and Spanish. Works on NixOS (flake + demo VM) and Arch Linux (installer). Fedora requires Quickshell 0.3+ from COPR (`errornointernet/quickshell`). Debian and Ubuntu require building Niri and Quickshell 0.3+ first.

![Day mode with the start menu](docs/screenshots/desktop-day.jpg)

![Night mode with the calendar and weather](docs/screenshots/desktop-night.jpg)

![Settings window and Control Center](docs/screenshots/settings.jpg)

![The five palettes](docs/screenshots/palettes.jpg)

![The Wallpaper palette on three pictures](docs/screenshots/wallpaper-palette.jpg)

## Highlights

- **Palettes.** Clear Sky, Lagoon, Meadow, Aurora and Nebula, and a sixth, *Wallpaper*, that takes its colours from the picture on screen and follows it when you change the picture or the mode. Text, borders, switches and focus rings keep the WCAG AA ratios with any picture: the colours are adjusted until they do, and `nix flake check` measures them on the shell's own theme. The palette also reaches the window borders, GTK accents, the session menu and Dolphin.
- **Light when idle.** 0.0 % CPU at rest. With programs writing files in the home directory every two seconds, 1.5 % of one core. The process that draws the full-screen effects (about 120 MB) only exists while one is needed. Measured on one laptop in a nested session, without Bluetooth or Wi-Fi traffic.
- **Dolphin AB Glass** (optional). A Kvantum theme for Dolphin alone, with a translucent toolbar and Places panel that Niri blurs. Other applications, and Dolphin in other desktops, keep their style.
- **A session menu that always opens.** If the shell is not running, `Ctrl+Alt+Delete` opens a `wlogout` menu in the same glass, palette and language.

![Dolphin AB Glass, day and night](docs/screenshots/dolphin-glass.jpg)

## Install

### Arch Linux, and other distributions with Niri and Quickshell 0.3+

```sh
git clone https://github.com/and2loop/lucent && cd lucent
./install.sh --check   # what is missing on this machine; changes nothing
./install.sh
```

The installer detects `pacman`, `dnf` or `apt`, shows the command that would install the missing packages, names the ones your release does not have, and asks before running it. Without Niri or with a Quickshell older than 0.3 it stops before changing anything, because the session would not start; `--force` skips that. Lucent itself goes to `~/.local` without root; choose another place with `--prefix DIR`. `--dry-run` prints every step without doing it.

| Distribution | Before running it |
|---|---|
| Arch and derivatives | Nothing: everything needed is in the repositories. `wlogout` (optional) is in the AUR; the installer names it and leaves it to you |
| Fedora | Its own Quickshell is too old: `sudo dnf copr enable errornointernet/quickshell && sudo dnf install --refresh quickshell`. `satty` (annotating captures) is not packaged |
| Debian, Ubuntu | Build [Niri](https://github.com/niri-wm/niri/wiki/Getting-Started) and [Quickshell 0.3+](https://quickshell.org/docs/guide/install-setup). Only Debian testing packages that Quickshell. Ubuntu 24.04 also lacks Source Sans 3 and what `--dolphin-glass` needs |
| Others | `--check` lists every tool that is needed, by command name |

`--dolphin-glass` themes Dolphin, and only then the installer asks for Kvantum and `qt6ct`; `--update --no-dolphin-glass` undoes it and gives Dolphin its own look back at once. Pillow (`python-pillow`, `python3-pillow`, `python3-pil`) is optional: without it the *Wallpaper* palette reads PNG and JPEG only, and takes a second or two per picture.

The installer is tested in an isolated environment on every `nix flake check` (install, update, uninstall, over an existing configuration). It has also been tried on Arch Linux. On Fedora, Debian and Ubuntu it has not, so use `--dry-run` first there and please report what fails.

It keeps the Niri configuration you had, never touches the settings in `~/.config/lucent/`, and only offers the login screen (SDDM) at the end, as a separate question; `--no-sddm` skips it. Log out and pick the Niri session when it finishes.

```sh
git pull && ./install.sh --update   # update; settings are migrated when needed
./uninstall.sh                      # remove it and put your Niri configuration back
```

### NixOS

Needs NixOS 26.05 or newer on `x86_64-linux`, with flakes and Home Manager. Add the flake and import both modules:

```nix
{
  inputs.lucent.url = "github:and2loop/lucent";

  # in your nixosSystem modules:
  #   lucent.nixosModules.default
  #   home-manager.nixosModules.home-manager
  #   { home-manager.sharedModules = [ lucent.homeManagerModules.default ]; }
}
```

```nix
services.lucent.enable = true;                     # system
home-manager.users.me.programs.lucent.enable = true; # user
```

Then rebuild (`sudo nixos-rebuild switch --flake .#yourhost`), log out and pick the Niri session. `hosts/example` is a complete, generic host (user `demo`, `us` keyboard). Replace its file systems before using it on real hardware.

To update, `nix flake update lucent` and rebuild. To uninstall, remove the two module imports, the `lucent` input and both `enable` lines, then rebuild and reboot.

### Try it in a virtual machine

On any distribution with Nix:

```sh
nix run github:and2loop/lucent#demo-vm
```

Log in as `demo` with password `lucent`. The machine gets 4 cores, 4 GB of RAM and a VirtIO GPU with 3D acceleration, so the host needs KVM and working OpenGL (on non-NixOS hosts QEMU may need `nixGL`). Its disk is created as `lucent-example.qcow2` in the current directory; delete it to start over.

### Your settings

They live in `~/.config/lucent/` and survive updates and removal: at the next login `lucent-migrate` brings files written by older versions up to date without touching the rest. To remove them too, use `./uninstall.sh --purge`, or on NixOS log out of Niri once before removing the modules, which restores the look of GTK applications, and then delete `~/.config/lucent`, `~/.cache/lucent`, `~/.local/share/lucent` and `~/.local/state/lucent`.

### Your other desktops

GNOME, Plasma and the rest read some of the settings Lucent changes: light or dark mode, theme, icons, cursor, font and window buttons of GTK applications. Lucent saves them when Niri starts and gives back each exact value when it ends. After a crash or a power cut, that happens the next time you log in to the other desktop. The Qt platform theme is set only inside Niri. `./uninstall.sh` restores the same values, even from inside the session.

## Shortcuts

`Meta` is the Super key. The full list is in Settings → Apps & Language → Keyboard shortcuts.

| Shortcut | Action |
|---|---|
| `Meta+Return` | Terminal |
| `Meta+E` | Files |
| `Alt+Space` | Search |
| `Meta+V` | Clipboard history |
| `Meta+Q` | Close window |
| `Meta+W` | Overview |
| `Meta+Shift+S` | Capture an area |
| `Meta+P` | Displays and projector |
| `Meta+L` | Lock screen |
| `Ctrl+Alt+Delete` | Log out or shut down |

## Customising Niri

Lucent ends its generated configuration with `include optional=true "~/.config/lucent/user.kdl"`. Put your own Niri settings and key bindings there; the file is yours and Lucent never writes it. Check the result with `niri validate`.

If `user.kdl` stops the configuration from validating when the session starts, Lucent renames it to `user.kdl.bad`, starts without your changes and says so in a notification. Without this Niri would fall back to its factory configuration, with no bar and none of the shortcuts. The check runs only at login: an error introduced while the session is running is reported by Niri itself and the previous configuration stays in effect.

```kdl
// ~/.config/lucent/user.kdl
layout {
    gaps 12
}
```

## Known limits

- The login screen (SDDM) and the swaylock fallback use the wallpapers set in the module; the main lock screen follows the ones chosen in Settings.
- The login screen runs before any user session, so it does not know the clock format chosen in Settings. It follows the system locale unless `clockFormat` (NixOS) or `--clock-format` (installer) says `12h` or `24h`.
- The lock and login screens adapt to a light wallpaper at night or a dark one by day. For the bar and panels, turn on *Reduce transparency* if text is hard to read.
- GTK applications pick up a new palette accent the next time they start, and an open Dolphin window keeps the theme it started with.
- With the *Wallpaper* palette the login screen takes its colours from the pictures set in the module, when the system is built.

## NixOS options

Available as `services.lucent.*`; `programs.lucent.*` inherits them and can override.

| Option | Default | Meaning |
|---|---|---|
| `language` | `"auto"` | `en`, `es` or follow the system locale |
| `palette` | `"clear-sky"` | `clear-sky`, `lagoon`, `meadow`, `aurora`, `nebula` or `wallpaper` |
| `barStyle` | `"capsule"` | `capsule`, `edge`, `straight` |
| `keyboardLayout` / `keyboardVariant` | `"us"` / `""` | XKB |
| `clockFormat` | `"auto"` | login screen clock: `auto`, `12h` or `24h` |
| `wallpaper` | `null` | default image for day and night |
| `avatarPath` | `null` | user picture; `null` draws the glass avatar |
| `defaultApps.{terminal,files,editor,browser}` | foot, Nautilus, Text Editor, Firefox | `package`, `desktopId`, `name` |
| `dolphinGlass.enable` | `false` | installs Dolphin with the AB glass theme |

To open folders with the themed Dolphin too:

```nix
services.lucent = {
  dolphinGlass.enable = true;
  defaultApps.files = { package = pkgs.kdePackages.dolphin; desktopId = "org.kde.dolphin"; };
};
```

`language`, `palette` and `barStyle` seed state files in `~/.config/lucent/` once; the settings window owns them afterwards.

Settings also covers displays, keyboard and pointer, idle timers, default applications and text size. It writes to `~/.config/lucent/`: `input.kdl` and `outputs.kdl` are validated and then included by the Niri configuration (delete one to go back to the defaults), and `idle.conf` drives the `lucent-idle` service.

## Layout

| Path | Content |
|---|---|
| `bin/`, `lib/` | Commands (`lucent-*`) and what they share |
| `shell/` | Quickshell shell (QML and shaders) |
| `niri/`, `config/` | Niri configuration, animations, menus and autostart entries |
| `palette/` | Colour roles from a wallpaper; window border and GTK accents |
| `kvantum/`, `wlogout/` | Theme generators for Dolphin and the session menu |
| `systemd/user/` | User services |
| `sddm/` | Login theme |
| `icons/`, `assets/` | Lucent3D icon theme, wallpapers and emoji data |
| `tools/` | Build scripts: `tools/build.sh` assembles everything above under a prefix |
| `install.sh`, `uninstall.sh` | Installer for any distribution |
| `flake.nix`, `nix/`, `modules/`, `hosts/` | NixOS layer: packages the same files |
| `checks/` | Tests, run by `nix flake check` |

Nothing outside the NixOS layer mentions the Nix store: programs are found in `PATH` and data next to the scripts or in `LUCENT_SHARE_DIR`.

## Develop

The rules of the code are in [CONTRIBUTING.md](CONTRIBUTING.md).

```sh
nix flake check
nix build .#nixosConfigurations.example.config.system.build.toplevel
```

## Wallpapers

By default the day shows the glass seascape and the night the City of Arts and Sciences in Valencia. Settings → Appearance picks the day and the night picture separately (`~/.config/lucent/wallpaper-day` and `wallpaper-night`): the bundled pairs, pictures in `~/Pictures/Wallpapers` and the ones installed on the system. Credits are in [ASSETS.md](ASSETS.md).

## Network and privacy

The weather card is off until it has a location:

- type a city in Settings → Clipboard & Privacy (looked up by name with the Open-Meteo geocoding API),
- or write `~/.config/lucent/weather.json` (`lat`, `lon`, `label`),
- or turn on *Automatic weather location (by IP)*, which asks get.geojs.io or ipwho.is for an approximate position. Turning it off deletes the cached location and forecast.

The forecast comes from [Open-Meteo](https://open-meteo.com). Clock format, first day of the week and units follow the system locale and can be changed in Settings → Apps & Language.

## License

Copyright (C) 2026 and2loop

Lucent is free software: you can redistribute it and/or modify it under the terms of the [GNU General Public License](LICENSE) as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version. It is distributed in the hope that it will be useful, but without any warranty; without even the implied warranty of merchantability or fitness for a particular purpose. Bundled wallpapers keep their own licences, listed in [ASSETS.md](ASSETS.md).
