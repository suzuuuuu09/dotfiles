{
  pkgs,
  inputs,
  ...
}:
{
  home.packages = [
    inputs.openbot.packages.${pkgs.stdenv.hostPlatform.system}.openbot
  ];
}
