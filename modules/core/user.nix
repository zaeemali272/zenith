{ pkgs, vars, ... }:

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
      default_session = {
        command = "${pkgs.greetd}/bin/agreety --cmd start-hyprland";
        user = "greeter";
      };
      initial_session = {
        command = "start-hyprland";
        user = vars.user;
      };
    };
  };

  systemd.services.greetd.serviceConfig = {
    StandardOutput = "null";
    StandardError = "journal";
  };
}
