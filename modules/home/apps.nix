{ pkgs, lib, vars, ... }:

{
  programs.bat.enable = true;
  programs.lazygit.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  gtk.enable = true;
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  home.packages = with pkgs; [
    obsidian
  ] ++ lib.optionals (vars.features.gaming or true) [
    mangohud
  ];
}
