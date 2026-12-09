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
          # The vendor bundle is unfree; allow exactly this package so the
          # repository evaluates and builds on its own.
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg: lib.getName pkg == "ego-lite";
          };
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
