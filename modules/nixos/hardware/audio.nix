{ config, pkgs, ... }:

let
  # Top speakers of this Inspiron 16 Plus 7620 (SKU 0B3C: PCI and codec SSID 1028:0b3c).
  # The ALC3254 (ALC295) drives the top pair from pin 0x17, which the BIOS marks as not
  # connected, so only the bottom pair (pin 0x14) plays. The kernel's fixup for this board,
  # ALC295_FIXUP_DELL_INSPIRON_TOP_SPEAKERS (pin 0x17 as a speaker on DAC 0x03, upstream
  # commit 2912cdda), is listed for the sibling SKUs 1028:0b37, 0b71 (7620) and 0c28 (7630)
  # but not for 0b3c (Linux 7.3, 7.4-rc7 and the ALSA tree's for-next, 2026-12). The SOF
  # driver passes `hda_model` to the codec, which takes "vendor:device" as the SSID of a
  # quirk to use (sound/hda/common/auto_parser.c), so 0b71's entry applies the fixup here.
  #
  # Self-retiring: the option is written only while the kernel's quirk table lacks 0b3c.
  # A table entry (struct hda_quirk, 12 bytes) holds the little-endian vendor and device
  # IDs, the 0xffff mask and, at offset 8, the fixup number. If the alias target, its
  # fixup (still the one of 0b37 and 0c28) or the module parameter changes, the build
  # fails instead of silently losing the speakers (modprobe passes unknown parameters on,
  # and the module only logs them).
  topSpeakers =
    pkgs.runCommand "dell-0b3c-top-speakers.conf"
      {
        nativeBuildInputs = [
          pkgs.kmod
          pkgs.xz
          pkgs.zstd
        ];
      }
      ''
        modules=${config.boot.kernelPackages.kernel.modules}/lib/modules
        revisit() {
          echo "$1: revisit the top-speaker alias in audio.nix" >&2
          exit 1
        }
        sof=$(find $modules -name 'snd-sof-intel-hda-generic.ko*' -print -quit)
        modinfo -F parm "$sof" | grep -q '^hda_model:' ||
          revisit "snd-sof-intel-hda-generic has no hda_model parameter"
        module=$(find $modules -name 'snd-hda-codec-alc269.ko*' -print -quit)
        [ -n "$module" ] || revisit "snd-hda-codec-alc269 not found"
        case $module in
          *.xz) xz -dc "$module" ;;
          *.zst) zstd -dc "$module" ;;
          *) cat "$module" ;;
        esac >module.ko
        fixup() { # SSID device as two bytes, high first: fixup 0b 3c; empty if not listed
          printf "\x28\x10\x$2\x$1\xff\xff" >pattern
          offset=$(LC_ALL=C grep -o -b -a -F -f pattern module.ko | head -n1 | cut -d: -f1 || true)
          [ -z "$offset" ] || od -An -t d4 -j $((offset + 8)) -N 4 module.ko | tr -d ' '
        }
        target=$(fixup 0b 71)
        if [ -n "$(fixup 0b 3c)" ]; then
          echo "# The kernel's quirk table covers 1028:0b3c: no alias needed." >$out
        elif [ -z "$target" ]; then
          revisit "the kernel no longer lists 1028:0b71"
        elif [ "$target" != "$(fixup 0b 37)" ] || [ "$target" != "$(fixup 0c 28)" ]; then
          revisit "1028:0b71 no longer shares the fixup of 1028:0b37 and 0c28"
        else
          echo "options snd_sof_intel_hda_generic hda_model=1028:0b71" >$out
        fi
      '';
in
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

  # With the fixup the codec has "Speaker" (top) and "Bass Speaker" (bottom) controls. The
  # UCM profile switches both together (ucm2/HDA/HiFi-spk.conf) and the stereo stream is
  # copied to both DACs, so all four speakers play.
  environment.etc."modprobe.d/dell-0b3c-top-speakers.conf".source = topSpeakers;
}
