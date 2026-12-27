{ lib, appimageTools, fetchurl, glib-networking }:

let
  pname = "limusic";
  version = "2.0.0";

  src = fetchurl {
    url = "https://github.com/SimoHypers/limusic/releases/download/v${version}/limusic_${version}_amd64.AppImage";
    sha256 = "0fq8vmbhnr4s0hychmhg8v9wmg3j78q26sbp5zp0zfp00jbj608h";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: with pkgs; [
    webkitgtk_4_1
    gtk3
    dbus
    mpv
    glib-networking
    libsoup_3
    openssl
  ];

  profile = ''
    export GIO_MODULE_DIR="${glib-networking}/lib/gio/modules"
    export GIO_EXTRA_MODULES="${glib-networking}/lib/gio/modules"
  '';

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/*.desktop $out/share/applications/${pname}.desktop || true
    if [ -f "$out/share/applications/${pname}.desktop" ]; then
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace-quiet 'Exec=AppRun' "Exec=${pname}" \
        --replace-quiet 'Exec=limusic-native' "Exec=${pname}" \
        --replace-quiet 'Exec=limusic' "Exec=${pname}"
    fi
    if [ -d "${appimageContents}/usr/share/icons" ]; then
      mkdir -p $out/share/icons
      cp -r ${appimageContents}/usr/share/icons/* $out/share/icons/
    fi
    if [ -f "${appimageContents}/limusic-native.png" ]; then
      install -Dm444 "${appimageContents}/limusic-native.png" "$out/share/icons/hicolor/256x256/apps/limusic-native.png"
      ln -sf "limusic-native.png" "$out/share/icons/hicolor/256x256/apps/${pname}.png"
    fi
  '';

  meta = with lib; {
    description = "Limusic desktop music player";
    homepage = "https://github.com/SimoHypers/limusic";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "limusic";
  };
}
