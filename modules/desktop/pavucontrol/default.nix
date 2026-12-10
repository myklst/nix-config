# pavucontrol: audio settings (per-app volume, input/output device selection,
# per-app mute). PulseAudio's classic mixer UI; talks to pipewire through its
# pulse compatibility, which this system runs (see the pipewire config in
# modules/local/thinkpad-t14s-gen7/). On-demand app, no autostart.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.pavucontrol ];
  };
}
