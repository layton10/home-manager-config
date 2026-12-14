{
  description = "Voicebox AppImage Package";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    let
      overlay = final: prev: {
        voicebox =
          let
            pname = "voicebox";
            version = "0.7.3";

            src = final.fetchurl {
              url = "https://github.com/jamiepine/voicebox/releases/download/v${version}/Voicebox_${version}_amd64.AppImage";
              hash = "sha256-lxYKMJFrWOBgkqRTL5FSSyvYefhcU0AYrVAem3L9xMs=";
            };

            appimageTools = final.appimageTools;
            appimageContents = appimageTools.extractType2 {
              inherit pname version src;
            };
          in
          appimageTools.wrapType2 {
            inherit pname version src;

            extraPkgs =
              pkgs: with pkgs; [
                wayland
                alsa-lib
                openssl
                ffmpeg
                stdenv.cc.cc.lib
              ];

            extraInstallCommands = ''
              if [ -f "${appimageContents}/.DirIcon" ]; then
                install -m 444 -D "${appimageContents}/.DirIcon" \
                  $out/share/icons/hicolor/256x256/apps/voicebox.png
              fi

              mkdir -p $out/share/applications

              cat > $out/share/applications/voicebox.desktop <<EOF
              [Desktop Entry]
              Name=Voicebox
              GenericName=AI Voice Studio
              Exec=voicebox
              Icon=voicebox
              Type=Application
              Categories=AudioVideo;Audio;
              EOF
            '';
          };
      };
    in
    {
      overlays.default = overlay;

      packages = flake-utils.lib.eachSystem [ "x86_64-linux" ] (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ overlay ];
          };
        in
        {
          default = pkgs.voicebox;
          voicebox = pkgs.voicebox;
        }
      );
    };
}
