# Cursor theme. Without one installed, niri cannot load any cursor shape at
# all — the journal fills with "error loading xcursor default@48: no default
# icon" for every name (pointer, text, crosshair, the resize handles), and it
# falls back to its built-in bitmap: the screenshot region picker shows no
# crosshair, window edges no resize arrows. The package was never in the
# profile (the hicolor/locolor stubs there have no cursors), so nothing
# was found.
#
# Adwaita, because this desktop already speaks GNOME (Nautilus,
# portal-gnome, Noctalia). Two hooks make it visible:
#   - XCURSOR_THEME for programs started with the session environment;
#   - ~/.local/share/icons/default/index.theme (Inherits=Adwaita) as the
#     answer for "default", the theme libXcursor asks for when
#     XCURSOR_THEME is unset.
# No path wiring needed: home-manager's XCURSOR_PATH already lists
# ~/.local/share/icons and the profile's share/icons.
#
# Takes effect for niri after the next logout/login (it reads the theme at
# startup); verify with `journalctl --user -u niri | grep "no default icon"`.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.adwaita-icon-theme ];

    home.sessionVariables = {
      XCURSOR_THEME = "Adwaita";
      XCURSOR_SIZE = "24";
    };

    xdg.dataFile."icons/default/index.theme".text = ''
      [Icon Theme]
      Name=Default
      Comment=Fallback cursor theme, inheriting Adwaita
      Inherits=Adwaita
    '';
  };
}
