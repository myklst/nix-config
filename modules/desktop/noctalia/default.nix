# Noctalia Shell: the shell around niri, providing the status bar, launcher,
# notifications, lock screen and other UI. Built from the v5.0.1 tag of its
# own repository (version pinned in ../../../flake.nix's inputs).
#
# The values below are only "initial values at boot"; changing them in
# Noctalia's settings UI on the machine still works, and what you change is
# stored in ~/.local/state/noctalia/settings.toml, overriding what's written
# here. Where the options come from:
# https://docs.noctalia.dev/noctalia/configuration/
{ inputs, ... }:

{
  homeModules.desktop = {
    # Noctalia's official home-manager module; it writes the config file.
    imports = [ inputs.noctalia.homeModules.default ];

    programs.noctalia = {
      enable = true;

      settings = {
        # UI font, same as the system default sans font (see ../fonts/noto-cjk/).
        shell.font_family = "Noto Sans CJK SC";

        theme = {
          # Dark. Use "auto" to follow sunrise/sunset.
          mode = "dark";

          # Where the colors come from: "builtin" uses Noctalia's built-in
          # palettes. Switch to "wallpaper" to derive colors from the current
          # wallpaper; every wallpaper change re-themes the whole UI.
          source = "builtin";

          # Built-in palette; Catppuccin is the community's most used one.
          # Others available: Ayu, Dracula, Eldritch, Gruvbox, Kanagawa,
          # Noctalia, Nord, Rosé Pine, Tokyo-Night.
          builtin = "Catppuccin";

          # Have Noctalia write these colors into other programs' configs too.
          # Only niri is enabled here: it generates ~/.config/niri/noctalia.kdl,
          # which niri pulls in via include (see the top of ../niri/niri.kdl),
          # so window borders and the focus ring share the palette with the
          # status bar.
          templates = {
            enable_builtin_templates = true;
            builtin_ids = [ "niri" ];
          };
        };

        # Idle actions: lock after 10 minutes of inactivity, turn the
        # monitors off after 11 (they wake on input). Upstream ships both
        # disabled; a 2s fade overlay precedes each action — move the mouse
        # during it and the action is cancelled. Suspend is left out on
        # purpose (a plugged-in desk machine); to add it:
        #   idle.behavior.suspend = { timeout = 900; action = "lock_and_suspend"; };
        idle.behavior = {
          lock = {
            timeout = 600;
            action = "lock";
            enabled = true;
          };
          "screen-off" = {
            timeout = 660;
            action = "screen_off";
            enabled = true;
          };
        };

        # The blurred wallpaper behind the Mod+O overview is drawn by this
        # "backdrop" layer. niri needs a layer-rule that puts it in the
        # overview background; miss either side and there's nothing to see.
        backdrop.enabled = true;
      };
    };
  };
}
