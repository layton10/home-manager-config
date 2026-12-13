{ pkgs }:

let
  qtEnv = with pkgs.qt6; env "qbz-qt-sdk" [
    qtdeclarative
    qtsvg
    qtwayland
    qtshadertools
  ];

  runtimeLibs = with pkgs; [
    libjack2
  ];

  runtimeBins = with pkgs; [
    pipewire
    pulseaudio
    xdg-utils
  ];

in

pkgs.rustPlatform.buildRustPackage {
  pname = "qbz";
  version = "2.1.2";

  src = ./qbz-main;

  cargoRoot = "crates";
  buildAndTestSubdir = "crates";

  cargoLock = {
    lockFile = ./qbz-main/crates/Cargo.lock;
  };

  cargoBuildFlags = [
    "--locked"
    "-p"
    "qbz-qt"
  ];

  nativeBuildInputs = with pkgs; [
    pkg-config
    cmake
    clang
    nasm
    python3
    qtEnv
    qt6.wrapQtAppsHook
  ];

  buildInputs = with pkgs; [
    qtEnv
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtsvg
    qt6.qtwayland
    alsa-lib
    dbus
    openssl
    libxkbcommon
    libglvnd
    wayland
    vulkan-headers
    zlib
  ] ++ runtimeLibs;

  LIBCLANG_PATH =
    "${pkgs.llvmPackages.libclang.lib}/lib";

  QBZ_PREBUILT_SHADERS = "1";

  dontUseCmakeConfigure = true;
  dontCargoUseSystemLibs = true;
  doCheck = false;

  preBuild = ''
    export QMAKE="${qtEnv}/bin/qmake"
    export PATH="${qtEnv}/bin:${qtEnv}/libexec:$PATH"
    export CMAKE_PREFIX_PATH="${qtEnv}:$CMAKE_PREFIX_PATH"
  '';

  postInstall = ''
    install -Dm644 packaging/linux/qbz.desktop \
      "$out/share/applications/com.blitzfc.qbz.desktop"

    substituteInPlace \
      "$out/share/applications/com.blitzfc.qbz.desktop" \
      --replace-fail "/usr/bin/qbz" "$out/bin/qbz"

    for size in 32 48 64 128 256 512; do
      install -Dm644 \
        "packaging/icons/''${size}x''${size}.png" \
        "$out/share/icons/hicolor/''${size}x''${size}/apps/qbz.png"
    done

    install -Dm644 LICENSE \
      "$out/share/licenses/qbz/LICENSE"

    cp -r licenses \
      "$out/share/licenses/qbz/third-party"
  '';

  preFixup = ''
    qtWrapperArgs+=(
      --prefix PATH : ${pkgs.lib.makeBinPath runtimeBins}
      --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath runtimeLibs}
    )
  '';

  meta = with pkgs.lib; {
    description = "Native hi-fi Qobuz desktop player";
    homepage = "https://qbz.lol";
    license = licenses.mit;
    mainProgram = "qbz";
    platforms = platforms.linux;
  };
}
