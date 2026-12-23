{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  autoPatchelfHook,
  makeWrapper,
  stdenv,
  alsa-lib,
  libGL,
  libpulseaudio,
  libxkbcommon,
  pam,
  vulkan-loader,
  wayland,
  xorg,
}:
let
  version = "1.0.2";

  # 公式リリースの SHA256SUMS.txt の値
  sources = {
    x86_64-linux = {
      asset = "linux-x86_64.tar.gz";
      hash = "sha256-NGXfcuDQF6ykElnilY/edklBXGs4fJDXm1Hfv5K0Bbo=";
    };
    aarch64-linux = {
      asset = "linux-arm64.tar.gz";
      hash = "sha256-qnbA/ObjytFz0FQuUfeCGu/n6HYwK3urbqRpswJYqJ4=";
    };
    aarch64-darwin = {
      asset = "macos-arm64.zip";
      hash = "sha256-PCMUZ3bxKszicPsjy9VoLbefjQKiwEewQmtz1YG3k9U=";
    };
    x86_64-darwin = {
      asset = "macos-x86_64.zip";
      hash = "sha256-UKfOex2iPX6Q3Y1fKG1Sg7ibVf02ie3tDVWye3MzB0o=";
    };
  };

  source = sources.${stdenvNoCC.hostPlatform.system};

  # GPU・ウィンドウ・音声のライブラリは dlopen で読まれるため、NEEDED に現れず autoPatchelf では拾えない
  runtimeLibs = [
    alsa-lib
    libGL
    libpulseaudio
    libxkbcommon
    pam
    vulkan-loader
    wayland
    xorg.libxcb
  ];
in
stdenvNoCC.mkDerivation {
  pname = "tern";
  inherit version;

  src = fetchurl {
    url = "https://github.com/stencil-hq/tern/releases/download/v${version}/Tern-${version}-${source.asset}";
    inherit (source) hash;
  };

  sourceRoot = if stdenvNoCC.hostPlatform.isDarwin then "." else "tern";

  nativeBuildInputs =
    if stdenvNoCC.hostPlatform.isDarwin then
      [ unzip ]
    else
      [
        autoPatchelfHook
        makeWrapper
      ];

  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  installPhase =
    if stdenvNoCC.hostPlatform.isDarwin then
      ''
        mkdir -p $out/Applications $out/bin
        cp -R Tern.app $out/Applications/
        ln -s $out/Applications/Tern.app/Contents/MacOS/tern $out/bin/tern
      ''
    else
      ''
        install -Dm755 tern $out/bin/tern
        # /run/opengl-driver/lib は NixOS の GPU ドライバ（NVIDIA の Vulkan/EGL を含む）
        wrapProgram $out/bin/tern \
          --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib:${lib.makeLibraryPath runtimeLibs}
      '';

  # 署名済みの .app を書き換えないため
  dontFixup = stdenvNoCC.hostPlatform.isDarwin;

  meta = {
    description = "Rust native multiplexing terminal with the workspace wired in";
    homepage = "https://github.com/stencil-hq/tern";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "tern";
    platforms = builtins.attrNames sources;
  };
}
