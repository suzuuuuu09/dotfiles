{ username, ... }: {
  imports = [
    ./packages.nix
    ./programs
    ./onepassword.nix
    ./work-repo-git-backup.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
  };
}
