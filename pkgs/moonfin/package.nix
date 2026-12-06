{
  lib,
  stdenv,
  flutter347,
  fetchFromGitHub,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  libarchive,
  libepoxy,
  mpv-unwrapped,
  webkitgtk_4_1,
}:
flutter347.buildFlutterApplication (finalAttrs: {
  pname = "moonfin";
  version = "3.1.1";

  src = fetchFromGitHub {
    owner = "Moonfin-Client";
    repo = "Moonfin-Core";
    tag = finalAttrs.version;
    hash = "sha256-bMuiuYT0ApAocs4dIunmkZzCDVJsXWczFYnOJulyZYY=";
  };

  pubspecLock = lib.importJSON ./pubspec.lock.json;

  gitHashes = {
    background_downloader = "sha256-4EGBC6cyOAmK9BLs4B9iYmeYuzmoIAQHuepr4PzRguE=";
    media_kit_libs_windows_video = "sha256-MS8m832MAQoH7VAyOxmpHUEgJcC13kT1ysIfb1/tTrI=";
    media_kit_video = "sha256-MS8m832MAQoH7VAyOxmpHUEgJcC13kT1ysIfb1/tTrI=";
  };

  customSourceBuilders = {
    media_kit_video =
      { version, src, ... }:
      stdenv.mkDerivation {
        pname = "media_kit_video";
        inherit version src;
        inherit (src) passthru;

        # pkg_check_modules also asks for the private requirements of mpv,
        # such as libass, which a shared libmpv does not need.
        postPatch = ''
          substituteInPlace "${src.passthru.packageRoot}/linux/CMakeLists.txt" \
            --replace-fail 'pkg_check_modules(mpv IMPORTED_TARGET mpv)' 'cmake_pkg_config(IMPORT mpv REQUIRED)' \
            --replace-fail 'target_compile_options(''${PLUGIN_NAME} PRIVATE "''${mpv_CFLAGS_OTHER}")' "" \
            --replace-fail '"''${mpv_INCLUDE_DIRS}"' ""
        '';

        dontBuild = true;
        installPhase = ''
          runHook preInstall
          cp -r . "$out"
          runHook postInstall
        '';
      };
  };

  # The channel that has no updater of its own.
  flutterBuildFlags = [ "--dart-define=DISTRIBUTION_CHANNEL=linux_aur" ];

  nativeBuildInputs = [ copyDesktopItems ];

  buildInputs = [
    alsa-lib
    libarchive
    libepoxy
    mpv-unwrapped
    webkitgtk_4_1
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "org.moonfin.linux";
      desktopName = "Moonfin";
      comment = "Jellyfin & Emby media client";
      exec = "moonfin %U";
      icon = "org.moonfin.linux";
      categories = [
        "AudioVideo"
        "Video"
      ];
      startupWMClass = "org.moonfin.linux";
      mimeTypes = [ "x-scheme-handler/moonfin" ];
    })
  ];

  postInstall = ''
    install -Dm644 assets/icons/moonfin.png \
      $out/share/icons/hicolor/512x512/apps/org.moonfin.linux.png
  '';

  meta = {
    description = "Client for Jellyfin, Emby and Plex media servers";
    homepage = "https://moonfin.io/";
    changelog = "https://github.com/Moonfin-Client/Moonfin-Core/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    maintainers = [ ];
    mainProgram = "moonfin";
    platforms = lib.platforms.linux;
  };
})
