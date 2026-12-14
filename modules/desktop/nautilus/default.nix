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
  homeModules.desktop = { pkgs, lib, ... }: {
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
    # for. The VM's Ubuntu session bus never scans the Nix profile for
    # service files (it inherits Ubuntu's XDG_DATA_DIRS, set long before the
    # desktop is), so without the links below the call dies with
    # ServiceUnknown and nothing opens at all. On NixOS the profile is
    # scanned and the links are redundant — kept anyway: one mechanism on
    # both machines, and they are identical to what the profile would answer.
    # (Chrome reaches this interface through the portal's OpenURI daemon,
    # which routes it here — see ../../xdg-portal/.)
    # ~/.local/share is always searched, no environment needed.
    xdg.dataFile = {
      "dbus-1/services/org.freedesktop.FileManager1.service".source =
        "${pkgs.nautilus}/share/dbus-1/services/org.freedesktop.FileManager1.service";
      "dbus-1/services/org.gnome.Nautilus.service".source =
        "${pkgs.nautilus}/share/dbus-1/services/org.gnome.Nautilus.service";
    };

    # gvfs's own D-Bus services: gvfsd (the daemon behind trash://) and the
    # volume monitors behind the USB/SD/MTP "places". Same VM-bus blindness
    # as the two links above. Loading the GIO modules themselves is each
    # machine's own job — GIO_EXTRA_MODULES is session-wide: NixOS machines
    # get it from services.gvfs, the VM exports it in .zprofile before
    # exec'ing niri (see ../../local/kvm-ubuntu/).
    xdg.dataFile = lib.listToAttrs (map
      (name: lib.nameValuePair "dbus-1/services/${name}" {
        source = "${pkgs.gvfs}/share/dbus-1/services/${name}";
      })
      [
        "org.gtk.vfs.Daemon.service"
        "org.gtk.vfs.Metadata.service"
        "org.gtk.vfs.AfcVolumeMonitor.service"
        "org.gtk.vfs.GPhoto2VolumeMonitor.service"
        "org.gtk.vfs.MTPVolumeMonitor.service"
        "org.gtk.vfs.UDisks2VolumeMonitor.service"
      ]);
  };
}
