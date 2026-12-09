{
  config,
  lib,
  ...
}:

# Seed-once files: copied into $HOME only when nothing exists at the path yet, then owned
# by the user and the application (which may rewrite them). Used for application state
# that must stay writable, e.g. Dux Shell's settings.json. Re-seed by deleting the file.
let
  cfg = config.workstation.seed;
in
{
  options.workstation.seed = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          source = lib.mkOption {
            type = lib.types.path;
            description = "File copied to the target path (relative to $HOME) if it is absent.";
          };
          mode = lib.mkOption {
            type = lib.types.str;
            default = "0644";
            description = "Permissions of the seeded copy.";
          };
        };
      }
    );
    default = { };
    description = "Writable files created once in the home directory.";
  };

  config.home.activation.workstationSeed = lib.mkIf (cfg != { }) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      ''
        seedFile() {
          if [[ ! -e $2 && ! -L $2 ]]; then
            run install -D -m "$3" "$1" "$2"
          fi
        }
      ''
      + lib.concatStrings (
        lib.mapAttrsToList (path: file: ''
          seedFile ${lib.escapeShellArg file.source} ${lib.escapeShellArg "${config.home.homeDirectory}/${path}"} ${lib.escapeShellArg file.mode}
        '') cfg
      )
    )
  );
}
