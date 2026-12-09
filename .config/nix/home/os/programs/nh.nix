{ lib, ... }: {
  programs.nh.clean.enable = lib.mkForce false;
}
