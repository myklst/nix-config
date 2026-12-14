# Nautilus: GNOME's file manager. Runs standalone on any Wayland desktop —
# GTK4/libadwaita, no gnome-shell needed — and pairs with
# gnome-control-center (../gnome-control-center/) if that's installed.
#
# gvfs makes the usual "places" work: trash, USB sticks, MTP phones, network
# shares (smb://, sftp://).
#
# tracker-miners powers the search box; Nautilus has no search without it.
# No autostart needed — D-Bus starts the indexer on demand. Upstream renamed
# the package to LocalSearch; nixpkgs 26.11 has the new name, older consumer
# channels (a colleague still on 25.05) still the old one — take whichever
# exists.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [
      pkgs.nautilus
      pkgs.gvfs
      (if pkgs ? localsearch then pkgs.localsearch else pkgs.tracker-miners)
    ];

    # "Open containing folder" and launcher folder entries land in Nautilus.
    xdg.mimeApps = {
      enable = true;
      defaultApplications."inode/directory" = [ "org.gnome.Nautilus.desktop" ];
    };

    # "Show in folder" in a browser's download list doesn't spawn Nautilus
    # directly — it asks D-Bus to do it, through the standard
    # org.freedesktop.FileManager1 interface the package ships a service file
    # for. Neither machine's system bus scans the Nix home profile for service
    # files (the Ubuntu VM's D-Bus only looks at its own directories; on the
    # NixOS box the home profile isn't in the system bus's search path either),
    # so without the links below the call dies with ServiceUnknown and nothing
    # opens at all. (Chrome tries the portal's OpenURI.OpenDirectory first,
    # but that interface isn't exported here — xdg-portal/ routes nothing to
    # AppChooser — so it always falls back to FileManager1.) ~/.local/share is
    # always searched, no environment needed; same trick as ../../xdg-portal/.
    xdg.dataFile = {
      "dbus-1/services/org.freedesktop.FileManager1.service".source =
        "${pkgs.nautilus}/share/dbus-1/services/org.freedesktop.FileManager1.service";
      "dbus-1/services/org.gnome.Nautilus.service".source =
        "${pkgs.nautilus}/share/dbus-1/services/org.gnome.Nautilus.service";
    };
  };
}
