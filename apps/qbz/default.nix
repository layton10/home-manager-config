{
  config,
  pkgs-unstable,
  lib,
  ...
}:

let
  qbz = import ../../pkgs/qbz {
    pkgs = pkgs-unstable;
  };
in
{
  options.apps.qbz = {
    enable = lib.mkEnableOption "qbz config";
  };

  config = lib.mkIf config.apps.qbz.enable {

    home.packages = [
      qbz
    ];

    xdg.configFile."pipewire/client.conf.d/99-qbz-bitperfect-ii.conf".text = ''
      stream.rules = [
        {
          matches = [
            { application.process.binary = "qbz" }
            { application.name = "PipeWire ALSA [qbz]" }
          ]
          actions = {
            update-props = {
              resample.disable = true,
              channelmix.disable = true
            }
          }
        }
      ]
    '';

    home.persistence.link.dir = [
      ".local/share/qbz"
      ".config/qbz"
    ];
  };
}
