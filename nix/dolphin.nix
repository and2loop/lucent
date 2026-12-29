# SPDX-License-Identifier: GPL-3.0-or-later
# Dolphin through kvantum/lucent-dolphin: AB glass inside Niri, plain anywhere else.
{ lib, pkgs }:

let
  dolphin = pkgs.kdePackages.dolphin;
  # Only the themes: the whole package would need this one to know its file manager.
  themes = import ./package.nix { inherit lib pkgs; parts = [ "kvantum" ]; pname = "lucent-kvantum"; };
  plugins = lib.makeSearchPath "lib/qt-6/plugins" [ pkgs.qt6Packages.qt6ct pkgs.kdePackages.qtstyleplugin-kvantum ];
  launcher = pkgs.writeShellScript "dolphin" ''
    export LUCENT_DOLPHIN=${dolphin}/bin/dolphin
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gnugrep pkgs.kdePackages.kconfig ]}''${PATH:+:$PATH}
    if [ "''${XDG_CURRENT_DESKTOP:-}" = niri ]; then
      export QT_PLUGIN_PATH="${plugins}''${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
    fi
    exec ${themes}/share/lucent/kvantum/lucent-dolphin "$@"
  '';
in
pkgs.symlinkJoin {
  name = "lucent-dolphin-${dolphin.version}";
  paths = [ dolphin ];
  # Both activation files name the program by its absolute path.
  postBuild = ''
    ln -sfn ${launcher} "$out/bin/dolphin"
    for file in share/dbus-1/services/org.kde.dolphin.FileManager1.service share/systemd/user/plasma-dolphin.service; do
      rm "$out/$file"
      substitute "${dolphin}/$file" "$out/$file" --replace-fail "${dolphin}/bin/dolphin" "$out/bin/dolphin"
    done
  '';
  passthru = { inherit themes; };
  meta = dolphin.meta // { mainProgram = "dolphin"; };
}
