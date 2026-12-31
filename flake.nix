{
  description = "Helium browser for NixOS and Nix, updated by itself";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
          system: f nixpkgs.legacyPackages.${system}
        );
    in
    {
      packages = forAllSystems (pkgs: rec {
        helium = pkgs.callPackage ./package.nix { };
        default = helium;
      });
      overlays.default = final: _: { helium = final.callPackage ./package.nix { }; };
      checks = forAllSystems (pkgs: self.packages.${pkgs.stdenv.hostPlatform.system}.helium.tests);
      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);
    };
}
