{
  description = "A collection of my personal Nix packages";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];

      forAllSystems = function: nixpkgs.lib.genAttrs supportedSystems (system: function {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
      });

    in {
      packages = forAllSystems ({ pkgs }: rec {
        termius = pkgs.callPackage ./termius/termius.nix { };
        libsigrok = pkgs.callPackage ./sigrok/libsigrok-fx3.nix { };
        libsigrok-upstream = pkgs.callPackage ./sigrok/libsigrok.nix { };
        libsigrok-fx3 = pkgs.callPackage ./sigrok/libsigrok-fx3.nix { };
        pulseview = pkgs.callPackage ./sigrok/pulseview.nix {
          qtsvg = pkgs.qt6Packages.qtsvg;
          qttools = pkgs.qt6Packages.qttools;
          wrapQtAppsHook = pkgs.qt6Packages.wrapQtAppsHook or pkgs.wrapQtAppsHook;
          libsigrok = libsigrok;
        };
        pulseview-fx3 = pkgs.callPackage ./sigrok/pulseview.nix {
          libsigrok = libsigrok-fx3;
          qtsvg = pkgs.qt6Packages.qtsvg;
          qttools = pkgs.qt6Packages.qttools;
          wrapQtAppsHook = pkgs.qt6Packages.wrapQtAppsHook or pkgs.wrapQtAppsHook;
        };
        # Example: firmware pinning helper (returns a function you can apply with args)
        fx3FirmwareFromGitHubExample = (pkgs.callPackage ./sigrok/fx3-firmware-from-github.nix { });
      });
    };
}
