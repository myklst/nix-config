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
  };
}
