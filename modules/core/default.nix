{ pkgs, lib, ... }:

{
  imports = [
    ./options.nix
    ./battery-care.nix
    ./bluetooth.nix
    ./bootloader.nix
    ./clean.nix
    ./file-manager.nix
    ./fonts.nix
    ./hardware.nix
    ./k3s.nix
    ./mariadb.nix
    ./network.nix
    ./nh.nix
    ./nixpkgs.nix
    ./ollama.nix
    ./pipewire.nix
    ./program.nix
    ./security.nix
    ./services.nix
    ./steam.nix
    ./system.nix
    ./user.nix
    ./virtualization.nix
    ./wayland.nix
    ./xserver.nix
    ./zenith-cli.nix
  ] ++ lib.optional (builtins.pathExists ../../local/core.nix) ../../local/core.nix;
}
