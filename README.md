# egolite-nix

The **ego lite** macOS app packaged as a Nix flake.

```nix
inputs.egolite.url = "github:honsunrise/egolite-nix";
inputs.egolite.inputs.nixpkgs.follows = "nixpkgs-darwin";

# packages.aarch64-darwin.default  → $out/Applications/ego lite.app
```

The browser is proprietary (the MIT license in `citrolabs/ego-lite` covers the
companion skill, not this binary), so the package installs the signed vendor
bundle unchanged. `platforms` is `aarch64-darwin` only.

## Why the pin is maintained here

The vendor publishes a single DMG URL and replaces the file in place, with no
immutable per-build URL. CloudFront edges can also answer with an older object
than the CDN metadata describes, so a pin taken from any one fetch is not
reliable. `scripts/update.sh` therefore builds the pin from the CDN's own
metadata and then proves it:

- `x-amz-meta-omaha-version` → version, plus the first 12 hex chars of
  `x-amz-meta-sha256` so a same-version rebuild still moves the pin;
- `nix store prefetch-file --expected-hash` → fails closed when the advertised
  object is not what the CDN serves yet.

`.github/workflows/update.yml` runs that script every six hours, evaluates the
`aarch64-darwin` derivation on Linux, and commits `pin.nix` when it changed.
Consumers only run `nix flake update`.

`nix store prefetch-file` is the only way to learn a fixed-output hash; Nix
cannot read HTTP metadata at build time, so no fully declarative alternative
exists for a URL that is rewritten in place.
