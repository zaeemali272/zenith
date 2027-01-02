{ config, pkgs, lib, vars, ... }:

{
  time.timeZone = vars.timeZone;
  i18n.defaultLocale = vars.locale;
  systemd.oomd.enable = true;

  # Fast shutdown & reboot (avoid 90s service stop timeouts)
  systemd.settings.Manager = {
    DefaultTimeoutStopSec = "5s";
    DefaultTimeoutStartSec = "10s";
    ShutdownWatchdogSec = "10s";
  };

  # Don't block boot waiting for network online
  systemd.services.NetworkManager-wait-online.enable = false;

  # Disable speech-dispatcher (saves ~645 MiB mbrola-voices)
  services.speechd.enable = false;

  # Don't block userspace waiting on udev settle (not needed without ZFS/LVM)
  systemd.services."systemd-udev-settle".enable = false;

  # Don't block greetd/graphical.target on Home Manager boot activation (~1.3s)
  systemd.services."home-manager-${vars.user}" = {
    before = lib.mkForce [ ];
    unitConfig.DefaultDependencies = false;
  };

  # Skip slow mandb cache re-indexing on every rebuild (~30-60s). man pages still work.
  documentation.man.cache.enable = false;

  # Cap persistent journald logs so smaller SSDs don't fill up silently
  services.journald.settings.Journal.SystemMaxUse = "250M";

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 5;
    "net.core.default_qdisc" = "fq_codel";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  system.stateVersion = "26.05";
}
