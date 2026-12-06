# Nautilus: GNOME's file manager. Runs standalone on any Wayland desktop —
# GTK4/libadwaita, no gnome-shell needed — and pairs with
# gnome-control-center (../gnome-control-center/) if that's installed.
#
# gvfs makes the usual "places" work: trash, USB sticks, MTP phones, network
# shares (smb://, sftp://).
#
# tracker-miners powers the search box; Nautilus has no search without it.
# No autostart needed — D-Bus starts the indexer on demand.
#
# inode/directory is pointed at Nautilus so "open containing folder" and
# launcher folder entries land there.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.nautilus pkgs.gvfs pkgs.tracker-miners ];

    xdg.mimeApps = {
      enable = true;
      defaultApplications."inode/directory" = [ "org.gnome.Nautilus.desktop" ];
    };
  };
}
