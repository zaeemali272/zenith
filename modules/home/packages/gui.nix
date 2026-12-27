{ pkgs, inputs, ... }: {
  programs.mpv = {
    enable = true;
    scripts = [ pkgs.mpvScripts.uosc ];
  };

  home.packages = (with pkgs; [
    brave-origin
    eog
    zed-editor
    file-roller
    mpvpaper
    hicolor-icon-theme
    qpwgraph
    pavucontrol
    proton-vpn
    element-desktop
  ]) ++ [
    inputs.discord-phoenix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
