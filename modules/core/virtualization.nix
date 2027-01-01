{ pkgs, lib, vars, config, ... }:

lib.mkIf config.zenith.virtualization.enable {
  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        runAsRoot = true;
        swtpm.enable = true;
        vhostUserPackages = [ pkgs.virtiofsd ];
      };
    };
    spiceUSBRedirection.enable = true;
    docker.enable = false;
    waydroid = {
      enable = true;
      # Linux 7.1-zen1 has nf_tables without legacy ip_tables; default waydroid invokes iptables-legacy.
      # Use systemd-resolved's real upstream resolv.conf instead of 127.0.0.53 stub so container DNS works.
      package = pkgs.waydroid-nftables.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          substituteInPlace "$out/lib/waydroid/data/scripts/waydroid-net.sh" \
            --replace-fail "--dhcp-no-override" '--dhcp-no-override $([ -r /run/systemd/resolve/resolv.conf ] && echo "--resolv-file=/run/systemd/resolve/resolv.conf")'
        '';
      });
    };
  };

  # Socket activation only: start on demand when virt-manager or virsh connects, not on boot
  systemd.services.libvirtd.wantedBy = lib.mkForce [ ];
  systemd.services.libvirt-guests.wantedBy = lib.mkForce [ ];

  programs.virt-manager.enable = true;

  # libvirt ships a "default" NAT network but leaves it defined-and-stopped with
  # autostart off. Every VM created with the default networking then fails to
  # start with:
  #
  #   Requested operation is not valid: network 'default' is not active
  #
  # Marking it autostart and starting it here means that is handled once by the
  # system rather than by hand after every reboot. Both calls are tolerant of
  # already being done.
  systemd.services.libvirtd.postStart = ''
    ${pkgs.libvirt}/bin/virsh net-autostart default || true
    ${pkgs.libvirt}/bin/virsh net-start default || true
  '';

  # Allow guest VMs / Waydroid on their bridge interfaces to communicate without firewall blocking DHCP/DNS
  networking.firewall.trustedInterfaces = [ "virbr0" "waydroid0" ];
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  # Expose the host home directory inside Waydroid at /sdcard/Home with UID/GID mapped to Android media_rw (1023)
  programs.fuse.userAllowOther = true;
  systemd.services.waydroid-share-home = {
    description = "Bind-mount host home directory into Waydroid /sdcard/Home";
    after = [ "waydroid-container.service" ];
    wantedBy = [ "waydroid-container.service" ];
    unitConfig.ConditionPathIsDirectory = "/home/${vars.user}/.local/share/waydroid/data/media/0";
    serviceConfig = {
      Type = "simple";
      ExecStartPre = "${pkgs.coreutils}/bin/install -d -o 1023 -g 1023 /home/${vars.user}/.local/share/waydroid/data/media/0/Home";
      ExecStart = "${pkgs.bindfs}/bin/bindfs -f --map=${vars.user}/1023:@users/@1023 -o allow_other /home/${vars.user} /home/${vars.user}/.local/share/waydroid/data/media/0/Home";
      ExecStop = "${pkgs.util-linux}/bin/umount -l /home/${vars.user}/.local/share/waydroid/data/media/0/Home";
    };
  };

  # Enable nested virtualization for both Intel and AMD CPUs
  boot.extraModprobeConfig = ''
    options kvm_intel nested=1
    options kvm_amd nested=1
  '';

  # Recommended VM utilities, guest tools, and viewers
  environment.systemPackages = (with pkgs; [
    virt-viewer
    spice
    spice-gtk
    spice-protocol
    win-spice
    dnsmasq
    dmidecode
    bindfs
  ]) ++ lib.optional (vars.features.virtioWin or false) pkgs.virtio-win;
}
