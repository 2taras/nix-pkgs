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
        libsigrok = pkgs.callPackage ./sigrok/libsigrok.nix { };
        # libsigrok-upstream and libsigrok-fx3 removed; libsigrok now points to FX3 variant
        pulseview = pkgs.callPackage ./sigrok/pulseview.nix {
          qtsvg = pkgs.qt6Packages.qtsvg;
          qttools = pkgs.qt6Packages.qttools;
          wrapQtAppsHook = pkgs.qt6Packages.wrapQtAppsHook or pkgs.wrapQtAppsHook;
          libsigrok = libsigrok;
        };
        # pulseview-fx3 removed; pulseview uses the default libsigrok (FX3)
        # removed helper output (was not a derivation)
      });
    };
}
