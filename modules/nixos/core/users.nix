{ config, ... }:

let
  user = config.workstation.user;
in
{
  users = {
    # Accounts are declared here; passwords remain imperative state in /etc/shadow
    # (set with `passwd`), so no hashes ever enter the repository or the Nix store.
    mutableUsers = true;

    users.${user.name} = {
      isNormalUser = true;
      inherit (user) uid;
      description = user.fullName;
      extraGroups = [
        "wheel" # sudo / polkit administrator
        "networkmanager" # connection management without prompts
        "video" # backlight and camera device nodes
        "lp" # printer administration via cups-pk-helper
        "scanner" # SANE devices
      ];
    };
  };

  # Rootless container subordinate ID ranges are allocated automatically by NixOS
  # (autoSubUidGidRange) for normal users; Podman uses them.
}
