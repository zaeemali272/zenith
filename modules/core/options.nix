{ lib, vars, ... }:

{
  options.zenith = {
    ai.enable = lib.mkOption {
      type = lib.types.bool;
      default = vars.features.ai or true;
      description = "Enable local AI services and tools (Ollama, Hermes, OmniRoute, Antigravity).";
    };

    gaming.enable = lib.mkOption {
      type = lib.types.bool;
      default = vars.features.gaming or true;
      description = "Enable Steam, GameMode, MangoHud, and 32-bit graphics support.";
    };

    virtualization.enable = lib.mkOption {
      type = lib.types.bool;
      default = vars.features.virtualization or true;
      description = "Enable libvirtd/QEMU, SPICE USB redirection, and Waydroid.";
    };

    k3s.enable = lib.mkOption {
      type = lib.types.bool;
      default = vars.features.k3s or false;
      description = "Enable local single-node k3s Kubernetes server and kubectl.";
    };
  };
}
