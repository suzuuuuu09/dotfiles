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
    t3code-desktop
  ];
}
