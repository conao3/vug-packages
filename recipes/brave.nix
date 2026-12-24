# Derived from Nixpkgs (MIT License, Copyright (c) 2003-2026 Eelco Dolstra and the Nixpkgs/NixOS contributors):
# https://github.com/NixOS/nixpkgs/blob/643809054d65fdd466a63e3155b8c498cb483c04/pkgs/applications/networking/browsers/brave/make-brave.nix
# See NOTICE for the full license text.
{
  pkgs,
  # Passed by the vug overlay caller; unused because this recipe builds a standalone derivation.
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
    # Loaded dynamically by bundled libqt6_shim.so for Qt 6 desktop integration.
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
    pkgs.patchelf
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

  unpackPhase = ''
    runHook preUnpack

    (
      set -o pipefail
      dpkg-deb --fsys-tarfile "$src" | tar -x --no-same-permissions --no-same-owner
    )
    chmod -R u+w .

    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out" "$out/bin"

    cp -R usr/share "$out"
    cp -R opt/ "$out/opt"

    BINARYWRAPPER="$out/opt/brave.com/${optName}/${innerWrapper}"

    substituteInPlace "$BINARYWRAPPER" \
      --replace-fail /bin/bash "${stdenv.shell}" \
      --replace-fail 'CHROME_WRAPPER' 'WRAPPER'

    ln -sf "$BINARYWRAPPER" "$out/bin/brave"

    mainBinary="$out/opt/brave.com/${optName}/${innerBinary}"
    if [ ! -f "$mainBinary" ]; then
      echo "Missing main binary: $mainBinary" >&2
      exit 1
    fi

    interpreter="$(cat "$NIX_CC/nix-support/dynamic-linker")"
    while IFS= read -r -d "" exe; do
      if patchelf --print-interpreter "$exe" >/dev/null 2>&1; then
        patchelf \
          --set-interpreter "$interpreter" \
          --set-rpath "${rpath}" "$exe"
      fi
    done < <(find "$out/opt/brave.com/${optName}" -type f -print0)

    substituteInPlace \
      "$out/share/applications/${fileBase}.desktop" \
      "$out/share/applications/${appId}.desktop" \
      --replace-fail "/usr/bin/${upstreamBin}" "$out/bin/brave"
    substituteInPlace "$out/share/gnome-control-center/default-apps/${fileBase}.xml" \
      --replace-fail /opt/brave.com "$out/opt/brave.com"
    substituteInPlace "$out/opt/brave.com/${optName}/default-app-block" \
      --replace-fail /opt/brave.com "$out/opt/brave.com"

    for icon in 16 24 32 48 64 128 256; do
      if [ -f "$out/opt/brave.com/${optName}/product_logo_''${icon}.png" ]; then
        mkdir -p "$out/share/icons/hicolor/''${icon}x''${icon}/apps"
        ln -s "$out/opt/brave.com/${optName}/product_logo_''${icon}.png" \
          "$out/share/icons/hicolor/''${icon}x''${icon}/apps/${fileBase}.png"
      fi
    done

    rm -f "$out/opt/brave.com/${optName}/libvulkan.so.1"
    ln -s "${lib.getLib pkgs.vulkan-loader}/lib/libvulkan.so.1" \
      "$out/opt/brave.com/${optName}/libvulkan.so.1"

    ln -sf "${pkgs.xdg-utils}/bin/xdg-settings" "$out/opt/brave.com/${optName}/xdg-settings"
    ln -sf "${pkgs.xdg-utils}/bin/xdg-mime" "$out/opt/brave.com/${optName}/xdg-mime"

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${rpath}"
      --prefix PATH : "${binpath}"
      --suffix PATH : "${
        lib.makeBinPath [
          pkgs.xdg-utils
          pkgs.coreutils
        ]
      }"
      --set CHROME_WRAPPER brave
      --add-flags "--enable-features=${lib.strings.concatStringsSep "," enableFeatures}\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+,WaylandWindowDecorations}}"
      --add-flags "--disable-features=${lib.strings.concatStringsSep "," disableFeatures}"
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--enable-wayland-ime=true}}"
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto}}"
    )
  '';

  installCheckPhase = ''
    runHook preInstallCheck

    "${stdenv.shell}" -n "$out/bin/brave"
    HOME="$TMPDIR" "$out/bin/brave" --version | grep -Fq "${version}"
    "$out/opt/brave.com/${optName}/${innerBinary}" --version | grep -Fq "${version}"

    runHook postInstallCheck
  '';

  meta = {
    homepage = "https://brave.com/";
    description = "Privacy-oriented browser for Desktop and Laptop computers";
    license = lib.licenses.mpl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "brave";
  };
}
