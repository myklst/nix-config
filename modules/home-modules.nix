# This repo is split into two layers, defined here; the shared one is also
# exported to the team.
#
#   homeModules.base     The team's shared config. Files under shared/ add to
#                        it, anyone can contribute, and additions merge
#                        automatically. It is also exported from the flake as
#                        homeModules.default, so colleagues just import it in
#                        their own flake (see ../README.md).
#
#   homeModules.desktop  The niri desktop set (niri, terminal, launcher, the
#                        Noctalia status bar). Files under desktop/ add to it,
#                        written the same way as shared/. It's a separate
#                        layer because it only holds on Linux — it doesn't
#                        even evaluate on Mac — so it's not folded into base;
#                        each machine that wants the desktop picks it up
#                        itself.
#
# Each machine picks its layers and writes its own identity; see
# local/kvm-ubuntu/default.nix.
{ config, lib, ... }:

{
  options.homeModules = {
    base = lib.mkOption {
      type = lib.types.deferredModule;
      default = { };
      description = "The shared home-manager config, works on both Linux and macOS";
    };
    desktop = lib.mkOption {
      type = lib.types.deferredModule;
      default = { };
      description = "The niri desktop set, Linux only, picked up by machines that want a desktop";
    };
  };

  # Exported for the team. Colleagues use it like this:
  #   inputs.teamcfg.url = "github:your-org/this-repo";
  #   imports = [ inputs.teamcfg.homeModules.default ];
  # Note only base is exported: the desktop, usernames and git identities are
  # not in it — those are each person's own.
  config.flake.homeModules.default = config.homeModules.base;
}
