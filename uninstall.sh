#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Remove Lucent and put back the Niri configuration there was before.
set -euo pipefail

src=$(dirname -- "$(readlink -f -- "$0")")
# shellcheck source=tools/install-common.sh
. "$src/tools/install-common.sh"

usage() {
  cat <<'HELP'
Usage: ./uninstall.sh [options]

  --dry-run      Show every step without doing it
  --prefix DIR   Where Lucent is (default: where install.sh put it)
  --purge        Also delete your Lucent settings in ~/.config/lucent
  --help         This text
HELP
}

prefix="" purge=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry_run=1 ;;
    --purge) purge=1 ;;
    --prefix) prefix=${2:?--prefix needs a directory}; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "unknown option $1" ;;
  esac
  shift
done
if [ -z "$prefix" ]; then
  [ -r "$record/prefix" ] || die "Lucent was not installed with install.sh; use --prefix"
  prefix=$(<"$record/prefix")
fi
[[ $prefix == /* ]] || prefix=$PWD/$prefix
prefix=${prefix%/}
manifest="$prefix/share/lucent/manifest"
[ -r "$manifest" ] || die "no Lucent installation in $prefix"

# First, because it can fail. The look is the one there was when Niri started,
# unless the end of the session has already given it back.
step "Restoring the look of GTK and Qt applications"
run env LUCENT_SHARE_DIR="$src" bash "$src/bin/lucent-session-restore" ||
  die "nothing has been removed; run this again from a desktop session, where dconf answers"
forget_dolphin_theme

step "Removing the session set-up"
if [ -r "$record/links" ]; then
  while IFS= read -r path; do
    # Anything replaced since then belongs to someone else.
    if [ -L "$path" ] && [[ $(readlink -- "$path") == "$prefix"/* ]]; then run rm -f -- "${path:?}"
    elif [ -f "$path" ] && grep -qs "Lucent's install.sh" "$path"; then run rm -f -- "${path:?}"; fi
  done <"$record/links"
fi
remove_empty "$config_home"/systemd/user/*.wants "$config_home/systemd/user/niri.service.d" "$config_home/systemd/user" \
  "$config_home/systemd" "$config_home/autostart" "$config_home/environment.d"
if user_systemd; then
  run systemctl --user daemon-reload
fi

step "Restoring your Niri configuration"
if [ -e "$niri_config" ]; then
  if [ "$(sha256sum <"$niri_config" | cut -d ' ' -f 1)" = "$(cat "$record/niri.sha256" 2>/dev/null || true)" ]; then
    run rm -f -- "${niri_config:?}"
  else
    run mv --backup=numbered -- "$niri_config" "$niri_config.lucent"
    info "The edited one is kept as $niri_config.lucent"
  fi
fi
if [ -e "$record/niri-config.kdl" ] || [ -L "$record/niri-config.kdl" ]; then
  run mv -- "$record/niri-config.kdl" "$niri_config"
  if [ "$dry_run" = 0 ] && has_niri && ! valid_niri_config "$niri_config"; then
    warn "your former configuration is back, but this Niri does not accept it: niri validate -c $niri_config"
  fi
else
  info "There was none; Niri writes its default at the next start."
  remove_empty "$config_home/niri"
fi

step "Removing the files in $prefix"
if [ "$dry_run" = 1 ]; then
  info "would remove $(wc -l <"$manifest") files"
else
  remove=(rm -f --)
  writable "$prefix/share/lucent" || remove=(sudo rm -f --)
  list=$(mktemp)
  trap 'rm -f -- "${list:?}"' EXIT
  grep -v '\.\.' "$manifest" | sed '/^$/d' >"$list"
  (cd "$prefix" && tr '\n' '\0' <"$list" | xargs -0 -r "${remove[@]}")
fi
in_prefix rm -f -- "${prefix:?}/share/icons/Lucent3D/icon-theme.cache" "${prefix:?}/share/icons/Lucent3D-dark/icon-theme.cache" "${manifest:?}"
in_prefix rm -rf -- "${prefix:?}/share/lucent/lib/__pycache__"
# Generated from the wallpaper.
for dir in "$data_home"/lucent/kvantum/LucentAB-wallpaper-*; do
  [ ! -e "$dir" ] || run rm -rf -- "${dir:?}"
done
run rm -rf -- "${XDG_CACHE_HOME:-${HOME:?}/.cache}/lucent/palette"
if [ -d "$data_home/lucent" ]; then run find "$data_home/lucent" -depth -type d -empty -delete; fi
for dir in share/lucent share/icons/Lucent3D share/icons/Lucent3D-dark share/systemd/user/niri.service.d; do
  [ ! -d "$prefix/$dir" ] || in_prefix find "$prefix/$dir" -depth -type d -empty -delete
done

if [ -e "$sddm_theme/theme.conf" ] && confirm "Remove the SDDM theme too?"; then
  run_root rm -rf -- "${sddm_theme:?}"
  if grep -qs '^Current=lucent' "$sddm_conf"; then run_root rm -f -- "${sddm_conf:?}"; fi
fi

if [ "$purge" = 1 ]; then
  run rm -rf -- "${conf_dir:?}"
  run rm -rf -- "${state_home:?}/lucent"
else
  run rm -rf -- "${record:?}" "${state_home:?}/lucent/.appearance.lock"
  remove_empty "$state_home/lucent"
  info "Your settings stay in $conf_dir (--purge deletes them)."
fi
step "Done"
info "Log out to finish."
