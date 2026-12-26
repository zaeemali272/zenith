{ pkgs, ... }: {
  home.packages = with pkgs; [
    brave-origin
    eog
    zed-editor
    file-roller
    mpv
    mpvScripts.uosc
    mpvpaper
    hicolor-icon-theme
    qpwgraph
    pavucontrol
    proton-vpn
    element-desktop
  ];
}
