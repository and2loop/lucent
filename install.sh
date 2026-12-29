#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Install Lucent on Arch, Fedora, Debian, Ubuntu or any other systemd distribution.
# On NixOS use the flake instead (see README.md).
set -euo pipefail

src=$(dirname -- "$(readlink -f -- "$0")")
# shellcheck source=tools/install-common.sh
. "$src/tools/install-common.sh"

usage() {
  cat <<'HELP'
Usage: ./install.sh [options]

  --check            List missing dependencies and stop; changes nothing
  --dry-run          Show every step without doing it
  --update           Update an installation, keeping all settings
  --prefix DIR       Where to install (default: ~/.local)
  --no-sddm          Do not offer the login screen
  --clock-format F   Login screen clock: auto, 12h or 24h (default: auto)
  --keyboard L[:V]   Keyboard layout and variant (default: the system's)
  --dolphin-glass    Dolphin in AB glass inside Niri; --no-dolphin-glass undoes it
  --force            Install even without Niri or Quickshell 0.3
  --help             This text

Your settings live in ~/.config/lucent and are never overwritten. The Niri
configuration you had is kept, and ./uninstall.sh puts it back.
HELP
}

prefix="" check_only=0 update=0 with_sddm=1 clock_format="" keyboard="" dolphin_glass="" force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check_only=1 ;;
    --dry-run) dry_run=1 ;;
    --update) update=1 ;;
    --no-sddm) with_sddm=0 ;;
    --prefix) prefix=${2:?--prefix needs a directory}; shift ;;
    --clock-format) clock_format=${2:?--clock-format needs auto, 12h or 24h}; shift ;;
    --keyboard) keyboard=${2:?--keyboard needs a layout}; shift ;;
    --dolphin-glass) dolphin_glass=1 ;;
    --no-dolphin-glass) dolphin_glass=0 ;;
    --force) force=1 ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "unknown option $1" ;;
  esac
  shift
done
case "$clock_format" in "" | auto | 12h | 24h) ;; *) die "--clock-format must be auto, 12h or 24h" ;; esac
[[ -z $keyboard || $keyboard =~ ^[a-z,]+(:[a-zA-Z0-9_,-]*)?$ ]] || die "--keyboard must look like us or us:intl"

if [ -e /etc/NIXOS ] && [ "$check_only" = 0 ] && [ -z "${LUCENT_TEST_INSTALL:-}" ]; then
  die "this is NixOS: use the flake instead, see README.md"
fi
[ "$(id -u)" != 0 ] || [ -n "${LUCENT_TEST_INSTALL:-}" ] || die "run this as your user; it asks for root only when needed"

if [ "$update" = 1 ]; then
  [ -r "$record/prefix" ] || die "nothing to update: Lucent was not installed with this script"
  [ -n "$prefix" ] || prefix=$(<"$record/prefix")
fi
prefix=${prefix:-$HOME/.local}
[[ $prefix == /* ]] || prefix=$PWD/$prefix
prefix=${prefix%/}
if [ "$check_only" = 0 ] && [ -r "$record/prefix" ] && [ "$(<"$record/prefix")" != "$prefix" ]; then
  die "Lucent is already in $(<"$record/prefix"); run ./uninstall.sh first to move it"
fi

# --- Dependencies ---------------------------------------------------------------

distro_family() {
  local ID="" ID_LIKE=""
  # shellcheck disable=SC1090,SC1091
  . "${LUCENT_OS_RELEASE:-/etc/os-release}" 2>/dev/null || true
  case " $ID $ID_LIKE " in
    *" arch "*) echo arch ;;
    *" fedora "* | *" rhel "*) echo fedora ;;
    *" debian "* | *" ubuntu "*) echo debian ;;
    *) echo other ;;
  esac
}
family=$(distro_family)

# need: b = to build, r = the desktop does not work without it, o = one feature
# lost. "-" means the distribution has no package for it, and "a/b" that the name
# depends on the release: the first one found is used.
# command | need | arch | fedora | debian | what for
dependencies() {
  cat <<'TABLE'
python3|b|python|python3|python3|building, settings and the wallpaper palette
pillow|o|python-pillow|python3-pillow|python3-pil|wallpaper palette from any picture format, and faster
qsb|b|qt6-shadertools|qt6-qtshadertools-devel|qt6-shader-baker|building the shaders
niri|r|niri|niri|-|the compositor
quickshell|r|quickshell|-|quickshell|the desktop shell
jq|r|jq|jq|jq|clipboard, displays and recording
swaylock|r|swaylock|swaylock|swaylock|locking the screen
swayidle|r|swayidle|swayidle|swayidle|locking when idle or suspending
swaybg|r|swaybg|swaybg|swaybg|the wallpaper
wl-copy|r|wl-clipboard|wl-clipboard|wl-clipboard|the clipboard
notify-send|r|libnotify|libnotify|libnotify-bin|notifications
dconf|r|dconf|dconf|dconf-cli|light and dark mode in GTK applications
cmp|r|diffutils|diffutils|diffutils|applying a mode or a palette
flock|r|util-linux|util-linux-core|util-linux|everything that runs once at a time
pgrep|r|procps-ng|procps-ng|procps|locking the screen
wpctl|r|wireplumber|wireplumber|wireplumber|volume
gtk-launch|r|gtk3|gtk3|libgtk-3-bin|opening applications
dbus-monitor|r|dbus|dbus-tools|dbus-bin|notification sources
cliphist|o|cliphist|cliphist|cliphist|clipboard history
grim|o|grim|grim|grim|screenshots
slurp|o|slurp|slurp|slurp|choosing an area
satty|o|satty|-|-|annotating screenshots
wf-recorder|o|wf-recorder|wf-recorder|wf-recorder|screen recording
ffprobe|o|ffmpeg|ffmpeg-free|ffmpeg|screen recording
pactl|o|libpulse|pulseaudio-utils|pulseaudio-utils|sound in recordings
pw-play|o|pipewire-audio|pipewire-utils|pipewire-bin|interface sounds
tesseract|o|tesseract|tesseract|tesseract-ocr|copying text from the screen
fuzzel|o|fuzzel|fuzzel|fuzzel|menus when the shell is not running
wlogout|o|-|wlogout|wlogout|session menu when the shell is not running
wlsunset|o|wlsunset|wlsunset|wlsunset|night light
wl-mirror|o|wl-mirror|wl-mirror|wl-mirror|mirroring displays
brightnessctl|o|brightnessctl|brightnessctl|brightnessctl|brightness
powerprofilesctl|o|power-profiles-daemon|power-profiles-daemon|power-profiles-daemon|power modes
playerctl|o|playerctl|playerctl|playerctl|media keys
nmcli|o|networkmanager|NetworkManager|network-manager|Wi-Fi
nm-connection-editor|o|nm-connection-editor|nm-connection-editor|nm-connection-editor/network-manager-gnome|network settings
bluetoothctl|o|bluez-utils|bluez|bluez|Bluetooth
blueman-manager|o|blueman|blueman|blueman|Bluetooth pairing
udiskie|o|udiskie|udiskie|udiskie|mounting USB drives
fd|o|fd|fd-find|fd-find|file search
curl|o|curl|curl|curl|weather
xkbcli|o|libxkbcommon|libxkbcommon-utils|libxkbcommon-tools|choosing the keyboard layout in Settings
lspci|o|pciutils|pciutils|pciutils|the graphics card in Settings, About
xdg-open|o|xdg-utils|xdg-utils|xdg-utils|opening files
xdg-user-dir|o|xdg-user-dirs|xdg-user-dirs|xdg-user-dirs|the pictures and videos folders in your language
xwayland-satellite|o|xwayland-satellite|xwayland-satellite|-|X11 applications
TABLE
  # Nobody else needs these, so they are only mentioned when they are of use.
  [ "$dolphin_glass" = 1 ] || return 0
  cat <<'TABLE'
dolphin|r|dolphin|dolphin|dolphin|the file manager you asked to theme
kvantum|r|kvantum|kvantum|qt6-style-kvantum|the glass style of Dolphin
qt6ct|r|qt6ct|qt6ct|qt6ct|giving that style to Dolphin alone
kwriteconfig6|o|kconfig|kf6-kconfig|libkf6config-bin|the selection colour inside Dolphin
TABLE
}

# A Qt 6 plugin has no command to look for.
qt6_plugin() { # PATH UNDER THE PLUGIN DIRECTORY
  local dir
  for dir in /usr/lib/qt6/plugins /usr/lib64/qt6/plugins /usr/lib/*/qt6/plugins ${QT_PLUGIN_PATH:+${QT_PLUGIN_PATH//:/ }}; do
    [ -e "$dir/$1" ] && return 0
  done
  return 1
}

have() {
  case "$1" in
    qsb)
      command -v qsb >/dev/null 2>&1 && return 0
      local dir
      for dir in /usr/lib/qt6/bin /usr/lib64/qt6/bin /usr/lib/qt6/libexec /usr/lib/*/qt6/bin; do
        [ -x "$dir/qsb" ] && return 0
      done
      return 1 ;;
    pillow) python3 -c 'import PIL' >/dev/null 2>&1 ;;
    kvantum) qt6_plugin styles/libkvantum.so ;;
    qt6ct) qt6_plugin platformthemes/libqt6ct.so ;;
    fd) command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1 ;;
    *) command -v "$1" >/dev/null 2>&1 ;;
  esac
}

# missing_packages holds "PACKAGE COMMAND" pairs.
missing_build=() missing_runtime=() missing_packages=() unpackaged=()
check_dependencies() {
  local command need arch fedora debian purpose package label
  while IFS='|' read -r command need arch fedora debian purpose; do
    if have "$command"; then continue; fi
    case "$family" in arch) package=$arch ;; fedora) package=$fedora ;; debian) package=$debian ;; *) package="" ;; esac
    case "$need" in
      b) label="needed to install" missing_build+=("$command") ;;
      r) label="needed" missing_runtime+=("$command") ;;
      *) label="optional" ;;
    esac
    info "$(printf '%-22s %-18s %s' "$command" "$label" "$purpose")"
    if [ "$package" = - ]; then unpackaged+=("$command")
    elif [ -n "$package" ]; then missing_packages+=("$package $command"); fi
  done < <(dependencies)
}

# Only the font and icon packages have no command to look for.
check_fonts() {
  command -v fc-list >/dev/null 2>&1 || return 0
  local fonts
  fonts=$(fc-list : family 2>/dev/null)
  if ! grep -qE 'Source Sans (3|Pro)' <<<"$fonts"; then
    info "$(printf '%-22s %-18s %s' "Source Sans 3" "optional" "the interface font")"
    case "$family" in
      arch) missing_packages+=("adobe-source-sans-fonts Source Sans 3") ;;
      fedora) missing_packages+=("adobe-source-sans-pro-fonts Source Sans 3") ;;
      debian) missing_packages+=("fonts-adobe-sourcesans3 Source Sans 3") ;;
    esac
  fi
  if ! grep -q 'JetBrains Mono' <<<"$fonts"; then
    info "$(printf '%-22s %-18s %s' "JetBrains Mono" "optional" "shortcut keys and code")"
    case "$family" in
      arch) missing_packages+=("ttf-jetbrains-mono JetBrains Mono") ;;
      fedora) missing_packages+=("jetbrains-mono-fonts-all JetBrains Mono") ;;
      debian) missing_packages+=("fonts-jetbrains-mono JetBrains Mono") ;;
    esac
  fi
}

# Where to get what the distribution does not package. Never done automatically.
where_to_get() { # COMMAND
  case "$family/$1" in
    arch/niri | arch/quickshell) echo "sudo pacman -S $1" ;;
    fedora/niri) echo "sudo dnf install niri" ;;
    fedora/quickshell)
      echo "Fedora packages an older one; 0.3 is in the COPR errornointernet/quickshell"
      echo "(https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell):"
      echo "sudo dnf copr enable errornointernet/quickshell && sudo dnf install --refresh quickshell" ;;
    debian/niri) echo "not in Debian or Ubuntu; build it: https://github.com/niri-wm/niri/wiki/Getting-Started" ;;
    debian/quickshell) echo "only in Debian testing; anywhere else build 0.3 or later: https://quickshell.org/docs/guide/install-setup" ;;
    */niri) echo "https://github.com/niri-wm/niri/wiki/Getting-Started" ;;
    */quickshell) echo "https://quickshell.org/docs/guide/install-setup" ;;
    arch/wlogout) echo "only in the AUR (optional): yay -S wlogout" ;;
    */xwayland-satellite) echo "https://github.com/Supreeeme/xwayland-satellite" ;;
    */satty) echo "https://github.com/gabm/Satty" ;;
    debian/kvantum) echo "this release has no Qt 6 style; the Dolphin theme needs Debian 13 or a newer Ubuntu" ;;
    "$family/Source Sans 3") echo "https://github.com/adobe-fonts/source-sans" ;;
    *) echo "no package for it in the enabled repositories" ;;
  esac
}
explain_unpackaged() {
  local name line
  for name in "${unpackaged[@]}"; do
    case "$name" in niri | quickshell) continue ;; esac # explained below, with what it means
    while IFS= read -r line; do info "$name: $line"; done < <(where_to_get "$name")
  done
}

# One unknown name fails the whole command, so only names this release has go in
# it. Everything left out is said, never dropped in silence.
in_repositories() { # PACKAGES: prints the ones that exist
  local package
  case "$family" in
    arch) for package in "$@"; do if pacman -Si "$package" >/dev/null 2>&1; then echo "$package"; fi; done ;;
    fedora) dnf -q repoquery --qf '%{name}\n' "$@" 2>/dev/null | sort -u || true ;;
    debian) for package in "$@"; do if apt-cache show "$package" >/dev/null 2>&1; then echo "$package"; fi; done ;;
  esac
}

install_packages() {
  local -a command packages=() names=() candidates
  local pair package found available
  case "$family" in
    arch) command=(pacman -S --needed) ;;
    fedora) command=(dnf install) ;;
    debian) command=(apt-get install) ;;
    *) info "Install them with your package manager."; return 0 ;;
  esac
  for pair in "${missing_packages[@]}"; do
    IFS=/ read -ra candidates <<<"${pair%% *}"
    names+=("${candidates[@]}")
  done
  if ! command -v "${command[0]}" >/dev/null 2>&1; then
    info "${command[0]} not found. The packages are: ${names[*]}"
    return 0
  fi
  available=$'\n'$(in_repositories "${names[@]}")$'\n'
  for pair in "${missing_packages[@]}"; do
    found=""
    IFS=/ read -ra candidates <<<"${pair%% *}"
    for package in "${candidates[@]}"; do
      if [ -z "$found" ] && [[ $available == *$'\n'"$package"$'\n'* ]]; then found=$package; fi
    done
    if [ -n "$found" ]; then
      [[ " ${packages[*]} " == *" $found "* ]] || packages+=("$found")
    else
      info "Not in the enabled repositories: ${candidates[*]}"
      unpackaged+=("${pair#* }")
    fi
  done
  [ "${#packages[@]}" -gt 0 ] || return 0
  info "sudo ${command[*]} ${packages[*]}"
  if [ "$check_only" = 0 ] && confirm "Install these packages now?"; then
    run_root "${command[@]}" "${packages[@]}"
  fi
}

step "Checking dependencies ($family)"
check_dependencies
check_fonts
if [ "${#missing_packages[@]}" -gt 0 ]; then install_packages; fi
if [ "${#unpackaged[@]}" -gt 0 ]; then explain_unpackaged; fi

# Without these two there is no session at all, so nothing is touched.
quickshell_version() { quickshell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1; }
unusable=()
have niri || unusable+=("niri is missing")
if have quickshell; then
  version=$(quickshell_version || true)
  if [ -z "$version" ] || [ "$(printf '0.3\n%s\n' "$version" | sort -V | head -n 1)" != 0.3 ]; then
    unusable+=("quickshell is ${version:-of an unknown version}; Lucent needs 0.3.0 or later")
  fi
else
  unusable+=("quickshell is missing")
fi
for problem in "${unusable[@]}"; do
  warn "$problem"
  while IFS= read -r line; do info "$line"; done < <(where_to_get "${problem%% *}")
done

if [ "$check_only" = 1 ]; then
  if [ -r "$record/prefix" ]; then info "Lucent is installed in $(<"$record/prefix")."; fi
  [ "${#missing_build[@]}" -eq 0 ] && [ "${#missing_runtime[@]}" -eq 0 ] && [ "${#unusable[@]}" -eq 0 ] || exit 1
  info "Everything needed is present."
  exit 0
fi
if [ "${#unusable[@]}" -gt 0 ] && [ "$force" = 0 ]; then
  die "the Lucent session would not start, so nothing has been changed (--force installs it anyway)"
fi
for command in "${missing_build[@]}"; do have "$command" || die "$command is needed to install Lucent"; done
for command in "${missing_runtime[@]}"; do
  case "$command" in niri | quickshell) continue ;; esac
  have "$command" || warn "$command is still missing: Lucent will not work until it is installed"
done

# --- Site settings --------------------------------------------------------------

env_file="$prefix/share/lucent/lucent.env"
declare -A site=()
if [ -r "$env_file" ]; then
  while IFS='=' read -r key value; do
    [[ $key == LUCENT_* ]] || continue
    value=${value#\'} value=${value%\'}
    site[$key]=${value//"'\\''"/"'"}
  done <"$env_file"
fi
unset 'site[LUCENT_VERSION]'
keep() { [ -n "${site[$1]+set}" ] || site[$1]=$2; }

detect_keyboard() {
  local status="" layout="" variant=""
  status=$(localectl status 2>/dev/null || true)
  layout=$(sed -n 's/^ *X11 Layout: *//p' <<<"$status")
  variant=$(sed -n 's/^ *X11 Variant: *//p' <<<"$status")
  [[ $layout =~ ^[a-z,]+$ ]] || layout=us variant=""
  echo "$layout:$variant"
}
[ -n "$keyboard" ] || keyboard=${site[LUCENT_KEYBOARD_LAYOUT]+"${site[LUCENT_KEYBOARD_LAYOUT]}:${site[LUCENT_KEYBOARD_VARIANT]:-}"}
[ -n "$keyboard" ] || keyboard=$(detect_keyboard)
site[LUCENT_KEYBOARD_LAYOUT]=${keyboard%%:*}
site[LUCENT_KEYBOARD_VARIANT]=""
if [[ $keyboard == *:* ]]; then site[LUCENT_KEYBOARD_VARIANT]=${keyboard#*:}; fi

case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in es*) keep LUCENT_LANGUAGE es ;; *) keep LUCENT_LANGUAGE en ;; esac
if [ -n "$dolphin_glass" ]; then site[LUCENT_DOLPHIN_GLASS]=$dolphin_glass; else keep LUCENT_DOLPHIN_GLASS 0; fi
if [ -n "$clock_format" ]; then site[LUCENT_CLOCK_FORMAT]=$clock_format; else keep LUCENT_CLOCK_FORMAT auto; fi

# The first installed application of each kind, until Settings says otherwise.
application_dirs="$data_home:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:/var/lib/flatpak/exports/share"
desktop_file() {
  local dir
  while IFS= read -r -d : dir; do
    if [ -f "$dir/applications/$1.desktop" ]; then echo "$dir/applications/$1.desktop"; return 0; fi
  done <<<"$application_dirs:"
  return 1
}
detect_app() { # ROLE NAME IDS...
  local role=$1 name=$2 id file program
  shift 2
  [ -z "${site[LUCENT_DEFAULT_$role]:-}" ] || return 0
  for id in "$@"; do
    [ -n "$id" ] || continue
    file=$(desktop_file "$id") || continue
    program=$(sed -n 's/^Exec=//p' "$file" | head -n 1)
    program=${program%% *}
    program=$(type -P -- "${program//\"/}" || true)
    [ -n "$program" ] || continue
    site[LUCENT_DEFAULT_$role]=$id
    site[LUCENT_BIN_$role]=$program
    site[LUCENT_NAME_$role]=$name
    return 0
  done
  warn "no ${name,,} found: choose one later in Settings, Apps & Language"
}
preferred_browser=$(xdg-settings get default-web-browser 2>/dev/null || true)
detect_app TERMINAL Terminal foot Alacritty kitty com.mitchellh.ghostty org.wezfurlong.wezterm org.gnome.Ptyxis org.gnome.Console org.gnome.Terminal org.kde.konsole xfce4-terminal
detect_app FILES Files org.gnome.Nautilus org.kde.dolphin thunar nemo pcmanfm-qt
if [ "${site[LUCENT_DEFAULT_FILES]:-}" = org.kde.dolphin ]; then
  if [ "${site[LUCENT_DOLPHIN_GLASS]}" = 1 ]; then site[LUCENT_BIN_FILES]="$prefix/share/lucent/kvantum/lucent-dolphin"
  else site[LUCENT_BIN_FILES]=$(type -P dolphin || echo dolphin); fi
fi
detect_app EDITOR "Text Editor" org.gnome.TextEditor org.kde.kate org.kde.kwrite org.gnome.gedit org.xfce.mousepad
detect_app BROWSER "Web Browser" "${preferred_browser%.desktop}" firefox org.mozilla.firefox firefox_firefox firefox-esr chromium chromium-browser google-chrome brave-browser

# --- Build and copy -------------------------------------------------------------

step "Building"
stage=$(mktemp -d)
trap 'rm -rf -- "${stage:?}"' EXIT
for key in "${!site[@]}"; do printf "%s='%s'\n" "$key" "${site[$key]//"'"/"'\\''"}"; done | sort >"$stage/lucent.env"
bash "$src/tools/build.sh" --prefix "$prefix" --destdir "$stage/root" --env "$stage/lucent.env" core icons
(cd "$stage/root$prefix" && find . \( -type f -o -type l \) -printf '%P\n' | sort) >"$stage/manifest"
info "$(wc -l <"$stage/manifest") files"

step "Installing in $prefix"
manifest="$prefix/share/lucent/manifest"
if [ -r "$manifest" ]; then
  # Files of the previous version that no longer exist.
  while IFS= read -r file; do
    [[ $file == */* && $file != *..* ]] || continue
    in_prefix rm -f -- "${prefix:?}/$file"
  done < <(comm -23 "$manifest" "$stage/manifest")
fi
in_prefix mkdir -p "$prefix"
in_prefix cp -R --no-preserve=ownership "$stage/root$prefix/." "$prefix/"
in_prefix install -m 644 "$stage/manifest" "$manifest"

# --- The user's session ---------------------------------------------------------

step "Setting up your session"
run mkdir -p "$record" "$conf_dir" "$config_home/niri" "$config_home/systemd/user" "$config_home/autostart"
if [ "$dry_run" = 0 ]; then echo "$prefix" >"$record/prefix"; touch "$record/links"; fi

lucent_niri="$prefix/share/lucent/niri/config.kdl"
digest() { sha256sum <"$1" | cut -d ' ' -f 1; }
installed_digest=$(cat "$record/niri.sha256" 2>/dev/null || true)
if [ -e "$niri_config" ] || [ -L "$niri_config" ]; then
  if [ -z "$installed_digest" ]; then
    run mv -- "$niri_config" "$record/niri-config.kdl"
    info "Your Niri configuration is kept in $record/niri-config.kdl"
  elif [ "$(digest "$niri_config" 2>/dev/null || true)" != "$installed_digest" ]; then
    run mv --backup=numbered -- "$niri_config" "$niri_config.before-update"
    warn "you had edited $niri_config; your copy is $niri_config.before-update (use ~/.config/lucent/user.kdl instead)"
  fi
fi
run install -m 644 "$lucent_niri" "$niri_config"
if [ "$dry_run" = 0 ]; then digest "$niri_config" >"$record/niri.sha256"; fi

link() { # TARGET LINK: never replaces a file that is not ours
  if [ -e "$2" ] && [ ! -L "$2" ]; then warn "$2 already exists and is left alone"; return 0; fi
  run mkdir -p "$(dirname -- "$2")"
  run ln -sfn -- "$1" "$2"
  [ "$dry_run" = 1 ] || grep -qxF -- "$2" "$record/links" || echo "$2" >>"$record/links"
}
units="$prefix/share/systemd/user"
if [ -r "$record/links" ]; then
  # Links to units this version no longer has.
  while IFS= read -r path; do
    if [ -L "$path" ] && [ ! -e "$path" ]; then run rm -f -- "${path:?}"; fi
  done <"$record/links"
fi
for file in "$src"/systemd/user/*.in "$src"/systemd/user/*.timer; do
  unit=$(basename "$file" .in)
  link "$units/$unit" "$config_home/systemd/user/$unit"
  for target in $(sed -n 's/^WantedBy=//p' "$file"); do
    link "$units/$unit" "$config_home/systemd/user/$target.wants/$unit"
  done
done
link "$units/niri.service.d/lucent.conf" "$config_home/systemd/user/niri.service.d/lucent.conf"
for file in nm-applet blueman; do
  link "$prefix/share/lucent/config/autostart/$file.desktop" "$config_home/autostart/$file.desktop"
done

# Dolphin goes through the wrapper from the menu, the dock and "show in folder".
# Written, not linked, because each distribution has its own originals.
marker="Lucent's install.sh"
wrap_dolphin() {
  local wrapper="$prefix/share/lucent/kvantum/lucent-dolphin" name dir from to
  for name in applications/org.kde.dolphin.desktop dbus-1/services/org.kde.dolphin.FileManager1.service; do
    from="" to="$data_home/$name"
    while IFS= read -r -d : dir; do
      if [ -f "$dir/$name" ] && ! grep -qF "$marker" "$dir/$name"; then from="$dir/$name"; break; fi
    done <<<"$application_dirs:"
    if [ -z "$from" ]; then warn "$name not found: is Dolphin installed?"; continue; fi
    if [ "$from" = "$to" ]; then warn "$to is yours and is left alone"; continue; fi
    if [ "$dry_run" = 1 ]; then info "would write $to"; continue; fi
    mkdir -p "$(dirname -- "$to")"
    # Without SystemdService, D-Bus starts the wrapper itself.
    { echo "# Written by $marker"
      sed -E -e "s|^(Exec=)([^ ]*/)?dolphin|\1$wrapper|" -e '/^SystemdService=/d' "$from"; } >"$to"
    grep -qxF -- "$to" "$record/links" || echo "$to" >>"$record/links"
  done
}
if [ "${site[LUCENT_DOLPHIN_GLASS]}" = 1 ]; then
  wrap_dolphin
elif [ "$dolphin_glass" = 0 ]; then
  # Right away: the next Dolphin is not started through the wrapper any more.
  forget_dolphin_theme
  while IFS= read -r file; do
    if [[ $file == */org.kde.dolphin* ]] && grep -qsF "$marker" "$file"; then run rm -f -- "${file:?}"; fi
  done <"$record/links"
fi

# Only for a prefix nobody looks in. It reaches every session of this user, so
# nothing that changes how applications look belongs here: that is in Niri's
# own "environment" block.
environment="$config_home/environment.d/60-lucent.conf"
case "$prefix" in
  "$HOME/.local" | /usr | /usr/local)
    if grep -qs "$marker" "$environment"; then run rm -f -- "${environment:?}"; fi ;;
  *)
    if [ "$dry_run" = 0 ]; then
      mkdir -p "$config_home/environment.d"
      { echo "# Written by $marker"
        echo "XDG_DATA_DIRS=$prefix/share:\${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"; } >"$environment"
      grep -qxF -- "$environment" "$record/links" || echo "$environment" >>"$record/links"
    else
      info "would write $environment"
    fi ;;
esac

seed() { [ -e "$conf_dir/$1" ] || run bash -c 'printf "%s\n" "$1" >"$2"' _ "$2" "$conf_dir/$1"; }
seed palette clear-sky
seed bar capsule
# Settings of an older version move to their current names, and the pieces Niri
# includes exist before the first session.
run "$prefix/bin/lucent-migrate"
run env LUCENT_ONLY_STATE=1 "$prefix/bin/lucent-mode" apply

if user_systemd; then run systemctl --user daemon-reload; fi

if [ "$dry_run" = 0 ] && has_niri; then
  valid_niri_config "$niri_config" || die "Niri rejects the configuration; run: niri validate -c $niri_config"
  info "Niri accepts the configuration."
fi

# --- Login screen ---------------------------------------------------------------

install_sddm() {
  bash "$src/tools/build.sh" --prefix /usr --destdir "$stage/sddm" --env "$stage/lucent.env" sddm
  run_root rm -rf -- "${sddm_theme:?}"
  run_root mkdir -p "$(dirname -- "$sddm_theme")"
  run_root cp -R --no-preserve=ownership "$stage/sddm$sddm_theme" "$sddm_theme"
}
if [ "$with_sddm" = 1 ] && command -v sddm >/dev/null 2>&1; then
  if [ "$update" = 1 ] && [ -e "$sddm_theme/theme.conf" ]; then
    step "Updating the login screen"
    install_sddm
  elif confirm "Install the Lucent theme for the SDDM login screen? This needs root."; then
    install_sddm
    if confirm "Use it as the SDDM theme from now on?"; then
      printf '[Theme]\nCurrent=lucent\n' >"$stage/sddm.conf"
      run_root install -Dm 644 "$stage/sddm.conf" "$sddm_conf"
    fi
    if ! systemctl is-enabled -q sddm.service 2>/dev/null; then
      info "SDDM itself is not enabled; to do it: sudo systemctl enable sddm"
    fi
  fi
fi

step "Done"
if [ "$update" = 1 ]; then
  info "Log out and back in to use the new version."
else
  info "Log out and choose Niri on the login screen. Super+Shift+/ lists the shortcuts."
fi
