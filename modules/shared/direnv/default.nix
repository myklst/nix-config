# direnv: automatically loads a directory's .envrc (environment variables, dev
# environments) when you cd into it. Shared with the team; changing this file
# changes it for everyone.
{
  homeModules.base = {
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
