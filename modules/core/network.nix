{ pkgs, ... }:

{
  networking.firewall.enable = true;
  networking.firewall.checkReversePath = false;  
  networking.networkmanager.enable = true;
  networking.networkmanager.dns = "systemd-resolved";
  # Prevent Realtek rtw89_8852bte firmware crashes / drops under power saving and ASPM
  networking.networkmanager.wifi.powersave = false;
  networking.modemmanager.enable = false;

  boot.extraModprobeConfig = ''
    options rtw89_core disable_ps_mode=y
    options rtw89_pci disable_aspm_l1=y disable_aspm_l1ss=y
  '';

  # Encrypted DNS over TLS (DoT) with malware & tracker blocking (Quad9 + Cloudflare)
  services.resolved = {
    enable = true;
    settings = {
      Resolve = {
        DNSSEC = "allow-downgrade";
        DNSOverTLS = "true";
      };
    };
  };

  networking.nameservers = [
    "9.9.9.9#dns.quad9.net"
    "149.112.112.112#dns.quad9.net"
    "1.1.1.1#cloudflare-dns.com"
  ];
}
