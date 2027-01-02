{ pkgs, inputs, vars, config, lib, ... }:

let
  aiEnabled = vars.features.ai or true;
in
{
  imports = [
    inputs.zenith-shell.homeManagerModules.default
    inputs.hyprland-dots.homeManagerModules.default
    ./apps.nix
    ./btop.nix
    ./fish.nix
    ./git.nix
    ./kitty.nix
    ./theme.nix
    ./packages/default.nix
    ./pay-respect.nix
    ./quickshell.nix
    ./starship.nix
  ] ++ lib.optionals aiEnabled [
    ./hermes.nix
    ./omniroute.nix
    ./antigravity.nix
  ] ++ lib.optional (builtins.pathExists ../../local/home.nix) ../../local/home.nix;

  home.username = vars.user;
  home.homeDirectory = "/home/${vars.user}";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;
  programs.man.generateCaches = false;

  programs.hyprland-dots.enable = true;
  programs.zenith-shell.enable = true;

  home.sessionVariables.BROWSER = "brave-origin";

  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = [ "brave-origin.desktop" ];
      "x-scheme-handler/http" = [ "brave-origin.desktop" ];
      "x-scheme-handler/https" = [ "brave-origin.desktop" ];
      "x-scheme-handler/about" = [ "brave-origin.desktop" ];
      "x-scheme-handler/unknown" = [ "brave-origin.desktop" ];
    };
  };

  xdg.configFile."hypr/xdph.conf".text = ''
    screencopy {
        allow_token_by_default = true
    }
  '';
}
