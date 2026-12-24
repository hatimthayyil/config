{
  lib,
  stdenvNoCC,
  fetchurl,
  binutils-unwrapped,
  squashfsTools,
  buildFHSEnv,
  writeShellScript,
  writeShellApplication,
  writeShellScriptBin,
  coreutils,
  curl,
  dbus,
  gnugrep,
  gnused,
  gnutar,
  jq,
  libnotify,
  nix,
  xdg-utils,
  xz,
}:

let
  pname = "shamela";
  version = "1448.12";
  # The number the program knows itself by, and the name of its folder.
  build = "112";

  meta = {
    description = "Library of Arabic and Islamic texts (al-Maktaba al-Shamela)";
    homepage = "https://shamela.ws";
    # Free of charge, with no stated licence.
    license = lib.licenses.unfree;
    mainProgram = "shamela";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [
      binaryNativeCode
      binaryBytecode
    ];
  };

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version meta;

    # Upstream keeps only the latest releases online.
    src = fetchurl {
      url = "https://dev.shamela.ws/downloads/shamela-linux-${version}.tar.xz";
      hash = "sha256-dvnD1i7rWnZ4ppXLDWQ70nqUc362/mQBykr5dZRUb+0=";
    };

    nativeBuildInputs = [
      binutils-unwrapped
      squashfsTools
    ];

    dontConfigure = true;
    dontBuild = true;
    # The executable carries its Python modules in an ELF section.
    dontFixup = true;

    installPhase = ''
      runHook preInstall

      # The AppImage is a launcher that starts the newest payload under app/.
      # It is needed here only for its icon.
      offset=$(LC_ALL=C readelf -h shamela.AppImage | awk '
        /Start of section headers/ { start = $5 }
        /Size of section headers/ { size = $5 }
        /Number of section headers/ { count = $5 }
        END { print start + size * count }')
      unsquashfs -no-progress -no-xattrs -offset "$offset" -dest launcher shamela.AppImage
      install -Dm644 -t "$out/share/icons/hicolor/96x96/apps" \
        launcher/usr/share/icons/hicolor/96x96/apps/shamela.png

      test -x app/linux/64/${build}/shamela
      # At startup the program installs this copy of the launcher over
      # shamela.AppImage in its home folder.
      rm -f app/linux/64/${build}/staged_launcher
      # A flag to show the release notes once, which the program deletes.
      rm -f app/linux/64/${build}/release_update.txt

      mkdir -p "$out/share/shamela"
      cp -r app database "$out/share/shamela/"

      runHook postInstall
    '';
  };

  # The program exports LD_LIBRARY_PATH with its bundled libraries, which
  # breaks the host programs it starts.
  withHostLibraries =
    name: package:
    writeShellScriptBin name ''
      unset LD_LIBRARY_PATH
      exec ${package}/bin/${name} "$@"
    '';
in
buildFHSEnv {
  inherit pname version meta;

  targetPkgs =
    pkgs: with pkgs; [
      alsa-lib
      libglvnd
      libx11
      libxcb
      libxi
      libxrender
      libxtst
      zlib
      (lib.getLib stdenv.cc.cc)
      (withHostLibraries "dbus-send" dbus)
      # Starts the background run that builds the JVM startup cache.
      (lib.hiPrio (withHostLibraries "nice" coreutils))
      (withHostLibraries "notify-send" libnotify)
      (withHostLibraries "xdg-open" xdg-utils)
    ];

  # The program finds its home four levels above its executable and keeps
  # everything there: app/ beside a writable database/ and pdf/. The home is a
  # real folder of the user, and app/ is mounted over it from the store.
  extraPreBwrapCmds = ''
    shamela_home=''${SHAMELA_HOME:-''${XDG_DATA_HOME:-$HOME/.local/share}/shamela}
    ${coreutils}/bin/mkdir -p "$shamela_home/app" || exit 1
    shamela_home=$(${coreutils}/bin/realpath "$shamela_home") || exit 1

    if [[ ! -e $shamela_home/database ]]; then
      seed=$(${coreutils}/bin/mktemp -d "$shamela_home/.database.XXXXXX") || exit 1
      ${coreutils}/bin/cp -r --no-preserve=mode,ownership \
        ${unwrapped}/share/shamela/database/. "$seed" &&
        ${coreutils}/bin/chmod 755 "$seed" &&
        ${coreutils}/bin/mv -T "$seed" "$shamela_home/database" || exit 1
    fi

    # The menu and desktop entries that the program writes start this file.
    printf '#!/bin/sh\nexport SHAMELA_HOME=%q\nexec shamela "$@"\n' "$shamela_home" \
      > "$shamela_home/shamela.AppImage" &&
      ${coreutils}/bin/chmod +x "$shamela_home/shamela.AppImage" || exit 1

    export SHAMELA_HOME=$shamela_home
  '';

  extraBwrapArgs = [
    ''--ro-bind ${unwrapped}/share/shamela/app "$shamela_home/app"''
  ];

  # Only the X11 platform plugin is bundled, and host plugins and themes are
  # built for another Qt.
  runScript = writeShellScript "shamela-run" ''
    unset QT_PLUGIN_PATH QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE
    export QT_QPA_PLATFORM=xcb
    # Empty turns off crash reports, which go to the developers' Sentry server.
    export SHAMELA_SENTRY_DSN=
    exec "$SHAMELA_HOME"/app/linux/64/${build}/shamela "$@"
  '';

  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    ln -s ${unwrapped}/share/icons "$out/share/icons"
    # The program writes a user entry with this name, which then replaces it.
    cat > "$out/share/applications/shamela.desktop" <<EOF
    [Desktop Entry]
    Type=Application
    Name=Shamela
    Name[ar]=المكتبة الشاملة
    Exec=shamela
    Icon=shamela
    Terminal=false
    Categories=Education;Literature;
    StartupWMClass=shamela
    EOF
  '';

  passthru = {
    inherit unwrapped;
    updateScript = lib.getExe (writeShellApplication {
      name = "update-shamela";
      runtimeInputs = [
        coreutils
        curl
        gnugrep
        gnused
        gnutar
        jq
        nix
        xz
      ];
      text = builtins.readFile ./update.sh;
    });
  };
}
