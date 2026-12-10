{
  lib,
  osConfig,
  pkgs,
  ...
}:

# fcitx5 reads ~/.config/fcitx5/profile in preference to the system default and rewrites
# it itself, so the declared input methods (modules/nixos/desktop/input-method.nix) are
# synchronised on every activation: through fcitx5's DBus controller while it runs (it
# applies and saves the list at once), otherwise by writing the file.
let
  profile = osConfig.i18n.inputMethod.fcitx5.settings.inputMethod;
  group = profile."Groups/0";
  itemKeys = lib.sort lib.lessThan (
    lib.filter (lib.hasPrefix "Groups/0/Items/") (lib.attrNames profile)
  );
  items = map (k: profile.${k}) itemKeys;

  busctl = "${pkgs.systemd}/bin/busctl";
  controller = "org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1";
  quote = s: ''"${s}"'';
  # As `busctl call ... InputMethodGroupInfo` prints it.
  expected = lib.concatStringsSep " " (
    [
      "sa(ss)"
      (quote group."Default Layout")
      (toString (lib.length items))
    ]
    ++ lib.concatMap (i: [
      (quote i.Name)
      (quote i.Layout)
    ]) items
  );
  setArgs = lib.escapeShellArgs (
    [
      group.Name
      group."Default Layout"
      (toString (lib.length items))
    ]
    ++ lib.concatMap (i: [
      i.Name
      i.Layout
    ]) items
  );
  file = pkgs.writeText "fcitx5-profile" (lib.generators.toINI { } profile);
in
{
  home.activation.fcitx5Profile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # "section|key=value" for every non-empty entry, sorted: fcitx5 and Nix order and
    # comment the file differently.
    fcitx5ProfileEntries() {
      ${lib.getExe pkgs.gawk} '/^\[/ { section = $0; next }
        /^[^#][^=]*=./ { print section "|" $0 }' "$1" 2>/dev/null | sort
    }
    export XDG_RUNTIME_DIR=''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
    fcitx5Profile=$HOME/.config/fcitx5/profile
    if current=$(${busctl} --user --timeout=3 call ${controller} InputMethodGroupInfo s ${lib.escapeShellArg group.Name} 2>/dev/null); then
      if [[ $current != ${lib.escapeShellArg expected} ]]; then
        run ${busctl} --user --timeout=3 call ${controller} SetInputMethodGroupInfo 'ssa(ss)' ${setArgs}
        run ${busctl} --user --timeout=3 call ${controller} Save
      fi
    elif [[ $(fcitx5ProfileEntries "$fcitx5Profile") != "$(fcitx5ProfileEntries ${file})" ]]; then
      run install -D -m 0600 ${file} "$fcitx5Profile"
    fi
  '';
}
