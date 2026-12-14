# Herdr Desktop: the GUI face of herdr — boards and tabs of terminals and AI
# coding agents (Claude Code, Codex, ...) that keep running when you close the
# window. Pairs with the herdr TUI in ../../shared/herdr/; the desktop layer
# is Linux-only, so it lives here and not there.
#
# Upstream (https://herdr.dev, Apache-2.0) publishes prebuilt tarballs on
# releases.herdr.dev — the manifest at https://releases.herdr.dev/app/latest.json
# lists a sha256 per target, which is what the hash below is taken from. The
# Linux build is a single ~100 MB binary: a custom, statically linked
# Electron/Chromium, so almost nothing hits the system — only xcb/xkb are
# NEEDED entries, and Wayland/EGL are dlopen'ed at runtime (see below).
#
# herdr-core, the headless runtime the app drives, is deliberately NOT
# packaged here: the app installs it itself into ~/.local/bin on first run
# and keeps it updated from then on. That binary is fully static, so it runs
# on NixOS unpatched — self-management is simpler than racing it with a pin.
# (The TUI from nixpkgs-unstable, see ../../shared/herdr/, is a separate
# program and does not fill this role.)
#
# To update: bump the version and take the new linux-x86_64 sha256 from the
# manifest linked above. The app's in-app updater only refreshes its
# ~/.local/share/herdr-app copy; the launcher entry below runs the store
# binary, so updates land through this file.
{
  homeModules.desktop = { pkgs, ... }:
    let
      version = "0.1.21";
      src = pkgs.fetchurl {
        url = "https://releases.herdr.dev/app/${version}/herdr-app-linux-x86_64.tar.gz";
        sha256 = "bcd5055b2309268cdd9e7fa4b6ddfa3e3abc5c6ffb133dcbe61cea44a4a51d35";
      };

      # NEEDED entries (ldd). autoPatchelf rewrites the interpreter and adds
      # an RPATH over these. libXau/libXdmcp ride along with libxcb.
      neededLibs = with pkgs; [
        libbsd
        libmd
        libxkbcommon
        xorg.libxcb
        xorg.libXau
        xorg.libXdmcp
        libgcc
      ];

      # dlopen'ed at runtime: libwayland-client.so.0 and libwayland-egl.so.1
      # (both from the wayland package), libxkbcommon-x11.so.0 and
      # libEGL.so.1. dlopen ignores the binary's RPATH, so these go through
      # LD_LIBRARY_PATH. libEGL is GLVND: nixpkgs' build falls back to
      # /usr/share/glvnd, which is what makes it also work on the Ubuntu VM,
      # while on NixOS it finds the system driver through /run/opengl-driver
      # (hardware.graphics in ../../local/thinkpad-t14s-gen7/).
      dlopenLibs = with pkgs; [
        wayland
        libxkbcommon
        libglvnd
      ];

      herdr-app = pkgs.stdenv.mkDerivation {
        pname = "herdr-app";
        inherit version src;

        dontConfigure = true;
        dontBuild = true;

        # The tarball unpacks to herdr-app/ (binary, icon, licenses).
        sourceRoot = ".";

        nativeBuildInputs = with pkgs; [
          autoPatchelfHook
          makeWrapper
        ];
        buildInputs = neededLibs;

        installPhase = ''
          runHook preInstall
          install -Dm755 herdr-app/herdr-app $out/bin/herdr-app
          install -Dm644 herdr-app/herdr-app.svg $out/share/icons/hicolor/scalable/apps/herdr-app.svg
          runHook postInstall
        '';

        postFixup = ''
          wrapProgram $out/bin/herdr-app \
            --prefix LD_LIBRARY_PATH : "${pkgs.lib.makeLibraryPath dlopenLibs}"
        '';

        meta = {
          description = "Herdr Desktop — terminals and coding agents that keep running";
          homepage = "https://herdr.dev";
          license = "Apache-2.0";
          mainProgram = "herdr-app";
          platforms = [ "x86_64-linux" ];
        };
      };
    in
    {
      home.packages = [ herdr-app ];

      # Mirrors the launcher entry upstream's install.sh writes (Name,
      # Comment, Categories), with the icon taken from the derivation.
      xdg.desktopEntries.herdr-app = {
        name = "Herdr";
        comment = "Terminals and coding agents that keep running";
        exec = "${herdr-app}/bin/herdr-app";
        icon = "${herdr-app}/share/icons/hicolor/scalable/apps/herdr-app.svg";
        terminal = false;
        categories = [ "Development" ];
      };
    };
}
