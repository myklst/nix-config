# wayvnc: VNC server, lets other computers (Windows, say) view and drive this
# niri desktop remotely.
#
# This only installs it, no autostart: an open VNC server hands the desktop to
# whoever can connect, so whether it runs and where it listens is each
# machine's own decision. This VM's is in ../../local/kvm-ubuntu/default.nix.
#
# From nixpkgs-unstable: it loads mesa, so it has to come from the same
# channel as mesa; the reason is in ../ghostty/.
#
# The neatvnc underneath carries a patch; without it RealVNC Viewer basically
# can't connect (it reports "The connection closed unexpectedly", wayvnc logs
# "Client hash mismatch"). RealVNC sends its encrypted hash right after the
# challenge without waiting for the server; neatvnc then reads that ciphertext
# together with the challenge and compares it undecrypted. The patch feeds it
# through the crypto stream to decrypt. Not fixed upstream yet
# (https://github.com/any1/wayvnc/issues/445); if the patch stops applying
# after a neatvnc bump, check whether it's fixed.
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, ... }:
    let
      unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      neatvnc = unstable.neatvnc.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./neatvnc-rsa-aes-early-hash.patch ];
      });
    in
    {
      home.packages = [ (unstable.wayvnc.override { inherit neatvnc; }) ];
    };
}
