{
  description = "Zenith - Complete Dual-Distro Desktop Configuration & Flake (NixOS & Arch Linux)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland.url = "github:hyprwm/Hyprland";

    quickshell = {
      url = "github:quickshell-mirror/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    discord-phoenix = {
      url = "github:efetutorial/discord-phoenix-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pin a tagged release so builds hit https://nectarlink.cachix.org (main is uncached).
    nectarlink.url = "github:thtbee/nectarlink/v0.1.8";

    zenith-shell = {
      url = "github:zaeemali272/zenith-shell";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.quickshell.follows = "quickshell";
    };

    zenith-cli = {
      url = "github:zaeemali272/zenith-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catfetch = {
      url = "github:zaeemali272/catfetch";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland-dots = {
      url = "path:./dots/hypr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hermes-agent.url = "github:NousResearch/hermes-agent";

    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.quickshell.follows = "quickshell";
    };
    caelestia-cli = {
      url = "github:caelestia-dots/cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    end-4-dots = {
      url = "github:pctrade/end4-pC";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, home-manager, antigravity-nix, ... }@inputs:
    let
      vars = import ./vars.nix;

      # Every host is the same stack; they differ only in which
      # hardware-configuration.nix they carry.
      mkHost = hostPath: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs vars; };
        modules = [
          hostPath
          home-manager.nixosModules.home-manager {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.extraSpecialArgs = { inherit inputs vars; };
            home-manager.users.${vars.user} = import ./modules/home/default.nix;
          }
        ];
      };
    in rec {
      # Hosts are discovered from ./hosts rather than listed here.
      nixosConfigurations =
        let
          entries = builtins.readDir ./hosts;
          hostNames = builtins.filter (name: entries.${name} == "directory")
                                      (builtins.attrNames entries);
        in
          nixpkgs.lib.genAttrs hostNames (name: mkHost (./hosts + "/${name}"));
    };
}
