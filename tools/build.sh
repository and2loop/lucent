#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build Lucent into a prefix. install.sh and the Nix package both run this, so
# every distribution gets the same files.
#
#   tools/build.sh --prefix DIR [--destdir DIR] [--env FILE] [core] [icons] [sddm] [kvantum]
#
# --prefix is where the files will live; --destdir is prepended when writing, to
# stage them. --env gives the site settings (LUCENT_* as KEY='value' lines).
# "kvantum" is only the Dolphin theme, which "core" also contains.
# Needs bash, coreutils, sed, python3 and qsb (Qt 6 Shader Tools).
set -euo pipefail

src=$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")
prefix="" destdir="" env_file="" parts=()
while [ $# -gt 0 ]; do
  case "$1" in
    --prefix) prefix=${2:?--prefix needs a directory}; shift 2 ;;
    --destdir) destdir=${2:?--destdir needs a directory}; shift 2 ;;
    --env) env_file=${2:?--env needs a file}; shift 2 ;;
    core | icons | sddm | kvantum) parts+=("$1"); shift ;;
    *) echo "build.sh: unknown argument $1" >&2; exit 2 ;;
  esac
done
[[ "$prefix" == /* ]] || { echo "build.sh: --prefix must be an absolute path" >&2; exit 2; }
[ "${#parts[@]}" -gt 0 ] || parts=(core icons sddm)

out="$destdir$prefix"
version=$(<"$src/VERSION")

# Site settings with their defaults.
LUCENT_KEYBOARD_LAYOUT=us LUCENT_KEYBOARD_VARIANT="" LUCENT_LANGUAGE=en LUCENT_PALETTE=clear-sky
LUCENT_CLOCK_FORMAT=auto LUCENT_AVATAR="" LUCENT_WALLPAPER_DAY="" LUCENT_WALLPAPER_NIGHT="" LUCENT_DOLPHIN_GLASS=0
if [ -n "$env_file" ]; then
  while IFS='=' read -r key value; do
    [[ $key =~ ^LUCENT_[A-Z_]+$ ]] || continue
    value=${value#\'}
    value=${value%\'}
    printf -v "$key" '%s' "${value//"'\\''"/"'"}"
  done <"$env_file"
fi

find_qsb() {
  local candidate
  for candidate in qsb /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt6/libexec/qsb \
    /usr/lib/x86_64-linux-gnu/qt6/bin/qsb /usr/lib/aarch64-linux-gnu/qt6/bin/qsb; do
    if command -v "$candidate" >/dev/null 2>&1; then
      echo "$candidate"
      return 0
    fi
  done
  echo "build.sh: qsb (Qt 6 Shader Tools) not found" >&2
  return 1
}

compile_shaders() { # SOURCE_DIR TARGET_DIR NAME...
  local from=$1 to=$2 name
  shift 2
  mkdir -p "$to"
  for name in "$@"; do
    "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$to/$name.frag.qsb" "$from/$name.frag"
  done
}

# Escape a value for the right side of a sed substitution that uses "|".
escape() { sed 's/[&|\\]/\\&/g' <<<"$1"; }

fill() { # TEMPLATE TARGET: replace the @PLACEHOLDERS@
  mkdir -p "$(dirname -- "$2")"
  sed -e "s|@BINDIR@|$(escape "$prefix/bin")|g" \
    -e "s|@SHAREDIR@|$(escape "$prefix/share/lucent")|g" \
    -e "s|@KEYBOARD_LAYOUT@|$(escape "$LUCENT_KEYBOARD_LAYOUT")|g" \
    -e "s|@KEYBOARD_VARIANT@|$(escape "$LUCENT_KEYBOARD_VARIANT")|g" "$1" >"$2"
}

# One niri "animations" block. Arguments: open and close, each either plain
# settings or "shader DURATION CURVE FILE".
animation_kdl() {
  local phase settings duration curve file
  echo "animations {"
  for phase in open close; do
    settings=$1
    shift
    echo "    window-$phase {"
    if [[ $settings == shader\ * ]]; then
      read -r _ duration curve file <<<"$settings"
      printf 'duration-ms %s\ncurve "%s"\ncustom-shader r#"\n' "$duration" "$curve"
      cat "$src/niri/animations/$file.glsl"
      echo '"#'
    else
      echo "$settings"
    fi
    echo "    }"
  done
  echo "}"
}

# Colour roles and the theme of Dolphin.
build_kvantum() {
  local share="$out/share/lucent" name
  mkdir -p "$share/palette" "$share/kvantum"
  install -m 644 "$src/palette/lucent_color.py" "$share/palette/"
  install -m 755 "$src"/palette/{extract_palette,desktop_accents}.py "$share/palette/"
  install -m 755 "$src"/kvantum/{generate_kvantum.py,lucent-dolphin} "$share/kvantum/"
  install -m 644 "$src/kvantum/niri-dolphin.kdl" "$share/kvantum/"
  python3 -IB "$src/kvantum/generate_kvantum.py" "$share/kvantum/themes"
}

build_core() {
  local share="$out/share/lucent" file name
  mkdir -p "$out/bin" "$share/lib" "$share/shell" "$share/effects" "$share/niri/animations" \
    "$share/wallpapers" "$share/config" "$share/swaylock" "$share/wlogout/icons" \
    "$out/share/systemd/user" "$out/share/applications"

  install -m 755 "$src"/bin/lucent-* "$out/bin/"
  install -m 644 "$src"/lib/* "$share/lib/"
  if [ -n "$env_file" ]; then install -m 644 "$env_file" "$share/lucent.env"; else : >"$share/lucent.env"; fi
  grep -q '^LUCENT_VERSION=' "$share/lucent.env" || echo "LUCENT_VERSION='$version'" >>"$share/lucent.env"

  install -m 644 "$src"/shell/*.qml "$share/shell/"
  install -m 644 "$src"/shell/effects/*.qml "$share/effects/"
  for file in "$src"/shell/shaders/*.frag; do
    compile_shaders "$src/shell/shaders" "$share/shell/shaders" "$(basename "$file" .frag)"
  done
  compile_shaders "$src/shell/effects" "$share/effects" screen horizon gray

  install -m 644 "$src"/assets/wallpapers/*.jpg "$share/wallpapers/"
  install -m 644 "$src/assets/emojis.json" "$share/emojis.json"
  python3 -I "$src/tools/sounds.py" "$share/sounds" >/dev/null
  build_kvantum
  python3 -IB "$src/palette/desktop_accents.py" "$share/borders"
  install -m 755 "$src/wlogout/generate_wlogout.py" "$share/wlogout/"
  install -m 644 "$src"/wlogout/icons/*.svg "$share/wlogout/icons/"
  python3 -I "$src/tools/swaylock.py" "$src/shell/Theme.qml" "$share/swaylock" "Source Sans 3" \
    "${LUCENT_WALLPAPER_DAY:-$prefix/share/lucent/wallpapers/day.jpg}" \
    "${LUCENT_WALLPAPER_NIGHT:-$prefix/share/lucent/wallpapers/valencia-night.jpg}"

  animation_kdl "shader 180 ease-out-cubic open" "shader 150 ease-out-quad close" >"$share/niri/animations/subtle.kdl"
  animation_kdl "shader 150 ease-out-quad dissolve-open" "shader 150 ease-out-quad dissolve-close" >"$share/niri/animations/still.kdl"
  animation_kdl $'duration-ms 150\ncurve "ease-out-expo"' $'duration-ms 150\ncurve "ease-out-quad"' >"$share/niri/animations/stock.kdl"
  animation_kdl off off >"$share/niri/animations/none.kdl"
  fill "$src/niri/config.kdl.in" "$share/niri/config.kdl"
  if [ "$LUCENT_DOLPHIN_GLASS" = 1 ]; then
    # Before user.kdl, which has the last word.
    sed -i "/^\/\/ Your own settings/i include \"$prefix/share/lucent/kvantum/niri-dolphin.kdl\"\n" "$share/niri/config.kdl"
  fi

  fill "$src/config/fuzzel.ini.in" "$share/config/fuzzel.ini"
  cp -R "$src/config/autostart" "$share/config/autostart"
  for file in "$src"/config/applications/*.in; do
    fill "$file" "$out/share/applications/$(basename "$file" .in)"
  done

  while IFS= read -r name; do
    if [[ $name == *.in ]]; then
      fill "$src/systemd/user/$name" "$out/share/systemd/user/${name%.in}"
    else
      install -Dm 644 "$src/systemd/user/$name" "$out/share/systemd/user/$name"
    fi
  done < <(cd "$src/systemd/user" && find . -type f -printf '%P\n')
}

build_icons() {
  python3 -I "$src/tools/icons.py" "$src/icons/png" "$out/share/icons"
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -f -t "$out/share/icons/Lucent3D" || true
    gtk-update-icon-cache -q -f -t "$out/share/icons/Lucent3D-dark" || true
  fi
}

# Login theme: the shell's own glass, relief, avatar and shaders. Its pictures are
# copied, because the greeter cannot read the user's home.
build_sddm() {
  local theme="$out/share/sddm/themes/lucent" name
  mkdir -p "$theme/shaders" "$theme/pictures"
  install -m 644 "$src"/sddm/{Main.qml,IcoSession.qml,metadata.desktop} "$theme/"
  for name in Glass Relief DefaultAvatar ClockVeil; do install -m 644 "$src/shell/$name.qml" "$theme/"; done
  local day="${LUCENT_WALLPAPER_DAY:-$src/assets/wallpapers/day.jpg}"
  local night="${LUCENT_WALLPAPER_NIGHT:-$src/assets/wallpapers/valencia-night.jpg}"
  local -a colours=("$LUCENT_PALETTE")
  if [ "$LUCENT_PALETTE" = wallpaper ]; then
    python3 -IB "$src/palette/extract_palette.py" "$day" day --json >"$theme/day.json"
    python3 -IB "$src/palette/extract_palette.py" "$night" night --json >"$theme/night.json"
    colours+=("$theme/day.json" "$theme/night.json")
  fi
  python3 -I "$src/tools/sddm-theme.py" "$src/shell/Theme.qml" "$theme/Theme.qml" "${colours[@]}"
  rm -f -- "$theme/day.json" "$theme/night.json"
  printf '%s\n' 'singleton Theme 1.0 Theme.qml' 'Glass 1.0 Glass.qml' 'Relief 1.0 Relief.qml' \
    'DefaultAvatar 1.0 DefaultAvatar.qml' 'ClockVeil 1.0 ClockVeil.qml' 'IcoSession 1.0 IcoSession.qml' >"$theme/qmldir"
  compile_shaders "$src/shell/shaders" "$theme/shaders" glass shadowTint
  compile_shaders "$src/shell/shaders" "$theme" steam

  install -m 644 "$day" "$theme/pictures/day.jpg"
  install -m 644 "$night" "$theme/pictures/night.jpg"
  if [ -n "$LUCENT_AVATAR" ]; then install -m 644 "$LUCENT_AVATAR" "$theme/pictures/avatar"; fi
  local pictures="$prefix/share/sddm/themes/lucent/pictures"
  sed -e "s|^dayWallpaper=.*|dayWallpaper=$(escape "$pictures/day.jpg")|" \
    -e "s|^nightWallpaper=.*|nightWallpaper=$(escape "$pictures/night.jpg")|" \
    -e "s|^avatarFallback=.*|avatarFallback=$(escape "${LUCENT_AVATAR:+$pictures/avatar}")|" \
    -e "s|^language=.*|language=$(escape "$LUCENT_LANGUAGE")|" \
    -e "s|^clockFormat=.*|clockFormat=$(escape "$LUCENT_CLOCK_FORMAT")|" \
    "$src/sddm/theme.conf" >"$theme/theme.conf"
}

case " ${parts[*]} " in *" core "* | *" sddm "*) qsb=$(find_qsb) ;; esac
for part in "${parts[@]}"; do "build_$part"; done
