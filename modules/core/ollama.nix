{ config, lib, ... }:

lib.mkIf config.zenith.ai.enable {
  services.ollama = {
    enable = false;
    host = "127.0.0.1";
    port = 11434;
    loadModels = [
      "qwen2.5-coder:7b"
      "deepseek-r1:8b"
    ];
  };
}