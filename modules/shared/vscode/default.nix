# VS Code: Microsoft's official build. Shared with the team; changing this
# file changes it for everyone. Not the open source VSCodium: it can't reach
# Microsoft's extension marketplace, so Remote-SSH, Pylance, Copilot and the
# like can't be installed.
#
# VS Code isn't open source and nixpkgs refuses it by default. This imports
# its own copy of unstable and allows only vscode and the closed-source
# extensions below, so colleagues' flakes don't need allowUnfree.
#
# Preinstalled extensions come from nixpkgs too, versions pinned by
# flake.lock, no auto upgrade. The extensions directory stays writable, so
# everyone installing more from inside VS Code is unaffected.
#
# From nixos-unstable: the stable channel's VS Code lags too far behind.
# The unstable package only supports Apple silicon Macs; Intel Macs can't
# install it.
{ inputs, ... }:

{
  homeModules.base = { pkgs, lib, ... }:
    let
      unstable = import inputs.nixpkgs-unstable {
        system = pkgs.stdenv.hostPlatform.system;
        config.allowUnfreePredicate = p: builtins.elem (lib.getName p) [
          "vscode"
          "vscode-extension-ms-vscode-remote-remote-ssh"
          "vscode-extension-ms-vscode-remote-remote-ssh-edit"
          "vscode-extension-ms-vscode-remote-explorer"
        ];
      };
    in
    {
      programs.vscode = {
        enable = true;
        package = unstable.vscode;
        profiles.default.extensions = with unstable.vscode-extensions; [
          ms-vscode-remote.remote-ssh
          ms-vscode-remote.remote-ssh-edit
          ms-vscode.remote-explorer
          golang.go
          hashicorp.hcl
          hashicorp.terraform
          ms-kubernetes-tools.vscode-kubernetes-tools
          redhat.vscode-yaml
        ];

        # Written to ~/.config/Code/User/settings.json. The file is generated
        # by Nix and read-only; editing it from the VS Code settings UI fails
        # with a write error. To change it, edit the config and run hms.
        #
        # This is the team's part. The personal one lives in each machine's
        # own config (this VM's in ../../local/kvm-ubuntu/default.nix); at hms
        # time the two merge into one file. Every entry is wrapped in
        # mkDefault: a personal config setting the same key just overrides the
        # team's value, no conflict. The override is whole-entry: if the
        # personal config sets "files.exclude", the team's exclude entries are
        # gone — copy them over yourself if you want them.
        profiles.default.userSettings = lib.mapAttrs (_: lib.mkDefault) {
          # VS Code built-in settings
          "debug.allowBreakpointsEverywhere" = true;
          "diffEditor.ignoreTrimWhitespace" = false;
          "editor.cursorStyle" = "line";
          "editor.formatOnSave" = true;
          "editor.insertSpaces" = false;
          "editor.lineNumbers" = "on";
          "editor.rulers" = [ 80 120 ];
          "editor.renderControlCharacters" = true;
          "editor.renderWhitespace" = "all";
          "editor.tabSize" = 8;
          "editor.wordSeparators" = "/\\()\"':,.;<>~!@#$%^&*|+=[]{}`?-";
          "editor.wordWrap" = "off";
          "explorer.sortOrder" = "type";
          "extensions.autoUpdate" = true;
          "extensions.ignoreRecommendations" = false;
          "files.autoSave" = "afterDelay";
          "files.eol" = "\n";
          "files.trimFinalNewlines" = true;
          "files.trimTrailingWhitespace" = true;
          "files.insertFinalNewline" = true;
          "files.exclude" = {
            "**/.git" = true;
            "**/.svn" = true;
            "**/.hg" = true;
            "**/CVS" = true;
            "**/__pycache__" = true;
            "**/.DS_Store" = true;
            "**/.terraform.lock.hcl" = true;
          };
          "git.autofetch" = true;
          "search.exclude" = {
            "**/.terragrunt-cache" = true;
            "**/*.code-search" = true;
            "**/bower_components" = true;
            "**/node_modules" = true;
          };
          "terminal.integrated.fontWeightBold" = "bold";
          "terminal.integrated.cursorBlinking" = true;
          "terminal.integrated.fontFamily" = "'Hack Nerd Font', 'Roboto Mono', Inconsolata, Consolas, 'Courier New', monospace";
          "terminal.integrated.scrollback" = -1;
          "[terraform]" = {
            "editor.formatOnSave" = true;
          };
          "workbench.editorAssociations" = {
            "*.ipynb" = "jupyter-notebook";
          };
          "workbench.editor.highlightModifiedTabs" = true;
          "workbench.iconTheme" = "vscode-icons";

          # Vim extension settings
          "vim.foldfix" = true;
          "vim.highlightedyank.enable" = true;
          "vim.handleKeys" = {
            "<C-a>" = false;
            "<C-b>" = false;
            "<C-f>" = false;
            "<C-k>" = false;
            "<C-n>" = false;
            "<C-s>" = false;
            "<C-w>" = false;
            "<C-Left>" = false;
            "<C-Right>" = false;
          };
          "vim.normalModeKeyBindingsNonRecursive" = [
            { before = [ "Z" "Z" ]; commands = [ ":wq" ]; }
            { before = [ "<C-l>" ]; commands = [ "workbench.action.nextEditor" ]; }
            { before = [ "<C-h>" ]; commands = [ "workbench.action.previousEditor" ]; }
          ];
        };
      };
    };
}
