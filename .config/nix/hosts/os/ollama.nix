{ pkgs, ... }: {
  services.ollama = {
    enable = true;
    package = pkgs.ollama;

    # モデル
    loadModels = [ ];
  };
}
