# Common git settings. Shared with the team; changing this file changes it for
# everyone.
#
# Per-person things like name and email don't go here: writing them here would
# silently override colleagues' own identity, and they usually only notice
# after committing. Identity belongs in each machine's own config; this VM's
# is in ../../local/kvm-ubuntu/default.nix.
{
  homeModules.base = {
    programs.git = {
      enable = true;
      extraConfig = {
        init.defaultBranch = "main";
        pull.rebase = true;
      };
    };
  };
}
