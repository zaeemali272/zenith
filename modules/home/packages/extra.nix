{ pkgs, ... }:

{
  home.packages = [
    pkgs.pear-desktop
    pkgs.cameractrls
    pkgs.wineWow64Packages.stable
    pkgs.winetricks
  ];
}

