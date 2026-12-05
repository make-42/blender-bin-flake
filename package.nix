{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  zlib,
  ncurses,
  dbus,
  libuuid,
  libxcrypt-legacy,
  libGL,
  libglvnd,
  libxkbcommon,
  libdecor,
  wayland,
  vulkan-loader,
  xorg,
}:

let
  release = builtins.fromJSON (builtins.readFile ./version.json);
  inherit (release) version;
  series = lib.versions.majorMinor version;

  # Libraries Blender loads with dlopen() at runtime. autoPatchelfHook cannot
  # see these, so they are added to LD_LIBRARY_PATH in the wrapper.
  dlopenLibs = [
    libGL
    libglvnd
    libxkbcommon
    libdecor
    wayland
    vulkan-loader
    xorg.libX11
    xorg.libXi
    xorg.libXxf86vm
    xorg.libXfixes
    xorg.libXrender
    xorg.libXext
    xorg.libSM
    xorg.libICE
  ];
in
stdenv.mkDerivation {
  pname = "blender-bin";
  inherit version;

  src = fetchurl {
    url = "https://download.blender.org/release/Blender${series}/blender-${version}-linux-x64.tar.xz";
    inherit (release) hash;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    zlib
    ncurses
    dbus
    libuuid
    libxcrypt-legacy
  ] ++ dlopenLibs;

  # GPU compute libraries (CUDA, HIP, oneAPI) are provided by the host driver.
  autoPatchelfIgnoreMissingDeps = true;

  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec/blender $out/bin
    cp -r . $out/libexec/blender/

    makeWrapper $out/libexec/blender/blender $out/bin/blender \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (dlopenLibs ++ [ stdenv.cc.cc.lib ])}:/run/opengl-driver/lib

    install -Dm644 blender.desktop $out/share/applications/blender.desktop
    install -Dm644 blender.svg $out/share/icons/hicolor/scalable/apps/blender.svg
    install -Dm644 blender-symbolic.svg $out/share/icons/hicolor/symbolic/apps/blender-symbolic.svg

    runHook postInstall
  '';

  meta = {
    description = "3D creation suite (official binary release)";
    homepage = "https://www.blender.org";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "blender";
  };
}
