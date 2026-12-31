# Helium's own release build, repackaged: it is ThinLTO and PGO optimised by its
# developers, and Chromium takes hours to compile.
{
  lib,
  stdenv,
  fetchurl,
  runCommand,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  gnupg,
  alsa-lib,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libGL,
  libgbm,
  libpulseaudio,
  libva,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  # Chromium switches, as for nixpkgs' browsers: "--enable-features=A,B --incognito"
  commandLineArgs ? "",
}:
let
  release = lib.importJSON ./release.json;
  tarball =
    {
      x86_64-linux = "x86_64_linux.tar.xz";
      aarch64-linux = "arm64_linux.tar.xz";
    }
    .${stdenv.hostPlatform.system} or (throw "helium: no build for ${stdenv.hostPlatform.system}");
  fetch =
    file:
    fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${release.version}/helium-${release.version}-${file}";
      hash = release.hashes.${file};
    };

  # Loaded with dlopen, so autoPatchelfHook can't see them
  runtimeLibs = [
    gtk3 # file dialogs, theme
    libGL
    libpulseaudio # sound
    libva # video decoding and encoding on the GPU
    pipewire # screen sharing
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "helium";
  inherit (release) version;
  src = fetch tarball;

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];
  # What the binaries link to
  buildInputs = [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libgbm
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    systemd
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontWrapGApps = true; # one wrapper, below

  # Left out: the shims for KDE's dialogs (they would pull in Qt), chromedriver,
  # and what is for other distributions
  installPhase = ''
    runHook preInstall
    rm libqt5_shim.so libqt6_shim.so chromedriver helium-wrapper apparmor.cfg
    install -Dm644 helium.desktop -t $out/share/applications
    install -Dm644 product_logo_256.png $out/share/icons/hicolor/256x256/apps/helium.png
    mkdir $out/opt
    cp -r . $out/opt/helium
    runHook postInstall
  '';

  # A shell wrapper, so gappsWrapperArgs+=(--run '…') works in an override
  postFixup = ''
    makeShellWrapper $out/opt/helium/helium $out/bin/helium \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --set CHROME_WRAPPER helium \
      --set CHROME_VERSION_EXTRA NixOS \
      --add-flags ${lib.escapeShellArg commandLineArgs}
  '';

  passthru.tests = {
    # Signed by Helium's key, the one in this repository
    signature =
      runCommand "helium-signature-${finalAttrs.version}" { nativeBuildInputs = [ gnupg ]; }
        ''
          gpg --homedir . --dearmor -o key.gpg ${./signing-key.asc}
          gpgv --keyring ./key.gpg ${fetch "${tarball}.asc"} ${finalAttrs.src}
          touch $out
        '';
    # Starts, and runs a page
    page =
      runCommand "helium-page-${finalAttrs.version}" { nativeBuildInputs = [ finalAttrs.finalPackage ]; }
        ''
          export HOME=$PWD
          helium --headless --no-sandbox --dump-dom \
            'data:text/html,<script>document.write("6 x 7 = " + 6 * 7)</script>' | tee page.html
          grep "6 x 7 = 42" page.html
          touch $out
        '';
  };

  meta = {
    description = "Private, fast, and honest web browser based on Chromium";
    homepage = "https://helium.computer";
    changelog = "https://github.com/imputnet/helium-linux/releases/tag/${finalAttrs.version}";
    license = with lib.licenses; [
      gpl3Only
      bsd3
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "helium";
  };
})
