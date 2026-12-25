_:

{
  # PipeWire is the single audio/video graph: ALSA + PulseAudio + JACK clients and
  # portal screencasts all go through it. WirePlumber is the session manager.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    # Not `jack.enable`: JACK clients run through `pw-jack` (pipewire.jack) instead of a
    # global LD_LIBRARY_PATH.
  };
}
