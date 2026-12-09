{ lib, ... }:

# Single source of truth for identity facts that several modules need
# (account, greeter config import, fingerprint policy, Home Manager wiring).
{
  options.workstation.user = {
    name = lib.mkOption {
      type = lib.types.str;
      description = "Login name of the workstation's primary interactive user.";
    };

    fullName = lib.mkOption {
      type = lib.types.str;
      description = "Display name of the primary user (GECOS field).";
    };

    uid = lib.mkOption {
      type = lib.types.int;
      default = 1000;
      description = "Stable UID; keeps ownership of /home intact across reinstalls.";
    };
  };
}
