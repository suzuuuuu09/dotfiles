{
  lib,
  username,
  ...
}:
let
  trustedHomebrewTaps = [
    "bjarneo/cliamp"
    "nikitabobko/tap"
    "mtgto/macskk"
    "fayazara/tap"
    "anomalyco/tap"
  ];

  managedBrews = [
    "mas"
    "bjarneo/cliamp/cliamp"
  ];

  managedCasks = [
    "omniwm"
    "fayazara/tap/screendrop"
    "battery"
    "ghostty"
    "figma"
    "hex"
    "jordanbaird-ice"
    "localsend"
    "t3-code"
    "tailscale-app"
    "parsec"
    "thunderbird"
    "raycast"
    "1password"
    "google-gemini"
    "rex-app"
  ];

  # 自動更新せず、手動で管理する
  manualCasks = [
    "zen-browser"
    "discord"
    "slack"
    "zoom"
    "macskk"
    "karabiner-elements"
    "obsidian"
  ];
in
{
  _module.args.homebrewManifest = {
    inherit managedBrews managedCasks manualCasks;
  };

  nix-homebrew = {
    enable = true;
    enableRosetta = true;
    user = username;
    autoMigrate = true;
  };

  homebrew = {
    enable = true;
    caskArgs.appdir = "/Applications";
    taps = trustedHomebrewTaps;

    onActivation = {
      autoUpdate = true;
      upgrade = true;
      extraEnv = {
        # Homebrew trust state is stored under XDG_CONFIG_HOME when set.
        # nix-darwin activation runs brew under sudo, so pass it explicitly.
        XDG_CONFIG_HOME = "/Users/${username}/.config";
      };
      # 手動管理のアプリは消さない。
      cleanup = "none";
    };

    brews = managedBrews;

    # Homebrew で install してよい managed アプリだけを載せる。
    casks = managedCasks;

    masApps = {
    };
  };

  system.activationScripts.extraActivation.text = lib.mkAfter ''
    # Keep Homebrew trust state in both lookup locations.
    install -d -m 0755 /Users/${username}/.homebrew
    install -d -m 0755 /Users/${username}/.config/homebrew
    chown ${username}:staff /Users/${username}/.homebrew /Users/${username}/.config/homebrew

    cat > /Users/${username}/.homebrew/trust.json <<'EOF'
    ${builtins.toJSON {
      trustedtaps = trustedHomebrewTaps;
      trustedcasks = [ ];
    }}
    EOF

    cp /Users/${username}/.homebrew/trust.json /Users/${username}/.config/homebrew/trust.json
    chown ${username}:staff /Users/${username}/.homebrew/trust.json /Users/${username}/.config/homebrew/trust.json
    chmod 0600 /Users/${username}/.homebrew/trust.json /Users/${username}/.config/homebrew/trust.json
  '';
}
