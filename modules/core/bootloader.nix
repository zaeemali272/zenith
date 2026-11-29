{ pkgs, ... }:

let
  zenithPlymouth = pkgs.stdenv.mkDerivation {
    pname = "zenith-plymouth";
    version = "1.0.0";
    dontUnpack = true;
    installPhase = ''
      mkdir -p $out/share/plymouth/themes/zenith

      # 1x1 white pixel PNG (67 bytes) scaled by Plymouth script for a zero-overhead progress bar
      printf '\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc\xf8\xff\xff?\x00\x05\xfe\x02\xfe\xdc\xccY\xe7\x00\x00\x00\x00IEND\xaeB`\x82' \
        > $out/share/plymouth/themes/zenith/pixel.png

      cat > $out/share/plymouth/themes/zenith/zenith.plymouth <<EOF
[Plymouth Theme]
Name=zenith
Description=Ultra-light pitch-black Zenith boot/shutdown splash
ModuleName=script

[script]
ImageDir=$out/share/plymouth/themes/zenith
ScriptFile=$out/share/plymouth/themes/zenith/zenith.script
EOF

      cat > $out/share/plymouth/themes/zenith/zenith.script <<'EOF'
Window.SetBackgroundTopColor(0.0, 0.0, 0.0);
Window.SetBackgroundBottomColor(0.0, 0.0, 0.0);

screen_w = Window.GetWidth();
screen_h = Window.GetHeight();

bar_w = Math.Int(screen_w * 0.22);
bar_h = 2;
bar_x = Math.Int((screen_w - bar_w) / 2);
bar_y = Math.Int(screen_h * 0.82);

px = Image("pixel.png");

track_img = px.Scale(bar_w, bar_h);
track_sprite = Sprite(track_img);
track_sprite.SetPosition(bar_x, bar_y, 10);
track_sprite.SetOpacity(0.18);

fill_sprite = Sprite();
fill_sprite.SetPosition(bar_x, bar_y, 11);
fill_sprite.SetOpacity(0.85);

fun progress_callback(duration, progress) {
    w = Math.Int(bar_w * progress);
    if (w < 4) w = 4;
    fill_sprite.SetImage(px.Scale(w, bar_h));
}
Plymouth.SetBootProgressFunction(progress_callback);
EOF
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
  boot.initrd.verbose = false;
  boot.initrd.systemd.enable = true;

  # Ultra-light pitch-black Zenith Plymouth splash (covers activation/shutdown without heavy assets)
  boot.plymouth = {
    enable = true;
    theme = "zenith";
    themePackages = [ zenithPlymouth ];
    extraConfig = ''
      ShowDelay=0
      DeviceTimeout=0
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
  ];
}
