{ username, ... }:
let
  src = ./mouse-gesture.swift;
  binDir = "/Users/${username}/.local/bin";
  binPath = "${binDir}/mouse-gesture";
  stampPath = "${binDir}/.mouse-gesture.src";
  label = "com.suzuuuuu09.mouse-gesture";
in
{
  launchd.user.agents.mouseGesture = {
    serviceConfig = {
      Label = label;
      ProgramArguments = [ binPath ];
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 10;
    };
  };

  system.activationScripts.postActivation.text = ''
    if [ ! -x "${binPath}" ] || [ "$(cat "${stampPath}" 2>/dev/null || true)" != "${src}" ]; then
      mkdir -p "${binDir}"
      tmpPath="${binPath}.tmp.$$"
      /usr/bin/swiftc -O "${src}" -o "$tmpPath"
      chown ${username}:staff "${binDir}" "$tmpPath"
      mv -f "$tmpPath" "${binPath}"
      printf '%s\n' "${src}" > "${stampPath}"
      chown ${username}:staff "${stampPath}"
      uid="$(id -u ${username})"
      /bin/launchctl kickstart -k "gui/$uid/${label}" 2>/dev/null || true
      echo "mouse-gesture built and restarted at ${binPath}"
    fi
  '';
}
