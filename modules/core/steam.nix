{ pkgs, config, lib, ... }:

lib.mkIf config.zenith.gaming.enable {
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = false;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = false;
    
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  programs.gamemode.enable = true;
  hardware.graphics.enable32Bit = true;
}
