# This VM's (kvm-ubuntu) own config, paired with the Vagrantfile one level up.
# It gets to use the host's real GPU (virtio-gpu + virgl), so booting goes
# straight into niri with the GPU doing the drawing, no CPU rendering.
#
# Usage: home-manager switch -b backup --flake .#kvm-ubuntu
# (the hms alias in the machine does exactly this; defined below)
{ config, inputs, withSystem, ... }:

{
  flake.homeConfigurations.kvm-ubuntu = withSystem "x86_64-linux" ({ pkgs, ... }:
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        config.homeModules.base       # the team's shared part
        config.homeModules.desktop    # the generic niri desktop (see ../../desktop/)
        {
          # Who this config installs for. The username must match SSH_USER in
          # Vagrantfile.kvm.
          home.username = "vagrant";
          home.homeDirectory = "/home/vagrant";

          # Config format version. Set on first install, never change after.
          home.stateVersion = "25.05";

          # Let home-manager manage itself, so the home-manager command is
          # always available on the machine.
          programs.home-manager.enable = true;

          # Git identity. Per-person things like this must not go into the
          # shared layer.
          programs.git.settings.user.name = "vagrant";
          programs.git.settings.user.email = "vagrant@example.com";

          # Shortcut to re-apply the config after changes. It embeds this
          # machine's name, which is why it lives here too.
          programs.zsh.shellAliases.hms =
            "home-manager switch -b backup --flake ~/.config/home-manager#kvm-ubuntu";
        }

        # ↓↓↓ The block below belongs to this VM only; don't move it to
        # ../../desktop/ ↓↓↓
        ({ pkgs, ... }:
          let
            unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};

            # pi agent: AI coding agent CLI (https://pi.dev/). The npm
            # package's dist/bundle/cli.js is a self-contained bundle that
            # runs without node_modules, so just fetch the tarball from the
            # npm registry, unpack it and wrap it with node — no
            # buildNpmPackage needed. Installed on this VM only; move it to
            # ../../shared/ if the team wants it.
            pi-agent = pkgs.stdenv.mkDerivation rec {
              pname = "pi-coding-agent";
              version = "1.8.0";
              src = pkgs.fetchurl {
                url = "https://registry.npmjs.org/@earendil-works/pi-coding-agent/-/pi-coding-agent-${version}.tgz";
                hash = "sha256-MrC6bcFRpMo+9GOE56YoNd9aeF90+BugzxHXvipdtrw=";
              };
              nativeBuildInputs = [ pkgs.makeWrapper ];
              dontBuild = true;
              installPhase = ''
                # After unpackPhase the working directory is already the
                # unpacked package/, so copy from the current directory.
                mkdir -p $out/lib/pi-coding-agent $out/bin
                cp -r ./. $out/lib/pi-coding-agent/
                makeWrapper ${unstable.nodejs_24}/bin/node $out/bin/pi \
                  --add-flags "$out/lib/pi-coding-agent/dist/bundle/cli.js"
              '';
            };
          in
          {
            # Start VNC along with niri; other computers reach the desktop
            # through it (how to connect is in the repo README). Listen
            # address, password and certificates all live in
            # ~/.config/wayvnc/config, written by vagrant-provision/vnc.sh —
            # not here: a password in a nix config ends up in /nix/store,
            # readable by everyone. Runs once at niri startup; make provision
            # restarts the desktop at the end, so config changes apply
            # themselves.
            #
            # Resolution: the virtual GPU defaults to 1024x768. Run
            # `niri msg outputs` on the machine to see what's available;
            # after changing it, run make provision and niri re-reads it, no
            # restart needed.
            xdg.configFile."niri/local.kdl".text = ''
              spawn-at-startup "wayvnc"

              output "Virtual-1" {
                  mode "1920x1080@60.000"
              }
            '';

            # Bitwarden password manager: the desktop app plus the bw CLI.
            # Personal use, not in the team layer. From unstable: the desktop
            # app is Electron and loads mesa, so it has to share mesa's
            # channel (see ../../desktop/ghostty/).
            home.packages = [ unstable.bitwarden-desktop unstable.bitwarden-cli pi-agent ];

            # Own VS Code settings, merged with the team's
            # (../../shared/vscode/) into one settings.json at hms time.
            # Writing a key the team already sets overrides their value, e.g.:
            #   "editor.tabSize" = 4;
            programs.vscode.profiles.default.userSettings = { };

            # code-server: VS Code in the browser; on the LAN, open
            # https://<the VNC address>:8080. Like wayvnc it's exposed to the
            # LAN and requires a password. The password is generated randomly
            # by code-server itself on first start, stored in
            # ~/.config/code-server/config.yaml, never in the nix config; see
            # it with `make code-password`. The certificate is self-signed
            # (--cert without a path generates one), so the browser warns on
            # first open — choose to continue. Not started by default (leaving
            # it running is leaving a shell on the LAN); start it manually on
            # the machine when needed:
            #   systemctl --user start code-server    # stop when done
            # Before the first start the password file doesn't exist yet, and
            # `make code-password` shows nothing.
            systemd.user.services.code-server = {
              Unit.Description = "code-server";
              Service = {
                ExecStart = "${pkgs.code-server}/bin/code-server --bind-addr 0.0.0.0:8080 --cert";
                Restart = "on-failure";
              };
            };

            # Logging in on the VM's own screen (tty1) goes straight into
            # niri; SSH logins are unaffected.
            programs.zsh.profileExtra = ''
              if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
                # .zprofile runs before the PATH setup, so set it up here
                # first — otherwise niri can't find ghostty, noctalia and the
                # other programs it spawns ("command not found").
                export PATH="$HOME/.nix-profile/bin:$PATH"
                # This machine is not NixOS. Nix-installed mesa looks for
                # drivers in /run/opengl-driver by default, a directory only
                # NixOS has, so the three lines below point it straight at
                # the mesa inside Nix. Don't delete them: the Ubuntu cloud
                # image ships no mesa of its own, and without them the system
                # has no GPU driver at all — niri sees no outputs (niri msg
                # outputs is empty) and make view shows a black screen.
                export LIBGL_DRIVERS_PATH=${unstable.mesa}/lib/dri
                export GBM_BACKENDS_PATH=${unstable.mesa}/lib/gbm
                export __EGL_VENDOR_LIBRARY_DIRS=${unstable.mesa}/share/glvnd/egl_vendor.d
                # The launcher finds installed programs through
                # XDG_DATA_DIRS. Ubuntu only looks at /usr/share by default
                # and can't see the Nix-installed ones (ghostty etc.), so add
                # Nix's share directory.
                export XDG_DATA_DIRS="$HOME/.nix-profile/share:''${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
                # gvfs's GIO modules — the backend of Nautilus's Trash
                # (trash://) and network places. gio only loads modules from
                # $GIO_EXTRA_MODULES, and nothing on this Ubuntu base sets
                # it, so without this line Trash dies with "trash locations
                # are not supported". The NixOS machine gets the same effect
                # from services.gvfs instead.
                export GIO_EXTRA_MODULES=${pkgs.gvfs}/lib/gio/modules
                # If the desktop fails to start, the errors are in
                # ~/.local/state/niri.log
                mkdir -p ~/.local/state
                exec ~/.nix-profile/bin/niri --session \
                  >> ~/.local/state/niri.log 2>&1
              fi
            '';
          })
      ];
    });
}
