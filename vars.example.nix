# Copy this file to vars.nix and customize it for your machine.
# vars.nix is protected from upstream merges via .gitattributes (merge=ours).
{
  user = "your-username";
  hostname = "zenith";
  gpu = "intel"; # "intel" | "amd" | "nvidia"

  # Optional feature toggles (all default to true if omitted)
  features = {
    ai = true;             # Ollama, Hermes, OmniRoute, Antigravity
    gaming = true;         # Steam, GameMode, MangoHud, 32-bit graphics
    virtualization = false; # QEMU/libvirtd, Waydroid (set true to enable)
  };
}
