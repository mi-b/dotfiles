{
  config,
  lib,
  pkgs,
  ...
}:

let
  steamPackage = pkgs.steam.override {
    buildFHSEnv =
      args:
      pkgs.buildFHSEnv (
        args
        // {
          # NixOS keeps timezone data under /etc; other distributions use /usr/share.
          extraBwrapArgs = map (
            arg:
            if arg == "--bind /etc/zoneinfo /usr/share/zoneinfo" then
              "--ro-bind /usr/share/zoneinfo /usr/share/zoneinfo"
            else
              arg
          ) args.extraBwrapArgs;
        }
      );
  };
  steam = config.lib.nixGL.wrap steamPackage;
in
{
  options.gaming.steam.enable = lib.mkEnableOption "Steam";

  config = lib.mkIf config.gaming.steam.enable {
    home.packages = [
      steam
    ];

    xdg.desktopEntries.steam = {
      name = "Steam";
      comment = "Manage and play games on Steam";
      exec = "${lib.getExe steam} %U";
      icon = "steam";
      terminal = false;
      categories = [ "Game" ];
      mimeType = [
        "x-scheme-handler/steam"
        "x-scheme-handler/steamlink"
      ];
    };
  };
}
