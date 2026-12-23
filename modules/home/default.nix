{ pkgs, inputs, vars, config, ... }:

{
  imports = [
    inputs.zenith-shell.homeManagerModules.default
    inputs.hyprland-dots.homeManagerModules.default
    ./bat.nix
    ./btop.nix
    ./direnv.nix
    ./fish.nix
    ./gaming.nix
    ./git.nix
    ./gnome.nix
    ./gtk.nix
    ./hermes.nix
    ./kitty.nix
    ./lazygit.nix
    ./theme.nix
    ./omniroute.nix
    ./obsidian.nix
    ./packages/default.nix
    ./pay-respect.nix
    ./quickshell.nix
    ./starship.nix
    ./zen.nix
    ./antigravity.nix
    ./omniroute.nix
  ];

  home.username = vars.user;
  home.homeDirectory = "/home/${vars.user}";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  programs.hyprland-dots.enable = true;
  programs.zenith-shell.enable = true;

  xdg.configFile."hypr/xdph.conf".text = ''
    screencopy {
        allow_token_by_default = true
    }
  '';
}


