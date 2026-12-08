{ pkgs, lib, ... }:

{
  home.packages = [
    (pkgs.orchis-theme.override {
      tweaks = [ "black" ];
    })
    pkgs.adw-gtk3
    pkgs.papirus-icon-theme  # switched from reversal-icon-theme (broken - missing status/24 folder)
    pkgs.bibata-cursors
    pkgs.gsettings-desktop-schemas
  ];

  home.sessionVariables = {
    GTK_THEME = lib.mkForce "Orchis-Dark";
    XCURSOR_THEME = lib.mkForce "Bibata-Modern-Classic";
    XCURSOR_SIZE = lib.mkForce "24";
  };

  gtk = {
    enable = true;
    theme = {
      name = lib.mkForce "Orchis-Dark";
      package = lib.mkForce (pkgs.orchis-theme.override {
        tweaks = [ "black" ];
      });
    };
    iconTheme = {
      name = lib.mkForce "Papirus-Dark";
      package = lib.mkForce pkgs.papirus-icon-theme;
    };
    cursorTheme = {
      name = lib.mkForce "Bibata-Modern-Classic";
      package = lib.mkForce pkgs.bibata-cursors;
    };
    font = {
      name = lib.mkForce "Noto Sans";
      size = lib.mkForce 10;
      package = lib.mkForce pkgs.noto-fonts;
    };
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "Orchis-Dark";
      icon-theme = "Papirus-Dark";
      cursor-theme = "Bibata-Modern-Classic";
      font-name = "Noto Sans 10";
      monospace-font-name = "JetBrainsMono Nerd Font 10";
    };
  };

  xdg.configFile."caelestia/cli.json" = {
    text = builtins.toJSON {
      theme = {
        iconTheme = "Papirus-Dark";
        iconThemeDark = "Papirus-Dark";
        iconThemeLight = "Papirus";
      };
    };
    force = true;
  };

  home.pointerCursor = {
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
    enable = true;
    gtk.enable = true;
    x11.enable = true;
  };

  qt = {
    enable = true;
    platformTheme.name = "gtk3";
  };
}
