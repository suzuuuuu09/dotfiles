{
  pkgs,
  inputs,
  ...
}:
let
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = with llmAgentsPackages; [
    opencode2
  ];
}
