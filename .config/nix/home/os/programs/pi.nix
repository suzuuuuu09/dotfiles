_: {
  home.file.".pi/agent/models.json".text = builtins.toJSON {
    providers.ollama = {
      baseUrl = "http://localhost:11434/v1";
      api = "openai-completions";
      apiKey = "ollama";
      models = [
        {
          id = "gemma4:12b";
          reasoning = true;
          input = [
            "text"
            "image"
          ];
          contextWindow = 65536;
          maxTokens = 16384;
        }
      ];
    };
  };
}
