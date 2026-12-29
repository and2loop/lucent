# SPDX-License-Identifier: GPL-3.0-or-later
{
  description = "Lucent: a glass desktop for Linux built on Niri and Quickshell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      example = self.nixosConfigurations.example.config;
      inherit (nixpkgs) lib;
      demo = example.home-manager.users.demo;
      # Thin wrapper over tools/build.sh, the build every distribution uses.
      build = args: import ./nix/package.nix ({ inherit lib pkgs; } // args);
    in
    {
      nixosModules = rec {
        lucent = ./modules/nixos.nix;
        default = lucent;
      };
      homeManagerModules = rec {
        lucent = ./modules/home-manager.nix;
        default = lucent;
      };

      packages.${system} = rec {
        lucent-shell = demo.programs.lucent.package; # built with the example host's settings
        lucent-icons = build { parts = [ "icons" ]; pname = "lucent-icons"; };
        lucent-sddm = build { parts = [ "sddm" ]; pname = "lucent-sddm"; };
        demo-vm = example.system.build.vm; # the example host in QEMU
        default = lucent-shell;
      };

      nixosConfigurations.example = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          self.nixosModules.default
          home-manager.nixosModules.home-manager
          { home-manager.sharedModules = [ self.homeManagerModules.default ]; }
          ./hosts/example/configuration.nix
        ];
      };

      checks.${system} = import ./checks {
        inherit pkgs;
        source = self;
        package = self.packages.${system}.lucent-shell;
        sddm = self.packages.${system}.lucent-sddm;
        activation = demo.home.activation.lucentState.data;
        # The example host with the options it leaves off.
        full = (self.nixosConfigurations.example.extendModules {
          modules = [
            ({ pkgs, ... }: {
              services.lucent = {
                palette = "wallpaper";
                dolphinGlass.enable = true;
                defaultApps.files = { package = pkgs.kdePackages.dolphin; desktopId = "org.kde.dolphin"; };
              };
            })
          ];
        }).config;
      };
    };
}
