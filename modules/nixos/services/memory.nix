_:

# 40 GiB RAM, compressed swap in RAM, no disk swap (no hibernation).
{
  zramSwap = {
    enable = true;
    priority = 100;
  };

  boot.kernel.sysctl = {
    # zram is much faster than disk swap: prefer swapping cold anonymous pages over
    # dropping page cache, and read single pages (no readahead clusters) from zram.
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    # The distance between the kernel's watermarks, in 1/10000 of the memory. When memory is
    # full, it reclaims until the highest one is free: 0.5 GB with 50, 1 GB with 125, the usual
    # advice for zram. The reserve counts as used from the start: "available" after login is
    # 0.9 GB lower with 50 and 1.8 GB with 125. In a VM with full memory, 1.5 GB more took 3.2 s
    # with 125, 3.3 s with 50 and 3.5 s with the kernel's own 10.
    "vm.watermark_scale_factor" = 50;
  };

  systemd = {
    # Kill the offending app's cgroup under sustained memory pressure instead of letting the
    # whole session thrash (applications run in their own scopes under user@.service).
    oomd.enableUserSlices = true;

    # Builds run in nix-daemon.service, outside the user slices that oomd watches, and the
    # kernel prefers the session as its victim: its processes carry an OOM score of 200, a
    # compiler 0, which is worth 11.7 GB here. So a build gets a ceiling of its own and goes
    # first. (One that root starts, as with `sudo nixos-rebuild`, does not pass through the
    # daemon.)
    services.nix-daemon.serviceConfig = {
      OOMScoreAdjust = 500;
      MemoryMax = "70%"; # 27 of 39 GiB; the largest update so far took 24, page cache included
      MemorySwapMax = "6G"; # of 19 GiB zram; a percentage would count RAM (systemd 262)
    };

    # A crashed process keeps its memory until its dump is written and compressed: 18 s for an
    # Android emulator of about 5 GB. Of a larger process only the first 2 GB are kept, usually
    # without a usable stack; raise both sizes to examine such a crash (the larger one counts).
    coredump.settings.Coredump = {
      ProcessSizeMax = "2G";
      ExternalSizeMax = "2G";
      MaxUse = "1G"; # without the newest dump
    };
  };
}
