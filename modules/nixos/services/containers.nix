{ config, pkgs, ... }:

# Two container engines, one owner each, no shared sockets:
#   Podman  daemonless and rootless; the per-user Docker-API socket
#           ($XDG_RUNTIME_DIR/podman/podman.sock, enabled by the podman module) is
#           socket-activated for Podman Desktop and Testcontainers-style clients.
#   Docker  rootful dockerd, socket-activated on first use, for tooling that needs the
#           real engine (Dev Containers, Compose v2 specifics). The weekly prune requires
#           docker.service, so it starts dockerd too (catching up at boot after a missed
#           week), which then runs until shutdown: about 200 MB, next to no CPU.
# Podman's docker CLI compatibility shim stays off so `docker` always means Docker.
{
  virtualisation = {
    containers.enable = true;

    podman = {
      enable = true;
      dockerCompat = false;
      dockerSocket.enable = false;
      defaultNetwork.settings.dns_enabled = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
        flags = [ "--all" ];
      };
    };

    docker = {
      enable = true;
      enableOnBoot = false;
      daemon.settings = {
        # Bounded, compressed logs instead of the default unbounded json-file.
        log-driver = "local";
      };
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };
  };

  # The Docker group is root-equivalent; granted deliberately for development tooling.
  users.users.${config.workstation.user.name}.extraGroups = [ "docker" ];

  environment.systemPackages = with pkgs; [
    podman-compose # `docker compose` and buildx ship as plugins of the docker package
    dive
  ];
}
