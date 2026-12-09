_:

{
  # PipeWire is the single audio/video graph: ALSA + PulseAudio + JACK clients and
  # portal screencasts all go through it. WirePlumber is the session manager.
  services = {
    pulseaudio.enable = false;

    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
      # JACK clients run through `pw-jack` (pipewire.jack) instead of a global LD_LIBRARY_PATH.
      wireplumber.enable = true;
    };
  };
}
