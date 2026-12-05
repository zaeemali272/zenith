{ config, pkgs, lib, ... }:

let
  kernel = config.boot.kernelPackages.kernel;

  # HP Laptop 14-em0xxx (board 8DC2) routes its internal DMIC through the AMD
  # Audio Coprocessor (03:00.5, snd-soc-acp6x-mach), but its DMI strings are
  # missing from yc_acp_quirk_table in sound/soc/amd/yc/acp6x-mach.c.
  # Build only the patched snd-soc-acp6x-mach module and override the in-tree
  # copy via updates/ + depmod.d so the full kernel does not need recompiling.
  acp6xMachHpPatch = pkgs.stdenv.mkDerivation {
    pname = "acp6x-mach-hp-14-em0xxx";
    version = kernel.version;

    dontUnpack = true;
    nativeBuildInputs = kernel.moduleBuildDependencies;

    buildPhase = ''
      cp ${kernel.src}/sound/soc/amd/yc/acp6x-mach.c .
      cp ${kernel.src}/sound/soc/amd/yc/acp6x.h .
      cp ${kernel.src}/sound/soc/amd/yc/acp6x_chip_offset_byte.h .
      chmod u+w acp6x-mach.c

      if ! grep -q "HP Laptop 14-em0xxx" acp6x-mach.c; then
        awk '
          /DMI_MATCH\(DMI_PRODUCT_NAME, "HP Laptop 15-fc0xxx"\)/ {
            print
            getline; print
            getline; print
            print "\t{"
            print "\t\t.driver_data = &acp6x_card,"
            print "\t\t.matches = {"
            print "\t\t\tDMI_MATCH(DMI_BOARD_VENDOR, \"HP\"),"
            print "\t\t\tDMI_MATCH(DMI_PRODUCT_NAME, \"HP Laptop 14-em0xxx\"),"
            print "\t\t}"
            print "\t},"
            print "\t{"
            print "\t\t.driver_data = &acp6x_card,"
            print "\t\t.matches = {"
            print "\t\t\tDMI_MATCH(DMI_BOARD_VENDOR, \"HP\"),"
            print "\t\t\tDMI_MATCH(DMI_BOARD_NAME, \"8DC2\"),"
            print "\t\t}"
            print "\t},"
            next
          }
          { print }
        ' acp6x-mach.c > acp6x-mach.c.new
        mv acp6x-mach.c.new acp6x-mach.c
      fi

      grep -q "HP Laptop 14-em0xxx" acp6x-mach.c
      grep -q '"8DC2"' acp6x-mach.c

      cat > Makefile <<EOF
obj-m += snd-soc-acp6x-mach.o
snd-soc-acp6x-mach-y := acp6x-mach.o
EOF
      make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build M=$(pwd) modules
    '';

    installPhase = ''
      install -Dm644 snd-soc-acp6x-mach.ko \
        $out/lib/modules/${kernel.modDirVersion}/updates/snd-soc-acp6x-mach.ko
      mkdir -p $out/etc/depmod.d
      echo "override snd-soc-acp6x-mach * updates" > $out/etc/depmod.d/acp6x-mach.conf
    '';
  };
in
{
  security.rtkit.enable = true;

  boot.extraModulePackages = [ acp6xMachHpPatch ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber = {
      enable = true;
      extraConfig.wireplumber = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };

    extraConfig.pipewire."92-quantum" = {
      "context.properties" = {
        "default.clock.quantum" = 1024;
        "default.clock.min-quantum" = 512;
      };
    };

    extraConfig.pipewire."91-null-sinks" = {
      "context.objects" = [
        {
          factory = "adapter";
          args = {
            "factory.name" = "support.null-audio-sink";
            "node.name" = "stream-sink";
            "node.description" = "Stream Sink";
            "media.class" = "Audio/Sink";
            "object.linger" = true;
            "audio.position" = "[ FL FR ]";
          };
        }
      ];
    };
  };
}