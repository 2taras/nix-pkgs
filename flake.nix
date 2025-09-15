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
      packages = forAllSystems ({ pkgs }: {
        termius = pkgs.callPackage ./termius/termius.nix { };
        libsigrok = pkgs.callPackage ./sigrok/libsigrok.nix { };
        libsigrok-fx3 = pkgs.callPackage ./sigrok/libsigrok-fx3.nix { };
        pulseview = pkgs.callPackage ./sigrok/pulseview.nix { };
      });
    };
}
