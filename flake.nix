{
  description = "hypr-kdeconnect-nix — KDE Connect remote input bridge for Hyprland / Wayland";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    
    # The actual source of the bridge
    hypr-kdeconnect-src = {
      url = "github:gfhdhytghd/hypr-kdeconnect-fix/ea55f66c8238235983d60d381bf2abe1fed50043";
      flake = false;
    };
  };

  outputs = inputs @ { flake-parts, nixpkgs, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" ];

      perSystem = { pkgs, system, ... }: {
        packages.default = pkgs.callPackage ./package.nix { 
          src = inputs.hypr-kdeconnect-src;
        };

        devShells.default = pkgs.mkShell {
          inputsFrom = [ (pkgs.callPackage ./package.nix { src = inputs.hypr-kdeconnect-src; }) ];
        };
      };

      flake = {
        nixosModules.default = import ./module.nix inputs.self;
        nixosModules.hypr-kdeconnect-fix = inputs.self.nixosModules.default;

        homeManagerModules.default = import ./hm-module.nix inputs.self;
        homeManagerModules.hypr-kdeconnect-fix = inputs.self.homeManagerModules.default;
      };
    };
}
