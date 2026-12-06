# Where packages come from: which channel, whether non-free software is
# allowed, and whether any package gets patched.
{ inputs, ... }:

{
  # This only governs what this repo itself builds, i.e. that one VM:
  # 64-bit Intel/AMD Linux. The team side is unaffected — when colleagues
  # import the shared modules they use their own flake's nixpkgs and their own
  # platform (Mac or Linux), never reaching this block.
  systems = [ "x86_64-linux" ];

  perSystem = { system, ... }: {
    _module.args.pkgs = import inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;

      # Patch or override packages here. Example (ripgrep with a patch):
      #   (final: prev: {
      #     ripgrep = prev.ripgrep.overrideAttrs (old: { ... });
      #   })
      overlays = [ ];
    };
  };
}
