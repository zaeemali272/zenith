{ pkgs, ... }: 

{ 
  home.packages = with pkgs; [
    brightnessctl
    playerctl
    ffmpeg
    gcr_3
    cliphist
    wl-clipboard
    hyprsunset
    awww
    libnotify
    libappindicator-gtk3
    rayburst
    aria2
    matugen
  ]; 
}