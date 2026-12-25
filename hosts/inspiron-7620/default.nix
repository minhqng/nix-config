{ pkgs, ... }:

# Dell Inspiron 16 Plus 7620: Core i7-12700H, Iris Xe (ADL-P GT2), 3072x1920 16" panel,
# 40 GiB RAM, Goodix 27c6:639c fingerprint reader, Intel AX211. Windows 11 on its own ESP
# (nvme0n1p1-p4) is left untouched.
{
  imports = [
    ./hardware-configuration.nix
    ./speakers.nix
    ./storage.nix
    ../../modules/nixos
  ];

  networking.hostName = "inspiron-7620";

  workstation.user = {
    name = "minhqng";
    fullName = "Minh Quang Nguyen";
  };

  # Only this processor's microcode. The package holds the updates for every Intel processor,
  # uncompressed: 16 of the 73 MiB of kernel and initrd that the firmware reads from the ESP at
  # each boot, at about 50 MiB/s. (Another processor would keep the microcode of its BIOS.)
  hardware.cpu.intel.microcodePackage =
    pkgs.runCommand "microcode-intel-i7-12700h"
      {
        nativeBuildInputs = [
          pkgs.cpio
          pkgs.iucode-tool
        ];
      }
      ''
        mkdir $out
        cpio --extract --to-stdout --quiet <${pkgs.microcode-intel}/intel-ucode.img |
          iucode_tool -tb -s 0x906a3 --write-earlyfw=$out/intel-ucode.img -
        [ -s $out/intel-ucode.img ]
      '';

  # First NixOS release installed on this machine. Never change it: it selects stateful
  # defaults (database formats, state directories), not the package versions in use.
  system.stateVersion = "26.11";
}
