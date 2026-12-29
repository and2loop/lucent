# SPDX-License-Identifier: GPL-3.0-or-later
# User side of Lucent. It only installs the package and links what the package
# already contains: units, Niri configuration and autostart entries.
{ config, lib, pkgs, osConfig ? { }, ... }:

let
  cfg = config.programs.lucent;
  package = import ../nix/package.nix {
    inherit lib pkgs;
    site = import ../nix/site.nix { inherit lib pkgs cfg; };
  };

  unitDir = ../systemd/user;
  units = map (lib.removeSuffix ".in")
    (lib.attrNames (lib.filterAttrs (_: type: type == "regular") (builtins.readDir unitDir)));
  # The targets of a unit's [Install] section, enabled below as systemctl would do.
  wantedBy = unit:
    let
      file = if builtins.pathExists (unitDir + "/${unit}.in") then "${unit}.in" else unit;
      line = lib.findFirst (lib.hasPrefix "WantedBy=") "" (lib.splitString "\n" (builtins.readFile (unitDir + "/${file}")));
    in
    lib.filter (target: target != "") (lib.splitString " " (lib.removePrefix "WantedBy=" line));
  linkUnit = unit: map
    (path: lib.nameValuePair "systemd/user/${path}" { source = "${package}/share/systemd/user/${unit}"; })
    ([ unit ] ++ map (target: "${target}.wants/${unit}") (wantedBy unit));
in
{
  options.programs.lucent = import ./options.nix {
    inherit lib pkgs;
    defaults = if osConfig ? services.lucent then osConfig.services.lucent else null;
  } // {
    package = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = package;
      defaultText = lib.literalMD "built from this configuration";
      description = "The Lucent package with this user's settings.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package pkgs.bibata-cursors pkgs.pavucontrol pkgs.xwayland-satellite ]
      ++ cfg.package.tools
      # Before any other copy of Dolphin, and with its D-Bus service.
      ++ lib.optional cfg.dolphinGlass.enable (lib.hiPrio (import ../nix/dolphin.nix { inherit lib pkgs; }))
      ++ map (a: a.package) (lib.attrValues cfg.defaultApps);

    xdg.configFile = lib.listToAttrs (lib.concatMap linkUnit units) // {
      "niri/config.kdl".source = "${package}/share/lucent/niri/config.kdl";
      "autostart/nm-applet.desktop".source = "${package}/share/lucent/config/autostart/nm-applet.desktop";
      "autostart/blueman.desktop".source = "${package}/share/lucent/config/autostart/blueman.desktop";
    };
    dconf.settings."org/blueman/general".plugin-list = [ "!StatusIcon" "!ShowConnected" ];

    # Seed the state files once; Settings owns them afterwards.
    home.activation.lucentState = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      dir="''${XDG_CONFIG_HOME:-$HOME/.config}/lucent"
      run mkdir -p "$dir"
      seed() { [ -e "$dir/$1" ] || run ${pkgs.runtimeShell} -c 'printf "%s\n" "$1" > "$2"' _ "$2" "$dir/$1"; }
      seed palette ${cfg.palette}
      seed bar ${cfg.barStyle}
      ${lib.optionalString (cfg.language != "auto") "seed lang ${cfg.language}"}
    '';
  };
}
