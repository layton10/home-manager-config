{ fetchurl, sweethome3d }:

let
  version = "7.5";
  rev = "d191abb6de8860f2577e4f89981d7947eb2cd76c";
in
sweethome3d.overrideAttrs (old: {
  inherit version;
  src = fetchurl {
    name = "sweethome3d-wayland-${rev}.tar.gz";
    url = "https://codeload.github.com/NaharEmet/sweethome3d-7.5-wayland-patch/tar.gz/${rev}";
    hash = "sha256-petqV0Y2Vf3vX/HTYi65cQvPcGLjLpPaRlEoyfXvb9I=";
  };

  # The remaining upstream patches target macOS or 7.6's SourceForge integration.
  patches = [ ];
  postPatch = ''
    # Always compile the fork from source.
    rm -f build/SweetHome3D.jar
  '' + builtins.replaceStrings [ "rm -r src/com/sm" ] [ "rm -rf src/com/sm" ] old.postPatch;

  # Nixpkgs interpolates the original version into both the copy and launch commands.
  installPhase = builtins.replaceStrings
    [ "SweetHome3D-${old.version}.jar" "-jar $out/share/java/" ]
    [ "SweetHome3D-${version}.jar" "-Dswing.defaultlaf=javax.swing.plaf.metal.MetalLookAndFeel -jar $out/share/java/" ]
    old.installPhase;
})
