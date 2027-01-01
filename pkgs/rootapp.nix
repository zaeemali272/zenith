{ lib, appimageTools, fetchurl }:

let
  pname = "rootapp";
  version = "latest";

  src = fetchurl {
    url = "https://installer.rootapp.com/installer/Linux/X64/Root.AppImage";
    sha256 = "1z56748rh4h7s9zj6d5w2q63715fn6ri0h3pa2vnfrwbhmq4apw0";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: with pkgs; [
    gtk3
    dbus
    nss
    nspr
    alsa-lib
    libxkbcommon
    mesa
  ];

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/*.desktop $out/share/applications/${pname}.desktop || true
    if [ -f "$out/share/applications/${pname}.desktop" ]; then
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace-quiet 'Exec=AppRun' "Exec=${pname}"
    fi
    if [ -d "${appimageContents}/usr/share/icons" ]; then
      mkdir -p $out/share/icons
      cp -r --no-preserve=mode ${appimageContents}/usr/share/icons/* $out/share/icons/
      chmod -R u+w $out/share/icons
    fi
    for icon in ${appimageContents}/*.png; do
      if [ -f "$icon" ]; then
        install -Dm444 "$icon" "$out/share/icons/hicolor/256x256/apps/${pname}.png"
        break
      fi
    done
  '';

  meta = with lib; {
    description = "Root desktop communication app";
    homepage = "https://www.rootapp.com";
    platforms = [ "x86_64-linux" ];
    mainProgram = "rootapp";
  };
}
