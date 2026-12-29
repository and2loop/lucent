# SPDX-License-Identifier: GPL-3.0-or-later
# Lucent for Nix: the same tools/build.sh every distribution uses, plus the tools'
# store paths. Nothing is implemented here.
{ lib, pkgs, site ? { }, parts ? [ "core" "icons" ], pname ? "lucent" }:

let
  root = ../.;
  # Only what the build reads, so editing the documentation does not rebuild it.
  source = lib.fileset.toSource {
    inherit root;
    fileset = lib.fileset.unions (map (name: root + "/${name}") [
      "VERSION" "assets" "bin" "config" "icons" "kvantum" "lib" "niri" "palette" "sddm" "shell" "systemd" "tools" "wlogout"
    ]);
  };
  tools = with pkgs; [
    niri quickshell swaybg swaylock swayidle wlsunset fuzzel wlogout wl-clipboard wl-mirror cliphist
    grim slurp satty libnotify brightnessctl playerctl udiskie jq fd curl dconf
    (callPackage ./wf-recorder.nix { })
    (tesseract.override { enableLanguages = [ "eng" "spa" ]; })
    ffmpeg-headless pipewire wireplumber pulseaudio networkmanager networkmanagerapplet bluez blueman
    power-profiles-daemon systemd dbus glib gtk3 xdg-utils
    coreutils findutils diffutils gnugrep gnused gawk procps util-linux getent
    pciutils libxkbcommon xdg-user-dirs
    (lib.lowPrio bashInteractive) # sh; never in place of the user's own
  ];
  # Pillow reads every picture format, and big ones quickly.
  python = pkgs.python3.withPackages (ps: [ ps.pillow ]);
  environment = site // { LUCENT_TOOLS_PATH = lib.makeBinPath tools; };
  siteFile = pkgs.writeText "lucent.env" (lib.concatStrings
    (lib.mapAttrsToList (name: value: "${name}='${lib.replaceStrings [ "'" ] [ "'\\''" ] value}'\n") environment));
in
pkgs.runCommandLocal "${pname}-${lib.trim (builtins.readFile ../VERSION)}"
{
  inherit pname;
  nativeBuildInputs = [ python pkgs.qt6.qtshadertools pkgs.gtk3 ];
  buildInputs = [ python pkgs.bash pkgs.coreutils ]; # for patchShebangs
  passthru = { inherit tools; };
  meta = {
    description = "Glass desktop shell for Niri, built on Quickshell";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
} ''
  bash ${source}/tools/build.sh --prefix "$out" --env ${siteFile} ${toString parts}
  if [ -d "$out/share/lucent/palette" ]; then
    patchShebangs "$out"/share/lucent/{palette,kvantum}
  fi
  if [ -d "$out/bin" ]; then
    patchShebangs "$out/share/lucent/wlogout"
    patchShebangs "$out/bin"
    # The one tool needed before the scripts have set their PATH.
    sed -i 's|^self=$(readlink |self=$(${pkgs.coreutils}/bin/readlink |' "$out"/bin/*
  fi
''
