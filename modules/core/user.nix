{ config, lib, pkgs, vars, ... }:

let
  zenithSession = pkgs.writeShellScript "zenith-session" ''
    exec start-hyprland >/dev/null 2>&1
  '';
in
{
  users.users.${vars.user} = {
    isNormalUser = true;
    description = vars.fullName;
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "storage" "kvm" ]
      ++ lib.optionals config.zenith.virtualization.enable [ "libvirtd" ]
      ++ lib.optionals config.virtualisation.docker.enable [ "docker" ];
    shell = pkgs.fish;
  } // (if vars ? hashedPassword && vars.hashedPassword != "" then {
    hashedPassword = vars.hashedPassword;
  } else {
    initialPassword = "nixos";
  });

  # Boot straight into Hyprland via greetd so Plymouth hands off directly with zero TTY flash.
  # To require a password prompt on boot instead of auto-login, comment out `initial_session` below.
  services.greetd = {
    enable = true;
    settings = {
      terminal.vt = 1;
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd ${zenithSession}";
        user = "greeter";
      };
      initial_session = {
        command = "${zenithSession}";
        user = vars.user;
      };
    };
  };

  systemd.services.greetd.serviceConfig = {
    StandardOutput = "null";
    StandardError = "journal";
  };
}
