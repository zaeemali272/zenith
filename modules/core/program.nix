{ pkgs, ... }:

{
  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting
    '';
    loginShellInit = ''
      if test -z "$DISPLAY" -a -z "$WAYLAND_DISPLAY"
        if string match -q "*/tty1" (tty)
          exec start-hyprland >/dev/null 2>&1
        end
      end
    '';
  };
  
  environment.variables.TERMINAL = "kitty";
  programs.dconf.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # Common native + CEF/Electron/GUI runtime libraries
      stdenv.cc.cc.lib
      zlib
      glib
      nss
      nspr
      alsa-lib
      libglvnd
      libdrm
      libgbm
      mesa
      expat
      at-spi2-core
      dbus.lib
      cups.lib
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      libxkbcommon
      cairo
      pango
    ];
  };
}