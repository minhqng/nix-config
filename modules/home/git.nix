{ ... }:

{
  programs.git = {
    enable = true;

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
}
