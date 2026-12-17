{ hostSpec, lib, ... }:

{
  programs.git = {
    enable = true;

    signing = {
      key = "76CE0B6DCAA73B7FDF6DCACE72B1E765559945ED";
      signByDefault = true;
      format = "openpgp";
      signer = "/etc/profiles/per-user/${hostSpec.username}/bin/gpg";
    };

    ignores = [
      ".DS_Store"
      "**/.claude/settings.local.json"
      ".claude/worktrees/"
      ".serena"
      ".playwright-mcp"
    ];

    settings = {
      user = {
        name = "kkhys";
        email = "kkhys@pm.me";
      };

      alias = {
        d = "diff";
        co = "checkout";
        ci = "commit";
        ca = "commit -a";
        ps = "!git push origin $(git rev-parse --abbrev-ref HEAD)";
        pl = "!git pull origin $(git rev-parse --abbrev-ref HEAD)";
        cm = "!git co main && git pl";
        st = "status";
        br = "branch";
        ba = "branch -a";
        bm = "branch --merged";
        bn = "branch --no-merged";
        us = "reset --soft HEAD^";
        c1 = "commit --allow-empty -m 'chore: initialize feature branch'";
      };

      core = {
        quotepath = false;
        autocrlf = "input";
        ignorecase = false;
      };

      credential = {
        helper = "osxkeychain";
      };

      push = {
        default = "current";
      };

      pull = {
        ff = "only";
      };

      # The base plugin's Stop hook treats a [gone] upstream as merged. Without
      # pruning, a squash-merged branch keeps its remote-tracking ref forever.
      fetch = {
        prune = true;
      };

      merge = {
        ff = false;
      };

      ghq = {
        root = "~/projects";
      };

      # The dotfiles repo's .gitattributes routes the Codex configs through this
      # so Orca's per-worktree trust entries never show up as diffs there. Git
      # runs it from the top of the working tree, so the relative path resolves.
      # Work only, like Orca itself; git ignores the attribute where it is undefined.
      filter = lib.optionalAttrs hostSpec.isWork {
        codex-orca-trust.clean = "awk -f .config/codex/strip-orca-trust.awk";
      };
    };
  };
}
