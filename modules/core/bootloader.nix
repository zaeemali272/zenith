{ pkgs, ... }:

let
  daedricMorrowindPlymouth = pkgs.stdenv.mkDerivation {
    pname = "daedric-morrowind-plymouth";
    version = "unstable-2026-11-29";
    src = pkgs.fetchFromGitHub {
      owner = "numbpill3d";
      repo = "daedric-morrowind-plymouth";
      rev = "a22db5d94f03bb2c43e6200928be956089c79948";
      sha256 = "1gf4349qlpqrzpfm4fg8gbh44iv34d8xcaif7idmmbn1qqvkrqjw";
    };
    installPhase = ''
      mkdir -p $out/share/plymouth/themes/daedric-morrowind
      cp -r ./* $out/share/plymouth/themes/daedric-morrowind/
      substituteInPlace $out/share/plymouth/themes/daedric-morrowind/daedric-morrowind.plymouth \
        --replace-fail "/usr/share/plymouth/themes/daedric-morrowind" "$out/share/plymouth/themes/daedric-morrowind"
    '';
  };
in
{
  boot.loader.systemd-boot.enable = true;

  # Without a limit every generation keeps its kernel and initrd on the ESP,
  # which is a fixed-size FAT partition. It fills up quietly and then a rebuild
  # fails at the very end, with the system already half-switched.
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 0;
  boot.kernelPackages = pkgs.linuxPackages_zen;
  boot.tmp.cleanOnBoot = true;

  boot.consoleLogLevel = 0;
  boot.initrd.compressor = "lz4";
  boot.initrd.checkJournalingFS = false;

  # Dark Morrowind Daedric Plymouth splash (697 KiB total; DeviceTimeout=1 caps DRM wait)
  boot.plymouth = {
    enable = true;
    theme = "daedric-morrowind";
    themePackages = [ daedricMorrowindPlymouth ];
    extraConfig = ''
      ShowDelay=0
      DeviceTimeout=1
    '';
  };

  # Prevent "watchdog0: watchdog did not stop!" delay/message on shutdown/reboot
  boot.blacklistedKernelModules = [ "intel_oc_wdt" "iTCO_wdt" "iTCO_vendor_support" "sp5100_tco" ];

  boot.kernelParams = [
    "quiet"
    "splash"
    "nowatchdog"
    "modprobe.blacklist=intel_oc_wdt,iTCO_wdt,iTCO_vendor_support,sp5100_tco"
    "boot.shell_on_fail"
    "rd.systemd.show_status=false"
    "rd.systemd.log_level=crit"
    "rd.udev.log_level=3"
    "udev.log_level=3"
    "udev.log_priority=3"
    "systemd.show_status=false"
    "systemd.log_level=crit"
    "vt.global_cursor_default=0"
    "8250.nr_uarts=0"
    "nmi_watchdog=0"
    "audit=0"
    "rd.udev.log_priority=3"
    "systemd.gpt_auto_generator=0"
  ];
}
