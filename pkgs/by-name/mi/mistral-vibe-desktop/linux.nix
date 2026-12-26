{
  pname,
  version,
  src,
  meta,

  lib,
  stdenv,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  autoPatchelfHook,
  cairo,
  cups,
  dbus,
  dpkg,
  expat,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libGL,
  libappindicator,
  libdrm,
  libgbm,
  libnotify,
  libpulseaudio,
  libsecret,
  libuuid,
  libxkbcommon,
  libxkbfile,
  makeShellWrapper,
  nspr,
  nss,
  pango,
  pipewire,
  systemdLibs,
  wayland,
  wrapGAppsHook3,
  xdg-utils,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxrandr,
  libxrender,
  libxscrnsaver,
  libxshmfence,
  libxtst,
  zlib,
}:

stdenv.mkDerivation {
  inherit
    pname
    version
    src
    meta
    ;

  buildInputs = [
    gsettings-desktop-schemas
    stdenv.cc.cc
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libGL
    libappindicator
    libdrm
    libgbm
    libnotify
    libpulseaudio
    libsecret
    libuuid
    libxkbcommon
    libxkbfile
    nspr
    nss
    pango
    pipewire
    systemdLibs
    wayland
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxscrnsaver
    libxshmfence
    libxtst
    zlib
  ];

  # Electron loads these with dlopen, so autoPatchelf cannot see them
  runtimeDependencies = [
    libGL
    libappindicator
    libnotify
    libpulseaudio
    libsecret
    pipewire
    systemdLibs
    wayland
  ];

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeShellWrapper
    wrapGAppsHook3
  ];

  strictDeps = true;
  __structuredAttrs = true;

  dontUnpack = true;
  dontBuild = true;
  # strip cuts off the archive PyInstaller appends to vibe-app-server
  dontStrip = true;
  # Patched by hand in postFixup, see there
  dontAutoPatchelf = true;
  # Only used on musl systems
  autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    # The deb ships a setuid chrome-sandbox, so `dpkg -x` refuses to unpack it.
    dpkg --fsys-tarfile $src | tar --extract

    mkdir -p $out/lib
    mv opt/Vibe $out/lib/mistral-vibe-desktop
    mv usr/share $out/share

    # Otherwise the Electron binary looks "suspicious" to the zygote
    chmod -R g-w $out

    # The bundled desktop entry points at the upstream install prefix
    mv $out/share/applications/ai.mistral.lechat.desktop.desktop $out/share/applications/${pname}.desktop
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail "Exec=/opt/Vibe/le-chat-desktop" "Exec=$out/bin/mistral-vibe-desktop" \
      --replace-fail "Icon=le-chat-desktop" "Icon=${pname}"

    mv $out/share/icons/hicolor/512x512/apps/le-chat-desktop.png $out/share/icons/hicolor/512x512/apps/${pname}.png

    runHook postInstall
  '';

  # gappsWrapperArgs is only filled in once the fixup phase starts
  preFixup = ''
    makeShellWrapper $out/lib/mistral-vibe-desktop/le-chat-desktop $out/bin/mistral-vibe-desktop \
      "''${gappsWrapperArgs[@]}" \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations,WebRTCPipeWireCapturer --enable-wayland-ime=true}}"
  '';

  # Leave out the libraries PyInstaller bundles for vibe-app-server:
  # they load each other, and autoPatchelf would link other binaries against them.
  postFixup = ''
    autoPatchelf -- $(find $out -type f -not -path "*/vibe-app-server/_internal/*")
  '';
}
