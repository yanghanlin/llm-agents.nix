{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  flake,
  mkUpdater,
  unzip,
  yq-go,
  makeWrapper,
  wrapGAppsHook3,
  adwaita-icon-theme,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libdrm,
  libgbm,
  libpulseaudio,
  libuuid,
  libX11,
  libxcb,
  libXcomposite,
  libXcursor,
  libXdamage,
  libXext,
  libXfixes,
  libXrandr,
  libXScrnSaver,
  libXtst,
  libxkbcommon,
  nspr,
  nss,
  pango,
  systemdLibs,
  # dlopen()ed from the bundled ANGLE libraries
  libglvnd,
  pciutils,
  vulkan-loader,
  # dlopen()ed at runtime, so autoPatchelfHook cannot see them in DT_NEEDED
  libayatana-appindicator,
  libnotify,
  libsecret,
  wayland,
  xdg-utils,
}:

{
  pname,
  appName,
  darwinAppName ? appName,
  homepage,
  changelog,
  sources,
}:

let
  inherit (stdenv.hostPlatform) isLinux system;
  source = sources.${system} or (throw "${pname} is unsupported on ${system}");
in
stdenv.mkDerivation {
  inherit pname;
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  strictDeps = true;
  nativeBuildInputs =
    lib.optionals isLinux [
      autoPatchelfHook
      dpkg
      makeWrapper
      wrapGAppsHook3
    ]
    ++ lib.optionals (!isLinux) [ unzip ];

  buildInputs = lib.optionals isLinux [
    adwaita-icon-theme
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
    stdenv.cc.cc.lib
    glib
    gsettings-desktop-schemas
    gtk3
    libdrm
    libgbm
    libpulseaudio
    libsecret
    libuuid
    libX11
    libxcb
    libXcomposite
    libXcursor
    libXdamage
    libXext
    libXfixes
    libXrandr
    libXScrnSaver
    libXtst
    libxkbcommon
    nspr
    nss
    pango
    systemdLibs
  ];

  runtimeDependencies = lib.optionals isLinux [
    libayatana-appindicator
    libnotify
    libpulseaudio
    libsecret
    wayland
  ];

  # autoPatchelfHook adds runtimeDependencies to the RUNPATH of executables
  # only. libGL and libvulkan are dlopen()ed from the bundled ANGLE libraries,
  # so their directories have to be appended to every ELF file instead.
  appendRunpaths = lib.optionals isLinux [
    "${libglvnd}/lib"
    "${lib.getLib pciutils}/lib"
    "${lib.getLib vulkan-loader}/lib"
  ];

  # Keep the vendor signature and entitlements intact on macOS.
  dontFixup = !isLinux;
  dontStrip = true;
  dontWrapGApps = true;
  autoPatchelfIgnoreMissingDeps = [
    "libc.musl-x86_64.so.1"
    "libc.musl-aarch64.so.1"
  ];

  unpackPhase = ''
    runHook preUnpack
    ${if isLinux then ''dpkg-deb -x "$src" .'' else ''unzip -q "$src"''}
    runHook postUnpack
  '';

  installPhase =
    if isLinux then
      ''
        runHook preInstall

        mkdir -p "$out/opt" "$out/bin" "$out/share"
        cp -a "opt/${appName}" "$out/opt/"
        cp -a usr/share/applications usr/share/icons "$out/share/"
        app="$out/opt/${appName}"

        # NixOS uses Chromium's user-namespace sandbox.
        chmod 0755 "$app/chrome-sandbox"

        # The bundled Vulkan loader only searches FHS driver paths.
        ln -sfn "${lib.getLib vulkan-loader}/lib/libvulkan.so.1" "$app/libvulkan.so.1"

        substituteInPlace "$out/share/applications/${pname}.desktop" \
          --replace-fail "Exec=/opt/${appName}/${pname}" "Exec=$out/bin/${pname}"

        runHook postInstall
      ''
    else
      ''
        runHook preInstall

        mkdir -p "$out/Applications" "$out/bin"
        cp -a "${darwinAppName}.app" "$out/Applications/"
        ln -s "../Applications/${darwinAppName}.app/Contents/MacOS/${darwinAppName}" "$out/bin/${pname}"
        test -x "$out/bin/${pname}"

        runHook postInstall
      '';

  preFixup = lib.optionalString isLinux ''
    makeWrapper "$out/opt/${appName}/${pname}" "$out/bin/${pname}" \
      "''${gappsWrapperArgs[@]}" \
      --suffix PATH : "${lib.makeBinPath [ xdg-utils ]}"
  '';

  passthru = {
    category = "AI Coding Agents";
    updater = mkUpdater {
      kind = "script";
      tools = [ yq-go ];
    };
  };

  meta = {
    description = "${appName} desktop agent workbench";
    inherit homepage changelog;
    license = flake.lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = [ flake.lib.maintainers.yanghanlin ];
    mainProgram = pname;
    platforms = lib.attrNames sources;
  };
}
