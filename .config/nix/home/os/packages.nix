{ pkgs, ... }: {
  home.packages = with pkgs; [
    wezterm
    tern
    slack
    discord
    #Hyprland
    waybar
    fuzzel
    mako
    hyprpaper
    hyprlock
    hypridle
    hyprpolkitagent
    wl-clipboard
    grim
    slurp
    pavucontrol
    kitty
    # Provide secret-tool and gdbus for Orca's Antigravity usage lookup on Linux
    libsecret
    glib
  ];
}
