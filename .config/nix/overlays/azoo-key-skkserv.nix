{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  makeWrapper,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "azoo-key-skkserv";
  version = "0.4.0";

  src = fetchurl {
    url = "https://github.com/gitusp/azoo-key-skkserv/releases/download/v${finalAttrs.version}/arm64-apple-macosx-${finalAttrs.version}.zip";
    hash = "sha256-dt1Iztym9PynnPbBbmR7PkP8CE9mjizGIs7PMaTp4go=";
  };

  nativeBuildInputs = [
    unzip
    makeWrapper
  ];
  dontUnpack = true;
  # Preserve the upstream Mach-O and keep the Swift resource bundles beside it.
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    unzip -q "$src" 'arm64-apple-macosx/release/azoo-key-skkserv' 'arm64-apple-macosx/release/*.bundle/*' 'arm64-apple-macosx/release/llama.framework/*'
    appDir="$out/libexec/azoo-key-skkserv"
    mkdir -p "$appDir" "$out/bin"
    mv arm64-apple-macosx/release/* "$appDir/"
    test -x "$appDir/azoo-key-skkserv"
    test -n "$(find "$appDir/Core_Core.bundle" -name zenz-v1.gguf -print -quit)"
    makeWrapper "$appDir/azoo-key-skkserv" "$out/bin/azoo-key-skkserv"

    runHook postInstall
  '';

  meta = {
    description = "Local SKK server using AzooKey and Zenzai";
    homepage = "https://github.com/gitusp/azoo-key-skkserv";
    mainProgram = "azoo-key-skkserv";
    platforms = [ "aarch64-darwin" ];
    license = with lib.licenses; [
      mit
      cc-by-sa-40
    ];
  };
})
