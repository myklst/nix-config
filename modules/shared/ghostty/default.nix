# Ghostty: terminal emulator. Shared with the team; changing this file changes
# it for everyone.
#
# Linux and Mac don't use the same package: nixpkgs' ghostty is Linux-only,
# and on Mac it's ghostty-bin (Apple silicon only, and not yet in the
# nixos-25.05 channel). Macs that can't get it set package to null:
# home-manager still writes the config; the user installs the app itself from
# ghostty.org.
#
# Personal taste like fonts and colors doesn't go here. This VM's lives in
# ../../desktop/ghostty/.
{
  homeModules.base = { pkgs, lib, ... }: {
    programs.ghostty = {
      enable = true;
      # mkDefault: any machine that wants its own package (this VM wraps it
      # with GPU libs, for example) just sets it and overrides this.
      package = lib.mkDefault (
        if pkgs.stdenv.hostPlatform.isLinux then pkgs.ghostty
        else if pkgs ? ghostty-bin && lib.meta.availableOn pkgs.stdenv.hostPlatform pkgs.ghostty-bin
        then pkgs.ghostty-bin
        else null
      );
    };
  };
}
