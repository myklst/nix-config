# Declares flake.homeConfigurations as a place multiple files can write to.
#
# Only one machine uses standalone home-manager right now (./kvm-ubuntu/), so
# this wouldn't be needed yet. It's kept so adding a second one doesn't hit a
# wall: flake-parts doesn't know the homeConfigurations output by default, and
# once two files write to the same place it stops with "defined multiple
# times ... expected exactly one". With the option below it's a table instead,
# each machine adds its own entry, and they merge.
#
# Note: nixosConfigurations must NOT be declared here — flake-parts ships it
# as a builtin module. Just write flake.nixosConfigurations directly;
# declaring it again errors with "already declared".
{ lib, ... }:

{
  options.flake.homeConfigurations = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = { };
    description = "One home-manager config per machine, keyed by machine name.";
  };
}
