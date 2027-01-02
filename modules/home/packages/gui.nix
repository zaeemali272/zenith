{ pkgs, inputs, ... }: {
  programs.mpv = {
    enable = true;
    scripts = [ pkgs.mpvScripts.uosc ];
  };

  home.packages = (with pkgs; [
    brave-origin
    google-chrome
    eog
    zed-editor
    file-roller
    mpvpaper
    hicolor-icon-theme
    qpwgraph
    pavucontrol
  ]) ++ [
    inputs.discord-phoenix.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.nectarlink.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
