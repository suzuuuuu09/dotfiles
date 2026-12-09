{
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [
    github-copilot-cli
  ];

  # MCPの設定
  home.file.".copilot/mcp-config.json".source = ../../../../../../copilot/mcp-config.json;
}
