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
      Environment = "PATH=${pkgs.libnotify}/bin";
      WorkingDirectory = repoDir;
      ExecStart = "${pkgs.runtimeShell} ${repoDir}/routines/work-repo-git-backup.sh";
    };
  };

  systemd.user.timers.work-repo-git-backup = {
    Unit = {
      Description = "Run work repository Git backup at login and hourly";
    };
    Timer = {
      OnStartupSec = "1min";
      OnCalendar = "hourly";
      Persistent = true;
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
