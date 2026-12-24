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
      # The terminal's colours, like the other tools (shell.nix).
      options = {
        syntax-theme = "ansi";
        navigate = true; # n and N go from file to file
        line-numbers = true;
        minus-style = "red";
        minus-emph-style = "red bold reverse";
        plus-style = "green";
        plus-emph-style = "green bold reverse";
        file-style = "cyan bold";
        file-decoration-style = "brightblack ul";
        hunk-header-style = "brightblack";
        hunk-header-decoration-style = "none";
        line-numbers-minus-style = "red";
        line-numbers-plus-style = "green";
        line-numbers-zero-style = "brightblack";
        line-numbers-left-style = "brightblack";
        line-numbers-right-style = "brightblack";
      };
    };

    gh = {
      enable = true;
      settings.git_protocol = "ssh";
    };
  };
}
