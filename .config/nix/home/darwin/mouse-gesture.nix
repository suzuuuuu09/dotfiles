{ username, ... }:
let
  src = ./mouse-gesture.swift;
  binDir = "/Users/${username}/.local/bin";
  binPath = "${binDir}/mouse-gesture";
  stampPath = "${binDir}/.mouse-gesture.src";
in
{
  launchd.user.agents.mouseGesture = {
    serviceConfig = {
      Label = "com.suzuuuuu09.mouse-gesture";
      ProgramArguments = [ binPath ];
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 10;
    };
  };

  system.activationScripts.postActivation.text = ''
    if [ ! -x "${binPath}" ] || [ "$(cat "${stampPath}" 2>/dev/null || true)" != "${src}" ]; then
      mkdir -p "${binDir}"
      /usr/bin/swiftc -O "${src}" -o "${binPath}"
      printf '%s\n' "${src}" > "${stampPath}"
      chown ${username}:staff "${binDir}" "${binPath}" "${stampPath}"
      echo "mouse-gesture built at ${binPath}"
    fi
  '';
}
