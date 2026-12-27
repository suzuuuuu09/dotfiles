{ config, pkgs, ... }:
let
  repoDir = "${config.home.homeDirectory}/ghq/github.com/suzuuuuu09/work";
in
{
  systemd.user.services.work-repo-git-backup = {
    Unit = {
      Description = "Commit and push work repository backup";
      After = [ "graphical-session.target" ];
      ConditionPathIsDirectory = repoDir;
    };
    Service = {
      Type = "oneshot";
      WorkingDirectory = repoDir;
      ExecStart = "${pkgs.runtimeShell} ${repoDir}/routines/work-repo-git-backup.sh";
    };
  };

  systemd.user.timers.work-repo-git-backup = {
    Unit = {
      Description = "Run work repository Git backup at login and daily at 00:00";
    };
    Timer = {
      OnStartupSec = "1min";
      OnCalendar = "daily";
      Persistent = true;
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
