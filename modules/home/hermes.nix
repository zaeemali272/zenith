{ inputs, vars, ... }:

{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  services.omniroute.enable = false;
  programs.hermes-agent.enable = true;

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    environmentFiles = [ "/home/${vars.user}/.hermes-secrets.env" ];
    settings = {
      model = {
        provider = "custom";
        base_url = "http://localhost:20128/v1";
        api_key = "\${OMNIROUTE_API_KEY}";
        default = "auto/best-coding";
        context_length = 65536;
      };
      fallback_providers = [{
        provider = "custom";
        base_url = "http://localhost:11434/v1";
        model = "qwen3.5:9b";
      }];
      platform_toolsets.cli = [ "terminal" "file" "web" "skills" "memory" "session_search" "todo" "vision" ];
      web.backend = "tavily";
    };
  };
}