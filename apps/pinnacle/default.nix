{ config, lib, pkgs, pkgs-unstable, ... }:
let
  python = pkgs.python3.withPackages (ps: [ ps.tomlkit ]);
  # spawn_once keys on argv[0], so each panel needs its own executable.
  panel = role: pkgs.writeShellScript "pinnacle-panel-${role}" ''
    exec ${python}/bin/python ${./panel.py} ${role} "$@"
  '';
in
{
  options.apps.pinnacle.enable = lib.mkEnableOption "Pinnacle Lua desktop";
  config = lib.mkIf config.apps.pinnacle.enable {
    home.packages = [ pkgs-unstable.pinnacle ];
    xdg.configFile = {
      "pinnacle/pinnacle.toml".text = ''
        run = ["lua", "init.lua", "${panel "primary"}", "${panel "secondary"}"]
      '';
      "pinnacle/init.lua".source = ./init.lua;
      "pinnacle/py-calculator.nix".source = ../mango/config/src/scratchpads/py-calculator.nix;
    };
  };
}
