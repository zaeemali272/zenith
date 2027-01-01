{ config, lib, pkgs, ... }:

lib.mkIf config.zenith.k3s.enable {
  networking.firewall.allowedTCPPorts = [ 6443 ]; # k3s API server
  networking.firewall.allowedUDPPorts = [ 8472 ]; # flannel networking

  services.k3s = {
    enable = true;
    role = "server";
    extraFlags = [
      "--write-kubeconfig-mode"
      "640"
      "--write-kubeconfig-group"
      "wheel"
    ];
  };

  environment.sessionVariables.KUBECONFIG = "$HOME/.kube/config";
}
