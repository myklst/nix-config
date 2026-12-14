# xdg-desktop-portal: when a program wants to take a screenshot, record the
# screen or share it, it doesn't touch the desktop directly — it asks through
# this. Regular and sandboxed programs can only take screenshots through it
# on Wayland — no portal, no screenshots for them. Teams and friends also
# rely on its screencast interface during meetings. (grim is the exception:
# it talks to niri's wlr-screencopy directly, no portal involved,
# see ../screenshots/.)
#
# Backend is xdg-desktop-portal-gnome: niri itself implements the GNOME
# screenshot and screencast interfaces it needs
# (org.gnome.Shell.Screenshot, org.gnome.Mutter.ScreenCast), which is niri's
# officially recommended pairing. Only screenshot, screencast (and the
# confirmation dialog screenshots need) are routed to it; other interfaces
# (file choosers, notifications, ...) are not configured, so the uninstalled
# GNOME bits don't get pulled in.
#
# This machine isn't NixOS, and Ubuntu's D-Bus and systemd only look at their
# own directories, blind to Nix-installed services. So below the service
# files are linked into ~/.local/share/dbus-1/services and
# ~/.config/systemd/user, and as soon as a program asks for a screenshot,
# D-Bus can start the portal.
#
# The backend is a GTK4 program and loads mesa, so it has to come from the
# same channel as mesa — unstable (reason in ../ghostty/). The portal itself
# draws no UI, the stable build shipped by home-manager's module is fine.
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, lib, ... }:
    let
      unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      portal = pkgs.xdg-desktop-portal;
      gnome = unstable.xdg-desktop-portal-gnome;
    in
    {
      xdg.portal = {
        enable = true;
        extraPortals = [ gnome ];
        config.niri = {
          default = [ "none" ];
          "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
          "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
          # The screenshot interface needs an Access backend to appear at all;
          # it's what shows the "allow this app to take screenshots?" dialog.
          "org.freedesktop.impl.portal.Access" = [ "gnome" ];
          # File chooser: same backend, no extra dependencies — gives apps a
          # native open/save dialog instead of each toolkit's fallback.
          "org.freedesktop.impl.portal.FileChooser" = [ "gnome" ];
          # AppChooser is the backend behind the portal's OpenURI interface.
          # Chrome's "Show in folder" prefers it (OpenDirectory): the portal
          # daemon then opens the folder through org.freedesktop.FileManager1
          # from its own clean environment. Without this line OpenURI isn't
          # exported at all, and Chrome falls back to spawning `xdg-open` as
          # a child — which inherits the LD_LIBRARY_PATH that Chrome's
          # nixpkgs wrapper sets (a long list of Chrome's own libraries), so
          # Nautilus loads Chrome's older GTK4 and dies with a symbol lookup
          # error before any window appears. The D-Bus service links that
          # make FileManager1 activatable live in ../nautilus/.
          "org.freedesktop.impl.portal.AppChooser" = [ "gnome" ];
        };
      };

      xdg.dataFile = {
        "dbus-1/services/org.freedesktop.portal.Desktop.service".source =
          "${portal}/share/dbus-1/services/org.freedesktop.portal.Desktop.service";
        "dbus-1/services/org.freedesktop.impl.portal.PermissionStore.service".source =
          "${portal}/share/dbus-1/services/org.freedesktop.impl.portal.PermissionStore.service";
        "dbus-1/services/org.freedesktop.impl.portal.desktop.gnome.service".source =
          "${gnome}/share/dbus-1/services/org.freedesktop.impl.portal.desktop.gnome.service";
      };

      xdg.configFile = {
        "systemd/user/xdg-desktop-portal.service".source =
          "${portal}/share/systemd/user/xdg-desktop-portal.service";
        "systemd/user/xdg-permission-store.service".source =
          "${portal}/share/systemd/user/xdg-permission-store.service";
      };

      # The unit shipped by the gnome backend requires graphical-session.target
      # to be up, but on this machine niri is exec'd straight from .zprofile
      # (see ../../local/kvm-ubuntu/) and never passes through that target —
      # copied as-is it fails with "Dependency failed". So this writes its own
      # copy with those dependencies dropped.
      systemd.user.services.xdg-desktop-portal-gnome = {
        Unit.Description = "Portal service (GNOME implementation)";
        Service = {
          Type = "dbus";
          BusName = "org.freedesktop.impl.portal.desktop.gnome";
          ExecStart = "${gnome}/libexec/xdg-desktop-portal-gnome";
        };
      };

      # The first time a regular (non-sandboxed) program takes a screenshot
      # through the portal, the gnome backend pops a dialog asking "Allow
      # Applications to Take Screenshots?". This pre-answers "allow" and
      # stores it in the portal's permission store. Not a big hole: niri
      # already lets any program use wlr-screencopy directly, no dialog. It
      # also saves an agent remote-screenshotting over SSH from hanging on a
      # dialog nobody clicks (see AGENTS.md in the repo root).
      # Writing the permission store needs D-Bus; if the desktop hasn't come
      # up yet and there is no D-Bus, skip — the next hms will write it.
      home.activation.grantScreenshotPortal = lib.hm.dag.entryAfter [ "reloadSystemd" ] ''
        bus=/run/user/$(id -u)/bus
        if [ -S "$bus" ]; then
          run env DBUS_SESSION_BUS_ADDRESS=unix:path=$bus ${pkgs.glib.bin}/bin/gdbus call --session \
            --dest org.freedesktop.impl.portal.PermissionStore \
            --object-path /org/freedesktop/impl/portal/PermissionStore \
            --method org.freedesktop.impl.portal.PermissionStore.SetPermission \
            screenshot true screenshot "" "['yes']" > /dev/null || true
        fi
      '';
    };
}
