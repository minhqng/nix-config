_:

{
  programs = {
    git = {
      enable = true;
      # Git executable is provided system-wide by modules/nixos/tools.nix for recovery;
      # set package = null to avoid duplicate user package ownership.
      package = null;

      settings = {
        user = {
          name = "minhqng";
          email = "minhnq.181005@gmail.com";
        };

        init.defaultBranch = "main";

        pull.ff = "only";
        fetch.prune = true;

        core.editor = "nano";

        push.default = "simple";
        rerere.enabled = true;

        merge.conflictStyle = "zdiff3";
      };
    };

    delta = {
      enable = true;
      enableGitIntegration = true;
    };

    gh = {
      enable = true;
      settings.git_protocol = "ssh";
    };
  };
}
