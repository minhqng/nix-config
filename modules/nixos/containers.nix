_:

{
  # Run Docker Engine alongside rootless Podman without socket or CLI collisions.
  # Note: membership in the `docker` group confers host-root equivalent privileges via /run/docker.sock.
  virtualisation = {
    docker = {
      enable = true;
      enableOnBoot = false;
    };

    podman = {
      enable = true;
      dockerCompat = false;
      dockerSocket.enable = false;
      defaultNetwork.settings.dns_enabled = true;
    };
  };
}
