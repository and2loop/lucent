# SPDX-License-Identifier: GPL-3.0-or-later
# Shared by install.sh and uninstall.sh.
# shellcheck shell=bash

config_home=${XDG_CONFIG_HOME:-$HOME/.config}
state_home=${XDG_STATE_HOME:-$HOME/.local/state}
data_home=${XDG_DATA_HOME:-$HOME/.local/share}
conf_dir="$config_home/lucent"
# What the installer changed, so it can be undone.
record="$state_home/lucent/install"
niri_config="$config_home/niri/config.kdl"
sddm_theme=/usr/share/sddm/themes/lucent
sddm_conf=/etc/sddm.conf.d/50-lucent.conf
dry_run=0

if [ -t 1 ]; then bold=$'\e[1m' plain=$'\e[0m' yellow=$'\e[33m' red=$'\e[31m'; else bold="" plain="" yellow="" red=""; fi
step() { printf '%s==>%s %s\n' "$bold" "$plain" "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '%swarning:%s %s\n' "$yellow" "$plain" "$*" >&2; }
die() { printf '%serror:%s %s\n' "$red" "$plain" "$*" >&2; exit 1; }

# Every change goes through here, so --dry-run shows exactly what would happen.
run() {
  if [ "$dry_run" = 1 ]; then
    printf '    would run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

# Same, with sudo unless already root.
run_root() {
  if [ "$(id -u)" = 0 ]; then run "$@"
  elif command -v sudo >/dev/null 2>&1; then run sudo "$@"
  elif command -v doas >/dev/null 2>&1; then run doas "$@"
  else die "root is needed for: $*"; fi
}

# Without a terminal nobody can agree, so the answer is no.
confirm() {
  local answer
  [ "$dry_run" = 0 ] || { info "would ask: $1"; return 1; }
  [ -t 0 ] || return 1
  read -r -p "$1 [y/N] " answer
  [[ $answer == [yY]* ]]
}

# Can this user write to a directory that may not exist yet?
writable() {
  local dir=$1
  while [ ! -e "$dir" ]; do dir=$(dirname -- "$dir"); done
  [ -w "$dir" ]
}

in_prefix() { if writable "$prefix"; then run "$@"; else run_root "$@"; fi; }

user_systemd() { [ -n "${XDG_RUNTIME_DIR:-}" ] && systemctl --user show-environment >/dev/null 2>&1; }

has_niri() { command -v niri >/dev/null 2>&1; }
valid_niri_config() { niri validate -c "$1" >/dev/null 2>&1; }

# Give Dolphin and Qt applications their own look back and drop Lucent's themes.
# The scripts of this copy are used, which know at least as much as the installed.
forget_dolphin_theme() {
  local path
  run env XDG_CURRENT_DESKTOP=none LUCENT_DOLPHIN=true bash "$src/kvantum/lucent-dolphin" ||
    warn "could not restore the look of Dolphin"
  for path in "$config_home"/Kvantum/LucentAB-* "$data_home"/color-schemes/LucentAB-*.colors; do
    if [ -e "$path" ] && [ ! -L "$path" ]; then run rm -rf -- "${path:?}"; fi
  done
  remove_empty "$config_home/Kvantum" "$data_home/color-schemes" "$data_home/applications" \
    "$data_home/dbus-1/services" "$data_home/dbus-1"
}

remove_empty() { # DIRECTORIES
  local dir
  for dir in "$@"; do
    if [ -d "$dir" ] && [ ! -L "$dir" ] && [ -z "$(ls -A -- "$dir")" ]; then run rmdir -- "$dir"; fi
  done
}
