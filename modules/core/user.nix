{ pkgs, vars, ... }:

let
  zenithSession = pkgs.writeShellScript "zenith-session" ''
    exec start-hyprland >/dev/null 2>&1
  '';
in
{
  users.users.${vars.user} = {
    isNormalUser = true;
    description = vars.fullName;
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "storage" "kvm" "libvirtd" "docker" ];
    shell = pkgs.fish;
  } // (if vars ? hashedPassword && vars.hashedPassword != "" then {
    hashedPassword = vars.hashedPassword;
  } else {
    initialPassword = "nixos";
  });

  # Boot straight into Hyprland via greetd so Plymouth hands off directly with zero TTY flash
  services.greetd = {
    enable = true;
    settings = {
      terminal.vt = 1;
      default_session = {
        command = "${pkgs.greetd}/bin/agreety --cmd ${zenithSession}";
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
