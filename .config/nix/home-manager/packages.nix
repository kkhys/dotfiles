{
  lib,
  pkgs,
  hostSpec,
  ...
}:

{
  home.packages = with pkgs; [
    ghq

    # Agent tooling shells out to a bare `python3`. macOS only offers 3.9.6
    # behind an xcrun shim, below the 3.10 claude_agent_sdk requires, and the
    # shim fails inside a nix devShell, where DEVELOPER_DIR carries no interpreter.
    python3
    uv
    shellcheck

    bat
    eza
    zsh-completions

    jq
  ]
  ++ lib.optionals hostSpec.isWork [
    # The saved MiiTel test logins are refreshed with passwords read from Keeper.
    pkgs.keeper-commander
  ];
}
