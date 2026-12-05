{
  pkgs,
  prev ? null,
  version,
  src,
  patches ? [ ],
}:
let
  inherit (pkgs) lib stdenv;
  optName = "brave";
  fileBase = "brave-browser";
  appId = "com.brave.Browser";
  innerWrapper = "brave-browser";
  innerBinary = "brave";
  upstreamBin = "brave-browser-stable";

  deps = [
    pkgs.alsa-lib
    pkgs.at-spi2-atk
    pkgs.at-spi2-core
    pkgs.atk
    pkgs.cairo
    pkgs.cups
    pkgs.dbus
    pkgs.expat
    pkgs.fontconfig
    pkgs.freetype
    pkgs.gdk-pixbuf
    pkgs.glib
    pkgs.gtk3
    pkgs.gtk4
    pkgs.libdrm
    pkgs.libx11
    pkgs.libGL
    pkgs.libxkbcommon
    pkgs.libxscrnsaver
    pkgs.libxcomposite
    pkgs.libxcursor
    pkgs.libxdamage
    pkgs.libxext
    pkgs.libxfixes
    pkgs.libxi
    pkgs.libxrandr
    pkgs.libxrender
    pkgs.libxshmfence
    pkgs.libxtst
    pkgs.libuuid
    pkgs.libgbm
    pkgs.nspr
    pkgs.nss
    pkgs.pango
    pkgs.pciutils
    pkgs.pipewire
    pkgs.udev
    pkgs.wayland
    pkgs.libxcb
    pkgs.zlib
    pkgs.snappy
    pkgs.speechd-minimal
    pkgs.libkrb5
    pkgs.vulkan-loader
    pkgs.qt6.qtbase
    pkgs.libpulseaudio
    pkgs.libva
    pkgs.stdenv.cc.cc.lib
  ];

  rpath = lib.makeLibraryPath deps + ":" + lib.makeSearchPathOutput "lib" "lib64" deps;
  binpath = lib.makeBinPath deps;
  enableFeatures = [
    "AcceleratedVideoDecodeLinuxGL"
    "AcceleratedVideoEncoder"
  ];
  disableFeatures = [
    "OutdatedBuildDetector"
    "UseChromeOSDirectVideoDecoder"
  ];
in
stdenv.mkDerivation {
  pname = "brave";
  inherit version src patches;

  __structuredAttrs = true;
  strictDeps = true;

  dontConfigure = true;
  dontBuild = true;
  dontPatchELF = true;
  doInstallCheck = true;

  nativeBuildInputs = [
    pkgs.dpkg
    (pkgs.buildPackages.wrapGAppsHook3.override {
      makeWrapper = pkgs.buildPackages.makeShellWrapper;
    })
  ];

  buildInputs = [
    pkgs.glib
    pkgs.gsettings-desktop-schemas
    pkgs.gtk3
    pkgs.gtk4
    pkgs.adwaita-icon-theme
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out $out/bin

    cp -R usr/share $out
    cp -R opt/ $out/opt

    export BINARYWRAPPER=$out/opt/brave.com/${optName}/${innerWrapper}

    substituteInPlace $BINARYWRAPPER \
      --replace-fail /bin/bash ${stdenv.shell} \
      --replace-fail 'CHROME_WRAPPER' 'WRAPPER'

    ln -sf $BINARYWRAPPER $out/bin/brave

    for exe in $out/opt/brave.com/${optName}/{${innerBinary},chrome_crashpad_handler,chrome-management-service,chrome-sandbox}; do
      if [ -f "$exe" ]; then
        patchelf \
          --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" \
          --set-rpath "${rpath}" "$exe"
      fi
    done

    substituteInPlace $out/share/applications/{${fileBase},${appId}}.desktop \
      --replace-fail /usr/bin/${upstreamBin} $out/bin/brave
    substituteInPlace $out/share/gnome-control-center/default-apps/${fileBase}.xml \
      --replace-fail /opt/brave.com $out/opt/brave.com
    substituteInPlace $out/opt/brave.com/${optName}/default-app-block \
      --replace-fail /opt/brave.com $out/opt/brave.com

    for icon in 16 24 32 48 64 128 256; do
      mkdir -p $out/share/icons/hicolor/''${icon}x''${icon}/apps
      ln -s $out/opt/brave.com/${optName}/product_logo_''${icon}.png \
        $out/share/icons/hicolor/''${icon}x''${icon}/apps/${fileBase}.png
    done

    rm $out/opt/brave.com/${optName}/libvulkan.so.1
    ln -s ${lib.getLib pkgs.vulkan-loader}/lib/libvulkan.so.1 $out/opt/brave.com/${optName}/libvulkan.so.1

    ln -sf ${pkgs.xdg-utils}/bin/xdg-settings $out/opt/brave.com/${optName}/xdg-settings
    ln -sf ${pkgs.xdg-utils}/bin/xdg-mime $out/opt/brave.com/${optName}/xdg-mime

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : ${rpath}
      --prefix PATH : ${binpath}
      --suffix PATH : ${
        lib.makeBinPath [
          pkgs.xdg-utils
          pkgs.coreutils
        ]
      }
      --set CHROME_WRAPPER brave
      --add-flags "--enable-features=${lib.strings.concatStringsSep "," enableFeatures}\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+,WaylandWindowDecorations --enable-wayland-ime=true}}"
      --add-flags "--disable-features=${lib.strings.concatStringsSep "," disableFeatures}"
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto}}"
    )
  '';

  installCheckPhase = ''
    $out/opt/brave.com/${optName}/brave --version
  '';

  meta = {
    homepage = "https://brave.com/";
    description = "Privacy-oriented browser for Desktop and Laptop computers";
    license = lib.licenses.mpl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "brave";
  };
}
