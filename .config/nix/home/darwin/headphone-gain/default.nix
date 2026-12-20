{
  config,
  lib,
  pkgs,
  ...
}:
let
  username = config.system.primaryUser;
  gainDB = -24;
  label = "com.suzuuuuu09.headphone-gain";
  binDir = "/Users/${username}/.local/bin";
  binPath = "${binDir}/headphone-gain";
  stampPath = "${binDir}/.headphone-gain.src";
  logPath = "/Users/${username}/Library/Logs/headphone-gain.log";

  infoPlist = pkgs.writeText "headphone-gain-Info.plist" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>CFBundleIdentifier</key>
      <string>${label}</string>
      <key>CFBundleName</key>
      <string>headphone-gain</string>
      <key>CFBundleInfoDictionaryVersion</key>
      <string>6.0</string>
      <key>NSAudioCaptureUsageDescription</key>
      <string>3.5mm有線イヤホンへの出力切替直後の大音量を防ぐため、システム音声を常時取得して中継し、有線イヤホン出力時のみ音量を下げます。</string>
    </dict>
    </plist>
  '';

  package = pkgs.swiftPackages.stdenv.mkDerivation {
    pname = "headphone-gain";
    version = "0.1.0";

    src = ./headphone-gain.swift;
    dontUnpack = true;

    nativeBuildInputs = [ pkgs.swift ];

    buildPhase = ''
      runHook preBuild
      swiftc -O "$src" \
        -Xlinker -sectcreate \
        -Xlinker __TEXT \
        -Xlinker __info_plist \
        -Xlinker ${infoPlist} \
        -o headphone-gain
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin"
      install -m 0755 headphone-gain "$out/bin/headphone-gain"
      runHook postInstall
    '';

    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck

      binary="$out/bin/headphone-gain"
      "$binary" --self-test

      expectFail() {
        status=0
        "$binary" "$@" >/dev/null 2>&1 || status=$?
        if [ "$status" -eq 0 ]; then
          echo "headphone-gain $*: expected non-zero exit" >&2
          exit 1
        fi
      }

      expectFail
      expectFail ""
      expectFail abc
      expectFail nan
      expectFail inf
      expectFail -inf
      expectFail -61
      expectFail 0.1
      expectFail -12 -6

      runHook postInstallCheck
    '';

    meta = {
      description = "Route macOS system audio through a persistent tap to attenuate built-in 3.5mm headphone output";
      mainProgram = "headphone-gain";
      platforms = lib.platforms.darwin;
    };
  };

  # Stamp covers both Swift source and embedded Info.plist so nixpkgs bumps
  # alone do not replace the ad-hoc signed binary and drop TCC permission.
  installStamp = "${package.src}:${infoPlist}";
in
{
  launchd.user.agents.headphoneGain = {
    serviceConfig = {
      Label = label;
      ProgramArguments = [
        binPath
        (toString gainDB)
      ];
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 10;
      StandardOutPath = logPath;
      StandardErrorPath = logPath;
    };
  };

  system.activationScripts.postActivation.text = ''
    if [ ! -x "${binPath}" ] || [ "$(cat "${stampPath}" 2>/dev/null || true)" != "${installStamp}" ]; then
      mkdir -p "${binDir}"
      chown ${username}:staff "${binDir}"
      (
        set -e
        tmpDir="$(mktemp -d "${binDir}/.headphone-gain.build.XXXXXX")"
        trap 'rm -rf "$tmpDir"' EXIT
        tmpPath="$tmpDir/headphone-gain"
        cp "${package}/bin/headphone-gain" "$tmpPath"
        chmod 755 "$tmpPath"
        /usr/bin/codesign --force --sign - --identifier "${label}" "$tmpPath"
        chown ${username}:staff "$tmpPath"
        mv -f "$tmpPath" "${binPath}"
      )
      printf '%s\n' "${installStamp}" > "${stampPath}"
      chown ${username}:staff "${stampPath}"
      uid="$(id -u ${username})"
      /bin/launchctl kickstart -k "gui/$uid/${label}" 2>/dev/null || true
      echo "headphone-gain installed and restarted at ${binPath}"
    fi
  '';
}
