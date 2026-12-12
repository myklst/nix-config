# Ghostty's desktop-specific part. Installing it is the shared layer's job
# (../../shared/ghostty/); this only does two things tied to this desktop:
# swap in a package wrapped with GPU libraries, and set font and color theme.
# niri's Mod+T opens it.
#
# Ghostty needs the GPU to draw text (OpenGL); this VM has virtio-gpu +
# virgl, so that's covered. But it's not NixOS: at startup it looks for a
# library called libEGL.so.1, which on NixOS lives in /run/opengl-driver/lib
# — that directory doesn't exist here and Ubuntu doesn't ship the library
# either, so it would fail with "EGL not found" and exit immediately.
# Below, only ghostty is told where the libraries are (wrapProgram wraps it
# in a launcher script) instead of setting a global environment variable —
# that would drag Ubuntu's own commands astray and crash them.
#
# It must come from the same channel as mesa (nixpkgs-unstable). A stable
# 25.05 package with unstable mesa dies on startup at:
#   libc.so.6: version `GLIBC_ABI_GNU2_TLS' not found (required by libgallium-26.2.2.so)
# That's the two glibc versions differing (2.40 vs 2.42), unrelated to the
# GPU.
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, lib, ... }:
    let
      unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      ghostty-gl = pkgs.symlinkJoin {
        name = "ghostty-gl";
        paths = [ unstable.ghostty ];
        # home-manager looks up programs by package name; without this line it
        # would look for a nonexistent bin/ghostty-gl.
        meta.mainProgram = "ghostty";
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/ghostty \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ unstable.libglvnd unstable.mesa ]}
        '';
      };
    in
    {
      programs.ghostty = {
        package = ghostty-gl;
        # Font: see ../fonts/noto-cjk/; bump 12 if it feels small.
        # Color theme matches Noctalia's pick (builtin in
        # ../noctalia/default.nix); when changing one, change both.
        settings = {
          font-family = "Noto Sans Mono CJK SC";
          font-size = 12;
          theme = "Catppuccin Mocha";
          # Ghostty forwards xterm-ghostty to SSH sessions; the zsh prompt
          # (p10k) on remote machines miscalculates line width under that
          # terminfo and renders duplicated characters. vt100 is known to the
          # remote side at every SSH host we use.
          env = "TERM=vt100";
        };
      };
    };
}
