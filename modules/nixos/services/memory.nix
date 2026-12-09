_:

# 40 GiB RAM, compressed swap in RAM, no disk swap (no hibernation).
{
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  boot.kernel.sysctl = {
    # zram is much faster than disk swap: prefer swapping cold anonymous pages over
    # dropping page cache, and read single pages (no readahead clusters) from zram.
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
  };

  # Kill the offending app's cgroup under sustained memory pressure instead of letting the
  # whole session thrash (applications run in their own scopes under user@.service).
  systemd.oomd = {
    enable = true;
    enableUserSlices = true;
  };
}
