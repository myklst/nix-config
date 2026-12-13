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
      unpacked = pkgs.runCommand "dingtalk-unpack" {
        nativeBuildInputs = [ pkgs.dpkg pkgs.patchelf pkgs.libxcrypt pkgs.stdenv.cc pkgs.glibc ];
      } ''
        mkdir -p $out
        dpkg-deb -x ${deb} $out
        # Point the binary at the NixOS glibc loader so it can run here.
        patchelf --set-interpreter ${glibc}/lib/ld-linux-x86-64.so.2 \
          $out/${appDir}/com.alibabainc.dingtalk
        # The .deb was built against system glibc's libcrypt.so.1, which
        # Nix does not ship.  Build a tiny compat shim in the unpacked
        # dir that re-exports the needed GLIBC_2.2.5 symbols from
        # libcrypt.so.2.
        cp ${pkgs.libxcrypt}/lib/libcrypt.so.2.0.0 $out/${appDir}/libcrypt.so.2.0.0
        cat > shim.c <<'CEOF'
// Generated shim: forwards glibc-compatible GLIBC_2.2.5 symbols to the
// libxcrypt libcrypt.so.2 implementation via dlsym + RTLD_NEXT.
#define _GNU_SOURCE
#include <dlfcn.h>

static char *(*real_crypt_r)(const char *, const char *, char *, size_t) = (char * (*)(const char *, const char *, char *, size_t))0;

char *crypt_r(const char *s, const char *salt, char *buf, size_t buflen) {
    if (!real_crypt_r) real_crypt_r = (char * (*)(const char *, const char *, char *, size_t))dlsym(RTLD_NEXT, "crypt_r");
    return real_crypt_r(s, salt, buf, buflen);
}

char *_crypt_blowfish_rn(const char *s, const char *salt, char *buf, size_t *buflen) {
    if (!buf) return 0;
    return (char *)crypt_r(s, salt, buf, buflen ? *buflen : 0);
}

char *_crypt_gensalt_blowfish_rn(const char *s1, const char *s2, unsigned int sLen, char *buffer, unsigned int bufLen) {
    if (!buffer || bufLen < sLen) return 0;
    return (char *)crypt_r(s1, s2, buffer, bufLen);
}
CEOF
        cat > shim.map <<'MEOF'
GLIBC_2.2.5 {
  global: crypt_r; _crypt_blowfish_rn; _crypt_gensalt_blowfish_rn;
  local: *;
};
MEOF
        cc -shared -fPIC shim.c -o $out/${appDir}/libcrypt.so.1 \
          -Wl,--version-script=shim.map \
          -Wl,-soname,libcrypt.so.1 \
          -L$out/${appDir} -l:libcrypt.so.2.0.0 -L${pkgs.glibc}/lib -l:libdl.so.2 \
          -Wl,-rpath,'\$ORIGIN'
        ln -s libcrypt.so.2.0.0 $out/${appDir}/libcrypt.so.2
        ln -s libcrypt.so.1 $out/${appDir}/libcrypt.so
      '';
      qtLibs = with pkgs; [
        libsm libice libx11 libxext
        gtk3 glib gdk-pixbuf pango cairo atk
        gnutls libuuid nss nspr cups libxcomposite
        libxdamage libxfixes libxrender libxi libxrandr libxkbcommon libxcb libdrm expat dbus alsa-lib wayland graphite2 harfbuzz libglvnd mesa libpulseaudio libopus
        fontconfig freetype libxkbcommon-x11 libxcb-icccm libxcb-image libxcb-shm libxcb-keysyms libxcb-randr libxcb-render-util libxcb-render libxcb-shape libxcb-sync libxcb-xfixes libX11-xcb libxcb-xkb libxcb-xinput zlib libXft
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
            # .deb ships its own platform plugin (libqxcb.so) plus the
            # unpackaged dtwebview plugin; Qt searches QT_PLUGIN_PATH/platforms/.
            export QT_PLUGIN_PATH="${unpacked}/${appDir}"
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
