# SPDX-License-Identifier: GPL-3.0-or-later
# The module options as the LUCENT_* site settings the portable core reads.
{ lib, pkgs, cfg, language ? cfg.language }:

let
  dolphin = import ./dolphin.nix { inherit lib pkgs; };
  app = role: name:
    let chosen = cfg.defaultApps.${name}; in {
      "LUCENT_BIN_${role}" = lib.getExe
        (if cfg.dolphinGlass.enable && chosen.desktopId == "org.kde.dolphin" then dolphin else chosen.package);
      "LUCENT_DEFAULT_${role}" = chosen.desktopId;
      "LUCENT_NAME_${role}" = chosen.name;
    };
in
{
  LUCENT_KEYBOARD_LAYOUT = cfg.keyboardLayout;
  LUCENT_KEYBOARD_VARIANT = cfg.keyboardVariant;
  LUCENT_PALETTE = cfg.palette;
  LUCENT_LANGUAGE = language;
  LUCENT_CLOCK_FORMAT = cfg.clockFormat;
  LUCENT_DOLPHIN_GLASS = if cfg.dolphinGlass.enable then "1" else "0";
  LUCENT_PAM_SERVICE = "lucent-lockscreen";
  LUCENT_POLKIT_AGENT = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
}
// app "TERMINAL" "terminal" // app "FILES" "files" // app "EDITOR" "editor" // app "BROWSER" "browser"
// lib.optionalAttrs (cfg.wallpaper != null) {
  LUCENT_WALLPAPER_DAY = "${cfg.wallpaper}";
  LUCENT_WALLPAPER_NIGHT = "${cfg.wallpaper}";
}
// lib.optionalAttrs (cfg.avatarPath != null) { LUCENT_AVATAR = "${cfg.avatarPath}"; }
