{ pkgs, vars, lib, ... }:

{
  services.udisks2.enable = true;
  services.power-profiles-daemon.enable = true;
  services.thermald.enable = lib.mkDefault (vars.gpu == "intel");
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
    # greetd is tagged "Launcher" (nice 16, ioclass idle) by ananicy-rules-cachyos,
    # and on NixOS wrapped binaries (.Hyprland-wrapped, .quickshell-wrapped) inherit
    # that lowest priority instead of getting reset back to normal/desktop priority.
    extraRules = [
      { name = "greetd"; type = "IN_DIFF"; }
      { name = "start-hyprland"; type = "IN_DIFF"; }
      { name = "Hyprland"; nice = -5; ioclass = "best-effort"; sched = "normal"; }
      { name = ".Hyprland-wrapped"; nice = -5; ioclass = "best-effort"; sched = "normal"; }
      { name = ".Hyprland-wrapp"; nice = -5; ioclass = "best-effort"; sched = "normal"; }
      { name = "quickshell"; nice = 0; ioclass = "best-effort"; sched = "normal"; }
      { name = ".quickshell-wrapped"; nice = 0; ioclass = "best-effort"; sched = "normal"; }
      { name = ".quickshell-wra"; nice = 0; ioclass = "best-effort"; sched = "normal"; }
    ];
  };
  services.dbus.enable = true;
  services.fstrim.enable = true;

  # Disable direct poweroff on power button tap so Hyprland/zenith-shell can open the power menu instead
  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    HandlePowerKeyLongPress = "poweroff";
  };

  # Enable Gnome Keyring for secret service API (org.freedesktop.secrets)
  services.gnome.gnome-keyring.enable = true;

  # AnyDesk package (service available on-demand, not started on boot)
  systemd.packages = [ pkgs.anydesk ];
  systemd.services.anydesk.wantedBy = [ ];

  # System activation script that runs on boot/rebuild:
  # Ensures dotfile symlinks (~/.config/hypr -> ~/zenith/Hyprland-dots, ~/.config/quickshell -> ~/zenith/zenith-shell)
  # exist locally without making network calls or deleting working symlinks on boot.
  system.activationScripts.syncDotfilesAndShell = {
    text = ''
      USER="${vars.user}"
      USER_HOME="/home/$USER"
      CONFIG_DIR="$USER_HOME/.config"
      REPO_ROOT="$(dirname "${vars.configDir or "/home/${vars.user}/zenith/zenith"}")"
      ZENITH_DIR="$USER_HOME/zenith"
      if [ -d "$REPO_ROOT/zenith-shell" ] || [ -d "$REPO_ROOT/dots/hypr" ]; then
        ZENITH_DIR="$REPO_ROOT"
      fi
      CHMOD="${pkgs.coreutils}/bin/chmod"
      CHOWN="${pkgs.coreutils}/bin/chown"
      FIND="${pkgs.findutils}/bin/find"

      if [ -d "$USER_HOME" ]; then
        mkdir -p "$CONFIG_DIR"

        HYPR_DIR="$CONFIG_DIR/hypr"
        QUICKSHELL_DIR="$CONFIG_DIR/quickshell"

        # Ensure Hyprland symlink exists if local repo exists and link is missing
        if [ -d "$ZENITH_DIR/zenith/dots/hypr" ]; then
          if [ ! -e "$HYPR_DIR" ] && [ ! -L "$HYPR_DIR" ]; then
            ln -sf "$ZENITH_DIR/zenith/dots/hypr" "$HYPR_DIR"
            $FIND "$ZENITH_DIR/zenith/dots/hypr" -type f \( -name "*.sh" -o -name "*.py" \) -exec $CHMOD +x {} + 2>/dev/null || true
          fi
        elif [ -d "$ZENITH_DIR/Hyprland-dots" ]; then
          if [ ! -e "$HYPR_DIR" ] && [ ! -L "$HYPR_DIR" ]; then
            ln -sf "$ZENITH_DIR/Hyprland-dots" "$HYPR_DIR"
            $FIND "$ZENITH_DIR/Hyprland-dots" -type f \( -name "*.sh" -o -name "*.py" \) -exec $CHMOD +x {} + 2>/dev/null || true
          fi
        fi

        # Ensure Quickshell symlink exists if local repo exists and link is missing
        if [ -d "$ZENITH_DIR/zenith-shell" ]; then
          if [ ! -e "$QUICKSHELL_DIR" ] && [ ! -L "$QUICKSHELL_DIR" ]; then
            ln -sf "$ZENITH_DIR/zenith-shell" "$QUICKSHELL_DIR"
            $FIND "$ZENITH_DIR/zenith-shell" -type f \( -name "*.sh" -o -name "*.py" \) -exec $CHMOD +x {} + 2>/dev/null || true
          fi
        fi

        # Restore user ownership and ensure app data directories are fully writable
        GEMINI_DIR="$USER_HOME/.gemini"
        ANTIGRAVITY_CFG_DIR="$USER_HOME/.config/antigravity"
        mkdir -p "$GEMINI_DIR" "$ANTIGRAVITY_CFG_DIR"
        $CHOWN -R $USER:users "$GEMINI_DIR" "$USER_HOME/.config/antigravity"* 2>/dev/null || true
        $CHMOD -R u+rw "$GEMINI_DIR" "$USER_HOME/.config/antigravity"* 2>/dev/null || true
        [ -e "$HYPR_DIR" ] && $CHOWN -h $USER:users "$HYPR_DIR" 2>/dev/null || true
        [ -e "$QUICKSHELL_DIR" ] && $CHOWN -h $USER:users "$QUICKSHELL_DIR" 2>/dev/null || true
      fi
    '';
  };
}

