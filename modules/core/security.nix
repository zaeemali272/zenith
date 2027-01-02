{ config, lib, pkgs, ... }:

{
  security.polkit.enable = true;

  # Allow members of wheel to switch and hold power profiles without password prompts
  # or strict active-session seat constraints (crucial for quickshell/desktop widgets).
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if ((action.id == "org.freedesktop.UPower.PowerProfiles.switch-profile" ||
           action.id == "org.freedesktop.UPower.PowerProfiles.hold-profile" ||
           action.id == "org.freedesktop.resolve1.set-dns-servers" ||
           action.id == "org.freedesktop.resolve1.set-domains" ||
           action.id == "org.freedesktop.resolve1.set-dns-over-tls" ||
           action.id == "org.freedesktop.resolve1.revert") &&
          subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';

  # Enable PAM gnome-keyring integration to automatically unlock keyring on login
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.zenith-lock.enableGnomeKeyring = false;

  # polkit itself is only the policy engine. Something has to actually show the
  # password dialog, and without an agent every privileged action from the
  # desktop fails silently -- pkexec has nowhere to ask, so it just returns an
  # error nobody sees. That is why toggling battery conservation from the shell
  # appeared to do nothing at all.
  # Application-level firewall (opt-in via zenith.opensnitch.enable / vars.features.opensnitch).
  # Off by default: avoids ~3% idle eBPF CPU overhead and VPN/LAN discovery conflicts.
  services.opensnitch.enable = config.zenith.opensnitch.enable;

  environment.systemPackages = [
    pkgs.hyprpolkitagent
    pkgs.libsecret
    pkgs.seahorse
  ] ++ lib.optional config.zenith.opensnitch.enable pkgs.opensnitch-ui;

  systemd.user.services.hyprpolkitagent = {
    description = "Hyprland polkit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };
}
