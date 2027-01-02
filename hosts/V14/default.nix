# Zaeem's machine.
#
# This is the only host in the repo that carries real hardware-configuration.nix
# contents, because those describe physical disks by UUID and are true for
# exactly one computer. Anyone else should build .#desktop and supply their own.
{ config, lib, pkgs, vars, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core
  ];

  networking.hostName = "V14";
  zenith.k3s.enable = true;
  # Keep k3s + kubectl installed, start on demand (`sudo systemctl start k3s`) to save ~8% CPU & ~536 MB RAM on boot
  systemd.services.k3s.wantedBy = lib.mkForce [ ];
}
