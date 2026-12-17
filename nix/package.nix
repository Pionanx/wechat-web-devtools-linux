{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  wrapGAppsHook3,
  coreutils,
  diffutils,
  gnugrep,
  gnused,
  gsettings-desktop-schemas,
  glib,
  gtk3,
  # Electron / Chromium runtime dependencies
  alsa-lib,
  at-spi2-atk,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  libxshmfence,
  libxkbfile,
  nspr,
  nss,
  pango,
  pciutils,
  pipewire,
  speechd-minimal,
  systemd,
  vulkan-loader,
  # Native Node modules
  libkrb5,
  openssl,
  zlib,
}:

let
  electronLibs = [
    alsa-lib
    at-spi2-atk
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libxshmfence
    libxkbfile
    nspr
    nss
    pango
    pciutils
    pipewire
    speechd-minimal
    systemd
    vulkan-loader
  ];

  # Some libraries are loaded with dlopen() rather than DT_NEEDED, so they
  # must be added to the RUNPATH explicitly (including libGL for Electron).
  electronLibPath = lib.makeLibraryPath (electronLibs ++ [ stdenv.cc.cc.lib ]);

  runtimePath = lib.makeBinPath [
    coreutils
    diffutils
    gnugrep
    gnused
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "wechat-devtools";
  version = "2.02.2612010-1";

  src = fetchurl {
    url = "https://github.com/msojocs/wechat-web-devtools-linux/releases/download/v${finalAttrs.version}/WeChat_Dev_Tools_v${finalAttrs.version}_x86_64_linux.tar.gz";
    hash = "sha256-4q6fC56A1jloKLYHpc5PCwdtUpHjXunwekTtftsFP/4=";
  };

  sourceRoot = "WeChat_Dev_Tools_v${finalAttrs.version}_x86_64_linux";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    copyDesktopItems
    wrapGAppsHook3
  ];

  buildInputs = [
    gsettings-desktop-schemas
    glib
    gtk3
    stdenv.cc.cc.lib
  ]
  ++ electronLibs
  ++ [
    # Native Node modules shipped inside resources/app.asar.unpacked
    libkrb5
    openssl
    zlib
  ];

  # Keep $ORIGIN so bundled Electron libraries (e.g. libffmpeg.so) are found.
  appendRunpaths = [
    "$ORIGIN"
    electronLibPath
  ];

  # Don't fail on optional libraries that are only relevant on other distros.
  autoPatchelfIgnoreMissingDeps = [
    "libcuda.so.1"
    "libgconf-2.so.4"
    "libudev.so.0"
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontWrapGApps = true;
  strictDeps = true;

  desktopItems = [
    (makeDesktopItem {
      name = "wechat-devtools";
      desktopName = "WeChat Dev Tools";
      genericName = "WeChat Mini Program IDE";
      comment = "The development tools for wechat projects";
      exec = "wechat-devtools %U";
      icon = "wechat-devtools";
      categories = [
        "Development"
        "WebDevelopment"
        "IDE"
      ];
      terminal = false;
      startupWMClass = "wechat-devtools";
      mimeTypes = [ "x-scheme-handler/wechatide" ];
      extraConfig = {
        "Name[zh_CN]" = "微信开发者工具";
        "Comment[zh_CN]" = "提供微信开发相关项目的开发IDE支持";
      };
    })
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/wechat-devtools" "$out/bin"
    cp -a . "$out/lib/wechat-devtools/"

    # The launcher scripts assume bin/, electron/ and resources/ are siblings.
    patchShebangs --build "$out/lib/wechat-devtools/bin"

    # Use nixpkgs' Vulkan loader so the system's ICDs are picked up.
    rm -f "$out/lib/wechat-devtools/electron/libvulkan.so.1"
    ln -s "${lib.getLib vulkan-loader}/lib/libvulkan.so.1" "$out/lib/wechat-devtools/electron/libvulkan.so.1"

    for size in 16x16 32x32 48x48 64x64 96x96 128x128 256x256 512x512; do
      install -Dm644 ${../res/icons}/$size.png "$out/share/icons/hicolor/$size/apps/wechat-devtools.png"
    done

    gappsWrapperArgsHook

    makeWrapper "$out/lib/wechat-devtools/bin/wechat-devtools" "$out/bin/wechat-devtools" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "${runtimePath}"

    makeWrapper "$out/lib/wechat-devtools/bin/wechat-devtools-cli" "$out/bin/wechat-devtools-cli" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "${runtimePath}"

    makeWrapper "$out/lib/wechat-devtools/bin/wechatide" "$out/bin/wechatide" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "${runtimePath}"

    runHook postInstall
  '';

  meta = {
    description = "WeChat DevTools for Linux";
    homepage = "https://github.com/msojocs/wechat-web-devtools-linux";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "wechat-devtools";
  };
})
