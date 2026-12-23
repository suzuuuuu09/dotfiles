{
  config,
  pkgs,
  inputs,
  ...
}:
let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
  mkLink = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/${path}";
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home = {
    packages = with llmAgentsPackages; [
      t3code-desktop
    ];

    # T3 Code はリンク先を解決して書き込むので、GUI での変更もリポジトリに反映される
    file = {
      ".t3/userdata/settings.json".source = mkLink "agents/t3code/settings.json";
      ".t3/userdata/client-settings.json".source = mkLink "agents/t3code/client-settings.json";
      ".t3/userdata/keybindings.json".source = mkLink "agents/t3code/keybindings.json";
    };
  };
}
