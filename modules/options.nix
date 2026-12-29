# SPDX-License-Identifier: GPL-3.0-or-later
# Options shared by the NixOS module (services.lucent) and Home Manager (programs.lucent).
{ lib, pkgs, defaults ? null }:

let
  inherit (lib) mkOption types literalExpression;
  # Home Manager inherits the system value when the NixOS module is in use.
  from = name: fallback: if defaults == null then fallback else defaults.${name};

  app = label: fallback: mkOption {
    description = "Default ${label}.";
    default = { };
    type = types.submodule {
      options = {
        package = mkOption { type = types.package; default = fallback.package; description = "Package providing the ${label}."; };
        desktopId = mkOption { type = types.str; default = fallback.desktopId; description = "Desktop file id and Wayland app id."; };
        name = mkOption { type = types.str; default = fallback.name; description = "Name shown in the dock and start menu."; };
      };
    };
  };
in
{
  enable = lib.mkEnableOption "the Lucent desktop (Niri and Quickshell)";
  language = mkOption {
    type = types.enum [ "auto" "en" "es" ];
    default = from "language" "auto";
    description = "Interface language. \"auto\" follows the system locale and falls back to English.";
  };
  palette = mkOption {
    type = types.enum [ "clear-sky" "lagoon" "meadow" "aurora" "nebula" "wallpaper" ];
    default = from "palette" "clear-sky";
    description = "Initial colour palette. \"wallpaper\" takes the colours from the current wallpaper.";
  };
  barStyle = mkOption {
    type = types.enum [ "capsule" "edge" "straight" ];
    default = from "barStyle" "capsule";
    description = "Initial top bar shape.";
  };
  clockFormat = mkOption {
    type = types.enum [ "auto" "12h" "24h" ];
    default = from "clockFormat" "auto";
    description = "Clock of the login screen. \"auto\" follows the system locale.";
  };
  keyboardLayout = mkOption { type = types.str; default = from "keyboardLayout" "us"; description = "XKB layout."; };
  keyboardVariant = mkOption { type = types.str; default = from "keyboardVariant" ""; description = "XKB variant."; };
  wallpaper = mkOption {
    type = types.nullOr types.path;
    default = from "wallpaper" null;
    description = "Single wallpaper for day and night. null uses the bundled pair.";
  };
  avatarPath = mkOption {
    type = types.nullOr types.path;
    default = from "avatarPath" null;
    description = "User picture. null draws the built-in glass avatar.";
  };
  dolphinGlass.enable = mkOption {
    type = types.bool;
    default = if defaults == null then false else defaults.dolphinGlass.enable;
    description = ''
      Install Dolphin with the AB glass Kvantum theme, used only inside Niri; every
      other application and desktop keeps its own style. To open folders with it,
      also set `defaultApps.files` to Dolphin (`desktopId = "org.kde.dolphin"`).
    '';
  };
  defaultApps = {
    terminal = app "terminal" (from "defaultApps" { terminal = { package = pkgs.foot; desktopId = "foot"; name = "Terminal"; }; }).terminal;
    files = app "file manager" (from "defaultApps" { files = { package = pkgs.nautilus; desktopId = "org.gnome.Nautilus"; name = "Files"; }; }).files;
    editor = app "text editor" (from "defaultApps" { editor = { package = pkgs.gnome-text-editor; desktopId = "org.gnome.TextEditor"; name = "Text Editor"; }; }).editor;
    browser = app "web browser" (from "defaultApps" { browser = { package = pkgs.firefox; desktopId = "firefox"; name = "Firefox"; }; }).browser;
  };
}
