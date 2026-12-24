{
  config,
  lib,
  pkgs,
  ...
}:

# Writable files in $HOME that applications also rewrite (Dux Shell's settings.json, VS Code
# settings). Two levels of ownership:
#   source   copied once, only when nothing exists at the path yet; then the user's file.
#   managed  JSON keys merged into the file on every activation (jq `. * managed`): the
#            few values the workstation owns, e.g. the theme. Every other key stays as the
#            user or the application left it. Requires a JSON file; lines that are comments
#            (VS Code writes some) are dropped by the merge.
# Re-seed by deleting the file.
let
  cfg = config.workstation.seed;
  jq = lib.getExe pkgs.jq;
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
          managed = lib.mkOption {
            type = lib.types.attrsOf lib.types.anything;
            default = { };
            description = "JSON keys enforced in the file on every activation (deep merge).";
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

        # Rewrites $1 only when the merge changes it (applications watching it reload once),
        # atomically (same directory, then rename), and leaves an unparsable file alone.
        mergeJson() {
          local target=$1 managed=$2 current merged
          current=$(${lib.getExe pkgs.gnused} '/^[[:space:]]*\/\//d' "$target" 2>/dev/null) || true
          if ! merged=$(${jq} --slurpfile m "$managed" '. * $m[0]' 2>/dev/null <<<"$current"); then
            warnEcho "Not merging managed keys into $target: not valid JSON"
            return 0
          fi
          if [[ $merged != "$(${jq} . <<<"$current")" ]]; then
            if [[ -v DRY_RUN ]]; then
              echo "Would merge managed keys into $target"
              return 0
            fi
            local tmp
            tmp=$(mktemp "$target.XXXXXX")
            printf '%s\n' "$merged" > "$tmp"
            chmod --reference="$target" "$tmp"
            run mv -f "$tmp" "$target"
          fi
        }
      ''
      + lib.concatStrings (
        lib.mapAttrsToList (
          path: file:
          let
            target = lib.escapeShellArg "${config.home.homeDirectory}/${path}";
          in
          ''
            seedFile ${lib.escapeShellArg file.source} ${target} ${lib.escapeShellArg file.mode}
          ''
          + lib.optionalString (file.managed != { }) ''
            mergeJson ${target} ${pkgs.writeText "managed.json" (builtins.toJSON file.managed)}
          ''
        ) cfg
      )
    )
  );
}
