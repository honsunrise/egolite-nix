{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
  pin,
}:
stdenvNoCC.mkDerivation {
  pname = "ego-lite";
  inherit (pin) version;

  src = fetchurl {
    inherit (pin) url hash;
  };

  nativeBuildInputs = [ undmg ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # The bundle ships signed by the vendor; keep it byte-identical.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -R "ego lite.app" "$out/Applications/"
    runHook postInstall
  '';

  meta = {
    description = "Browser with isolated workspaces for AI agents";
    homepage = "https://lite.ego.app/";
    license = lib.licenses.unfree;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
