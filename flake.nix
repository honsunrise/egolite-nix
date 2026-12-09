{
  description = "ego lite for macOS, packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      lib = nixpkgs.lib;
    in
    {
      packages = lib.genAttrs [ "aarch64-darwin" ] (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          ego-lite = pkgs.callPackage ./package.nix {
            pin = import ./pin.nix;
          };
        in
        {
          inherit ego-lite;
          default = ego-lite;
        }
      );

      checks = self.packages;
    };
}
