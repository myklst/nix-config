# DBX: lightweight database client (Tauri 2 + Rust) for MySQL, PostgreSQL,
# Redis, MongoDB and 100+ more — https://github.com/t8y2/dbx
#
# The upstream flake builds the whole desktop app from source (pnpm + Rust +
# WebKitGTK), which is a very heavy build and pulls crane/rust-overlay into
# our inputs. Instead, like DingTalk, we take the official release .deb and
# repackage it: autoPatchelf wires the binary to nixpkgs' webkit2gtk/gtk3,
# and wrapGAppsHook3 adds the GTK runtime env (schemas, GIO modules, XDG data
# dirs). dlopen'ed libs (appindicator for the tray icon) get an explicit
# LD_LIBRARY_PATH, since dlopen ignores the binary's RPATH.
#
# To update: change version below, take the new sha256 from the failed build
# (or `sha256sum` of the downloaded .deb).
{
  homeModules.desktop = { pkgs, ... }:
    let
      version = "0.6.80";
      deb = pkgs.fetchurl {
        url = "https://github.com/t8y2/dbx/releases/download/v${version}/DBX_${version}_amd64.deb";
        sha256 = "9e4cf17143d062dd59749837de03a6bb4dd321b7b12324bace5dd77e1f04f3d9";
      };

      # Runtime libs: buildInputs feed both autoPatchelf (NEEDED entries:
      # webkit2gtk-4.1, gtk-3, soup-3, wayland-client, ...) and wrapGAppsHook
      # (glib schemas / GIO modules). glib-networking is what makes GIO speak
      # TLS — without it every https connection (and most cloud databases)
      # fails. librsvg renders the tray/app icons; libayatana-appindicator is
      # dlopen'ed by Tauri's tray code.
      runtimeLibs = with pkgs; [
        webkitgtk_4_1
        gtk3
        libsoup_3
        glib
        glib-networking
        gdk-pixbuf
        cairo
        pango
        dbus
        at-spi2-atk
        wayland
        fontconfig
        librsvg
        libayatana-appindicator
      ];

      dbx = pkgs.stdenv.mkDerivation rec {
        pname = "dbx";
        inherit version;

        dontUnpack = true;
        nativeBuildInputs = with pkgs; [
          dpkg
          autoPatchelfHook
          wrapGAppsHook3
        ];
        buildInputs = runtimeLibs ++ [ pkgs.libgcc ];

        installPhase = ''
          runHook preInstall
          dpkg-deb -x ${deb} root
          mkdir -p $out
          cp -r root/usr/* $out/
          runHook postInstall
        '';

        # dlopen does not honour RPATH, so the appindicator lib (and anything
        # else Tauri loads lazily) needs LD_LIBRARY_PATH. wrapGAppsHook3 reads
        # the gappsWrapperArgs array, not makeWrapperArgs.
        preFixup = ''
          gappsWrapperArgs+=(
            --prefix LD_LIBRARY_PATH : "${pkgs.lib.makeLibraryPath runtimeLibs}"
          )
        '';

        meta = {
          description = "DBX — lightweight database client for 100+ databases";
          homepage = "https://github.com/t8y2/dbx";
          license = "Apache-2.0";
          platforms = [ "x86_64-linux" ];
        };
      };
    in
    {
      home.packages = [ dbx ];
    };
}
