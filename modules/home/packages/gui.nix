{ pkgs, ... }: {
  home.packages = with pkgs; [
    anydesk
    brave-origin
    eog
    zed-editor
    file-roller
    mpv
    mpvScripts.uosc
    mpvpaper
    hicolor-icon-theme
    qpwgraph
    pavucontrol
    losslesscut
    proton-vpn
    element-desktop
    (pkgs.symlinkJoin {
      name = "discord";
      paths = [ pkgs.discord ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        for b in discord Discord; do
          if [ -e "$out/bin/$b" ]; then
            wrapProgram "$out/bin/$b" \
              --unset NIXOS_OZONE_WL \
              --add-flags "--ozone-platform=x11 --disable-features=Vulkan"
          fi
        done
      '';
    })
  ];
}

