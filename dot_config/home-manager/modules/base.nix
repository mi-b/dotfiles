{ nixgl, ... }:

{

  home.stateVersion = "24.11";

  programs.home-manager.enable = true;

  nixpkgs.config.allowUnfree = true;

  # Also expose the config to standalone nix commands (nix run, nix shell, etc.)
  xdg.configFile."nixpkgs/config.nix".text = "{ allowUnfree = true; }\n";

  # Enable generic Linux desktop integration: appends ~/.nix-profile/share to
  # XDG_DATA_DIRS so the desktop environment discovers .desktop files, icons,
  # and MIME types from Nix-installed GUI applications.
  targets.genericLinux = {
    enable = true;

    nixGL.packages = nixgl.packages;
    nixGL.defaultWrapper = "nvidia";
    nixGL.offloadWrapper = "nvidiaPrime";
    nixGL.installScripts = [ "nvidia" ];
    nixGL.vulkan.enable = true;
  };

  home.sessionPath = [
    "$HOME/bin"
    "$HOME/.local/bin"
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    LANG = "en_GB.UTF-8";
    NIX_PATH = "";
  };

  fonts.fontconfig.enable = true;

  catppuccin = {
    enable = true;
    autoEnable = true;
    flavor = "mocha";
    accent = "blue";
    nvim.enable = false;
    # Catppuccin's Hyprland module injects its own colour variables via
    # require('themes.catppuccin').  Mocha colours are applied manually
    # throughout the Hyprland, waybar, and wofi settings instead.
    hyprland.enable = false;
    # Upstream theme still uses the deprecated gui.authorColors key, which
    # makes lazygit try to migrate a read-only store file. Inlined in lazygit.nix.
    lazygit.enable = false;
  };
}
