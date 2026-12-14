# herdr: run and manage several AI coding agents (Claude Code, Codex, ...) in
# the terminal, tmux-style. Upstream: https://github.com/herdrdev/herdr.
# Shared with the team; changing this file changes it for everyone. Available
# on both Linux and macOS.
#
# Taken from nixos-unstable: it's newer there, and colleagues on older
# stable channels get it too.
{ inputs, ... }:

{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.herdr ];
  };
}
