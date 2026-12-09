{ config, pkgs, ... }:

let
  isHyprland = config.host.wm == "hyprland";

  wrappedKitty = config.lib.nixGL.wrap pkgs.kitty;

  # When the host NVIDIA driver is updated, nixGL's pinned driver libraries no
  # longer match and kitty dies silently. Shout about it instead.
  kittyLauncher = pkgs.writeShellScript "kitty" ''
    log=$(${pkgs.coreutils}/bin/mktemp -t kitty-stderr.XXXXXX)
    trap '${pkgs.coreutils}/bin/rm -f "$log"' EXIT

    ${wrappedKitty}/bin/kitty "$@" 2> >(${pkgs.coreutils}/bin/tee "$log" >&2)
    status=$?
    wait

    if [ "$status" -ne 0 ] && ${pkgs.gnugrep}/bin/grep -qE 'EGL|GLFW|OpenGL' "$log"; then
      host=$(${pkgs.gnugrep}/bin/grep -oE '[0-9]+\.[0-9]+\.[0-9]+' /proc/driver/nvidia/version 2>/dev/null | ${pkgs.coreutils}/bin/head -1)
      pinned=$(${pkgs.gnugrep}/bin/grep -oE 'nixGLNvidia-[0-9.]+' ${wrappedKitty}/bin/kitty | ${pkgs.coreutils}/bin/head -1)
      ${pkgs.libnotify}/bin/notify-send -u critical -a kitty \
        "kitty failed to start: GL driver mismatch" \
        "Host driver: ''${host:-unknown}, nixGL: ''${pinned#nixGLNvidia-}. Reboot if needed, then run: chezmoi apply (Super+T for a terminal)."
    fi
    exit "$status"
  '';
in
{
  programs.kitty = {
    enable = true;
    # nixGL wrapper required on non-NixOS to expose host GL/EGL drivers.
    package = pkgs.symlinkJoin {
      name = "kitty-nixgl";
      paths = [ wrappedKitty ];
      meta.mainProgram = "kitty";
      postBuild = ''
        rm $out/bin/kitty
        ln -s ${kittyLauncher} $out/bin/kitty
      '';
    };

    font = {
      name = "FiraCode Nerd Font";
      size = 12.0;
    };

    shellIntegration.mode = null;

    settings = {
      hide_window_decorations = isHyprland;
      window_padding_width = 5;
      confirm_os_window_close = "-1 count-background";

      scrollback_lines = 50000;

      enable_audio_bell = false;
      visual_bell_duration = "0.1";
      visual_bell_color = "#333333";

      clipboard_control = "write-clipboard read-clipboard";
    };

    extraConfig = ''
      # Home Manager forces no-rc when using shellIntegration.mode.
      # We need prompt-aware shell integration without cursor shape changes.
      shell_integration no-cursor
    '';

    keybindings = {
      "kitty_mod+right" = "next_window";
      "kitty_mod+left" = "next_window";
      "kitty_mod+up" = "next_tab";
      "kitty_mod+down" = "previous_tab";
      "ctrl+shift+b" = "launch --type=os-window --cwd=current";
    };
  };
}
