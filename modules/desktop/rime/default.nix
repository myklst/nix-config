# RIME Chinese input method, running on fcitx5. The schema is mixed
# wubi+pinyin (wubi_pinyin): type with wubi, and characters whose wubi code
# you don't remember can be typed in pinyin directly; candidates show the
# wubi code of each character.
#
# Linux desktop only, so it lives in desktop/. The Mac edition of RIME is
# called Squirrel, not in nixpkgs; Mac colleagues install it themselves.
#
# fcitx5 is started by niri at login (spawn-at-startup in
# ../niri/niri.kdl); Ctrl+Space toggles between English and Chinese.
#
# The whole set uses stable-channel packages instead of unstable like the
# other desktop apps: home-manager generates fcitx5's GTK module cache with
# the stable channel's gtk3, and mixing in an unstable module fails with
# "GLib version too old" during activation. fcitx5 draws its candidate window
# with cairo and doesn't load mesa, so the channel issue described in
# ../ghostty/ doesn't apply here.
{
  homeModules.desktop = { pkgs, ... }: {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        # rime-data already ships the wubi (rime-wubi) and pinyin (Luna Pinyin)
        # schemas, nothing extra to install.
        addons = [ pkgs.fcitx5-rime ];
        # niri speaks the native Wayland input method protocol, so apps go
        # through it directly; the legacy GTK_IM_MODULE / QT_IM_MODULE
        # environment variables are deliberately not set.
        waylandFrontend = true;

        # Input method list: English keyboard plus RIME, Ctrl+Space switches
        # between the two.
        settings.inputMethod = {
          GroupOrder."0" = "Default";
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "rime";
          };
          "Groups/0/Items/0".Name = "keyboard-us";
          "Groups/0/Items/1".Name = "rime";
        };
      };
    };

    # RIME's default schema list is pinyin only; this swaps in mixed
    # wubi+pinyin. After editing this file, click "Redeploy" in fcitx5's tray
    # menu for it to take effect.
    xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
      patch:
        schema_list:
          - schema: wubi_pinyin
    '';
  };
}
