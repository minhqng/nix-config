_:

{
  programs = {
    git = {
      enable = true;
      # git itself is installed system-wide (recovery without a working profile).
      package = null;
      settings = {
        init.defaultBranch = "main";
        pull.ff = "only";
        fetch.prune = true;
        push.default = "simple";
        push.autoSetupRemote = true;
        rerere.enabled = true;
        merge.conflictStyle = "zdiff3";
        diff.algorithm = "histogram";
        core.editor = "nano";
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
