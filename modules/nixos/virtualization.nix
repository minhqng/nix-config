{ pkgs, ... }:

{
  # Complete KVM/QEMU/libvirt readiness without provisioning guest VMs or autostarting workloads.
  # Administering system libvirt domains can grant host-level privileges; access is scoped to libvirtd.
  virtualisation = {
    libvirtd = {
      enable = true;
      onBoot = "ignore";

      qemu = {
        package = pkgs.qemu_kvm;
        swtpm.enable = true;
        vhostUserPackages = [ pkgs.virtiofsd ];
      };
    };

    spiceUSBRedirection.enable = true;
  };

  programs.virt-manager.enable = true;
}
