{ pkgs, ... }:

{
  home.packages = [
    (pkgs.callPackage ../../../pkgs/limusic.nix { })
    pkgs.cameractrls
    pkgs.wineWow64Packages.stable
    pkgs.winetricks
  ];
}

