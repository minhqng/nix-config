{ pkgs, ... }:

# Podman Desktop manages both engines: rootless Podman through the user socket
# ($XDG_RUNTIME_DIR/podman/podman.sock) and Docker through /run/docker.sock.
{
  home.packages = [ pkgs.podman-desktop ];
}
