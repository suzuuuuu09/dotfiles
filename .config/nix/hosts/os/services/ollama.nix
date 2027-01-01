{ pkgs, ... }: {
  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda;

    # VRAM 12GB・RAM 16GB のため、モデルと KV キャッシュを VRAM に収める
    environmentVariables = {
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      OLLAMA_NUM_PARALLEL = "1";
      OLLAMA_CONTEXT_LENGTH = "65536";
    };

    # モデル
    loadModels = [ "gemma4:12b" ];
  };
}
