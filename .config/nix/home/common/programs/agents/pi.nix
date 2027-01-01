{
  config,
  pkgs,
  inputs,
  ...
}:
let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home = {
    packages = with llmAgentsPackages; [
      pi
    ];

    file.".pi/agent/AGENTS.md".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/agents/AGENTS.md";
  };
}
