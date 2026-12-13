# DingTalk desktop client, installed from the official Linux .deb.
#
# nixpkgs has no dingtalk-desktop package (checked in both stable and
# unstable), and the company doesn't distribute flat tarballs, so a .deb
# download with the official URL is the cleanest source.
#
# The .deb is unpacked with dpkg-deb; the launcher script replicates what
# its Elevator.sh does (cd into the version dir, set the Qt platform plugin
# path, preload the cef lib, run the binary).
{
  homeModules.desktop = { pkgs, ... }:
    let
      deb = pkgs.fetchurl {
        url = "https://dtapp-pub.dingtalk.com/dingtalk-desktop/xc_dingtalk_update/linux_deb/Release/com.alibabainc.dingtalk_9.0.0.261201001_amd64.deb";
        sha256 = "b63b8b47d1336d83d30095e2ddd9fde5108bd9c603513a84745601ca832aaf9d";
      };
      appDir = "opt/apps/com.alibabainc.dingtalk/files/9.0.0-Release.261201001";
      glibc = pkgs.glibc;
      unpacked = pkgs.runCommand "dingtalk-unpack" { nativeBuildInputs = [ pkgs.dpkg pkgs.patchelf ]; } ''
        mkdir -p $out
        dpkg-deb -x ${deb} $out
        # Point the binary at the NixOS glibc loader so it can run here.
        # Other .debs shipped to generic Linux systems don't have this
        # interpreter (a system one is assumed), so they crash on NixOS.
        patchelf --set-interpreter ${glibc}/lib/ld-linux-x86-64.so.2 \
          $out/${appDir}/com.alibabainc.dingtalk
        # The .deb was built against system glibc's libcrypt.so.1, which
        # Nix does not ship; alias it to libxcrypt's libcrypt.so.2.
        ln -s ${pkgs.libxcrypt}/lib/libcrypt.so.2 \
          $out/${appDir}/libcrypt.so.1
      '';
      qtLibs = with pkgs; [
        libsm libice libx11 libxext
        gtk3 glib gdk-pixbuf pango cairo atk
        gnutls libuuid nss nspr cups libxcomposite
        libxdamage libxfixes libxrender libxi libxrandr libxkbcommon libxcb libdrm expat dbus alsa-lib wayland graphite2 harfbuzz libglvnd mesa libpulseaudio libopus
      ];
      app = pkgs.symlinkJoin {
        name = "dingtalk";
        paths = [ unpacked ];
        meta.mainProgram = "dingtalk";
        postBuild = ''
          mkdir -p $out/bin
          cat > $out/bin/dingtalk <<'SH'
            #!/bin/sh
            set -eu
            export QT_QPA_PLATFORM=xcb
            # Qt platform plugins are unpackaged (dtwebview); path is the
            # unpacked dir so they resolve relative to the binary.
            export QT_PLUGIN_PATH=${unpacked}/${appDir}
            cd ${unpacked}/${appDir}
            export LD_PRELOAD="./plugins/dtwebview/libcef.so"
            export LD_LIBRARY_PATH="${glibc}/lib:${pkgs.lib.makeLibraryPath qtLibs}:${unpacked}/${appDir}:/run/current-system/sw/lib"
            exec ./com.alibabainc.dingtalk "$@"
          SH
          chmod +x $out/bin/dingtalk
        '';
      };
    in
    {
      home.packages = [ app ];

      xdg.desktopEntries.dingtalk = {
        name = "DingTalk";
        comment = "DingTalk desktop client";
        exec = "${app}/bin/dingtalk";
        icon = "${app}/opt/apps/com.alibabainc.dingtalk/files/logo.ico";
        terminal = false;
        categories = [ "Chat" "Office" ];
        mimeType = [ "x-scheme-handler/dingtalk" ];
      };
    };
}
