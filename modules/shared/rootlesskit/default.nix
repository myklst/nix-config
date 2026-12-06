# rootlesskit: lets regular users run programs that want root (pretends to be
# root inside a user namespace), e.g. buildkitd (see buildkit in ../mise/).
# Shared with the team; changing this file changes it for everyone.
#
# Linux-only, so it's not in the tool table on Macs — mise install would fail
# looking for a package that isn't there. Installed via mise, in the same tool
# table as buildkit: nixpkgs only has 2.3.x, upstream is already 3.x.
#
# It needs newuidmap/newgidmap from the system (the uidmap package on Ubuntu)
# plus an ID range in /etc/subuid. On this VM that's set up by
# ../../../../vagrant-provision/desktop.sh; colleagues' Linux machines need to
# do it themselves.
{
  homeModules.base = { pkgs, lib, ... }: {
    programs.mise.globalConfig.tools = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      "github:rootless-containers/rootlesskit" = "3.3.0";
    };
  };
}
