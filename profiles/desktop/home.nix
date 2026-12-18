{
  config,
  pkgs,
  pkgs-unstable,
  pkgs-stable,
  lib,
  nixpkgs,
  inputs,
  ...
}:

{

  # imports = [ (import ./import-tree ./modules) ];
  imports = [
    ../../apps
    ../../modules/gaming
    ../../modules/music
    ../../modules/homelinks
    ../../modules/impermanence
    ../common
  ];

  home.username = "layton";
  home.homeDirectory = "/home/${config.home.username}";

  programs.home-manager = {
    enable = true;
  };

  homelinks = {
    enable = true;

    drive = "/mnt/tsb-2tb";

    dirs = [
      "app-data"
      "apps"
      "documents"
      "media"
      "music"
      "pictures"
      "projects"
      "school"
      "scripts"
      "videos"
      "notes"
      "cad"
    ];
  };

  apps = {
    btop.enable = true;
    git.enable = true;
    mango.enable = true;
    pinnacle.enable = true;
    mpv.enable = true;
    neovim = {
      enable = true;
      gui.enable = true;
    };
    nh.enable = true;
    qbz.enable = true;
    udiskie.enable = true;
    wezterm.enable = true;
    zathura.enable = true;
    shell = {
      bash.enable = true;
      zsh.enable = true;
    };
  };

  home.packages = [
    #Apps
    pkgs.digital
    pkgs.discord
    pkgs-stable.supercell-wx
    (pkgs.callPackage ../../pkgs/sweethome3d { })
    pkgs.voicebox

    pkgs.rnote
    pkgs.wofi
    pkgs.inkscape
    pkgs.blender
    pkgs.freetube
    pkgs.kicad
    pkgs.ltspice
    pkgs.matlab
    pkgs.foliate
    pkgs-stable.spyder
    pkgs.zennotes-desktop
    pkgs.gimp
    pkgs-stable.freecad
    #Utils
    pkgs.qjackctl
    pkgs.swh_lv2
    pkgs.fastfetch
    pkgs.wineWow64Packages.base
    pkgs.winetricks
    pkgs.nwg-look
    pkgs.firefox
  ];

  home.persistence = {
    link = {
      dir = [
      
      "downloads"
      "persistent"

      ".ssh"
      #move to nixos
      ".kodi"
      ".MathWorks"
      ".matlab"
      ".MATLABConnector"
      ".MakeMKV"

      ".local/share/ltspice"
      ".local/share/Supercell Wx"
      ".local/share/com.github.johnfactotum.Foliate"
      ".local/share/matlab"
      ".local/share/QElectroTech"


      ".config/blender"
      ".config/discord"
      ".config/inkscape"
      ".config/Freetube"
      ".config/kicad"
      ".config/Mullvad VPN"
      ".config/xfce4/xfconf/xfce-perchannel-xml"
      ".config/BraveSoftware/Brave-Origin"
      ".config/dconf"
      ".config/xournalpp"
      ".config/openrazer"

      ".cache/com.github.johnfactotum.Foliate"
      
      ];
      file = [
        ".config/matlab/nix.sh"
      ];
    };
    bind.dir = [];
  };
  home.stateVersion = "26.05";
}
