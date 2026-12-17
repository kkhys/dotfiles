{ lib, ... }:

{
  # Only the first install: the standalone build replaces itself when the update
  # prompt at startup is accepted. PATH is fixed because the installer appends to
  # ~/.zprofile, a read-only store link, when ~/.local/bin is missing from PATH
  # or another package manager's codex is on it.
  home.activation.codexInstall = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ ! -x "$HOME/.local/bin/codex" ]; then
      if ! (
        export PATH="$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        installer="$(curl -fsSL https://chatgpt.com/codex/install.sh)" \
          && printf '%s\n' "$installer" | CODEX_NON_INTERACTIVE=1 sh
      ); then
        echo "warning: codex install skipped (offline?)" >&2
      fi
    fi
  '';
}
