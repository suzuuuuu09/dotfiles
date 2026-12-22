{ pkgs, ... }:
{
  programs.steam = {
    enable = true;
    protontricks = {
      enable = true;
      # サンドボックスの効かない CI では /bin/sh が dash になり、[[ を使うこのテストだけが落ちる
      package = pkgs.protontricks.overrideAttrs (old: {
        disabledTests = old.disabledTests ++ [ "test_flatpak_xdg_user_dir" ];
      });
    };
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };
}
