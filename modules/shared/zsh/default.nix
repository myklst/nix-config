# zsh, prompt, common aliases. Shared with the team; changing this file
# changes it for everyone.
# On this VM the provision scripts make it the login shell.
{
  homeModules.base = {
    programs.zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;      # gray suggestions from history
      syntaxHighlighting.enable = true;  # mistyped commands turn red
      history.size = 10000;
      # Only machine-independent aliases here. Things like "re-apply the
      # config" that embed a machine name belong in each machine's own config
      # (this VM's hms is in ../../local/kvm-ubuntu/default.nix).
      shellAliases = {
        ll = "ls -alh";
        vim = "nvim";
      };
    };

    programs.starship.enable = true;
  };
}
