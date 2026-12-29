# SPDX-License-Identifier: GPL-3.0-or-later
# System side of Lucent: compositor, login screen and the services the shell talks to.
{ config, lib, pkgs, ... }:

let
  cfg = config.services.lucent;
  language =
    if cfg.language != "auto" then cfg.language
    else if lib.hasPrefix "es" config.i18n.defaultLocale then "es"
    else "en";
  site = import ../nix/site.nix { inherit lib pkgs cfg language; };
  package = import ../nix/package.nix { inherit lib pkgs site; };
  sddmTheme = import ../nix/package.nix { inherit lib pkgs site; parts = [ "sddm" ]; pname = "lucent-sddm"; };
in
{
  options.services.lucent = import ./options.nix { inherit lib pkgs; };

  config = lib.mkIf cfg.enable {
    programs.niri.enable = true;

    services.displayManager.defaultSession = lib.mkDefault "niri";
    services.displayManager.sddm = {
      enable = lib.mkDefault true;
      package = lib.mkDefault pkgs.kdePackages.sddm; # the Qt 6 greeter
      wayland.enable = lib.mkDefault true;
      theme = lib.mkDefault "lucent";
      extraPackages = [ pkgs.qt6.qtdeclarative ];
      settings.Theme = {
        CursorTheme = lib.mkDefault "Bibata-Modern-Ice";
        CursorSize = lib.mkDefault 24;
      };
    };
    services.xserver.xkb = {
      layout = lib.mkDefault cfg.keyboardLayout;
      variant = lib.mkDefault cfg.keyboardVariant;
    };

    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.upower.enable = lib.mkDefault true;
    services.udisks2.enable = lib.mkDefault true;
    services.gvfs.enable = lib.mkDefault true;
    services.gnome.gnome-keyring.enable = lib.mkDefault true;
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
    };
    security.rtkit.enable = lib.mkDefault true;
    security.polkit.enable = true;
    hardware.bluetooth.enable = lib.mkDefault true;
    networking.networkmanager.enable = lib.mkDefault true;

    xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    xdg.portal.config.niri = {
      "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
      "org.freedesktop.impl.portal.Settings" = [ "gtk" "gnome" ];
    };

    # Without its PAM service a locker never accepts the password.
    security.pam.services.swaylock = { };
    security.pam.services.lucent-lockscreen = { };

    fonts.packages = with pkgs; [ source-sans jetbrains-mono nerd-fonts.symbols-only ];

    environment.systemPackages = [
      sddmTheme
      pkgs.bibata-cursors
      pkgs.adwaita-icon-theme
      # Full-colour fallback for the names Lucent3D and Adwaita do not cover.
      pkgs.kdePackages.breeze-icons
      pkgs.swaylock
    ] ++ lib.optional cfg.dolphinGlass.enable (lib.hiPrio (import ../nix/dolphin.nix { inherit lib pkgs; }))
    ++ map (a: a.package) (lib.attrValues cfg.defaultApps);

    # Set aside broken include files before Niri starts; it only tolerates missing ones.
    systemd.user.services.niri.serviceConfig.ExecStartPre = "-${package}/bin/lucent-session guard";
  };
}
