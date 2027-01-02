{ config, pkgs, ... }:

{
  networking.nftables.enable = true;
  networking.firewall.enable = true;
  # Allow mDNS (5353) and NectarLink QUIC (7718) for local phone discovery/pairing.
  networking.firewall.allowedUDPPorts = [ 5353 7718 ];
  # "loose" allows WireGuard/asymmetric routes while keeping basic anti-spoofing.
  networking.firewall.checkReversePath = "loose";
  networking.networkmanager.enable = true;
  networking.networkmanager.dns = "systemd-resolved";
  networking.networkmanager.wifi.powersave = false;
  networking.modemmanager.enable = false;

  # Encrypted DNS over TLS (DoT) with malware/phishing blocking (Quad9 + Cloudflare Security).
  # Domains = [ "~." ] prevents ISP DHCP DNS from overriding the global encrypted servers.
  # DNSOverTLS = "opportunistic" keeps captive-portal Wi-Fi working when DoT is blocked.
  services.resolved = {
    enable = true;
    settings = {
      Resolve = {
        DNSSEC = "allow-downgrade";
        DNSOverTLS = "opportunistic";
        Domains = [ "~." ];
      };
    };
  };

  networking.nameservers = [
    "9.9.9.9#dns.quad9.net"
    "149.112.112.112#dns.quad9.net"
    "1.1.1.2#security.cloudflare-dns.com"
    "1.0.0.2#security.cloudflare-dns.com"
  ];

  # Opt-in Cloudflare WARP client (controlled by Quick Settings DNS/WARP toggle when enabled).
  services.cloudflare-warp.enable = config.zenith.cloudflareWarp.enable;
}
