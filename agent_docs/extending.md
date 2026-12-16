# Extending the configuration

Patterns for the most common additions. In every case, the closest existing example in the tree is the authoritative reference — match its structure rather than the snippets here.

## Add a Nix package (user-level)

Edit `.config/nix/home-manager/packages.nix` and add to `home.packages`. For work-only packages, append a `++ lib.optionals hostSpec.isWork [ ... ]` list and add `lib` / `hostSpec` to the module arguments (`programs/mise.nix` gates its work-only tools the same way with `lib.optionalAttrs`).

## Add a Homebrew package or cask

Three files, choose by scope:

- All hosts → `.config/nix/hosts/common/homebrew.nix`
- Personal only → `.config/nix/hosts/personal/homebrew.nix`
- Work only → `.config/nix/hosts/work/homebrew.nix`

Host scoping comes from which host imports the file — no `lib.mkIf` needed. Use `homebrew.brews` for formulae and `homebrew.casks` for GUI apps.

## Add a Homebrew tap

A package from a third-party tap needs the tap registered first, in three places (see `anomalyco/tap/hex` for a worked example):

1. `.config/nix/flake.nix` — a `flake = false` input pointing at the `homebrew-<name>` repository
2. `.config/nix/darwin/homebrew.nix` — the repository-to-input mapping in `nix-homebrew.taps` (`homebrew.taps` is derived from it)
3. The host's `homebrew.nix` — the package itself, written fully qualified as `<owner>/<tap>/<package>`

Taps are pinned to the flake input, so `nix flake update` is what moves them; `brew update` cannot write to the read-only store copy.

## Add a Home Manager program module

1. Create `.config/nix/home-manager/programs/<tool>.nix` modeled on the closest existing one (e.g. `git.nix`, `zsh.nix`, `fzf.nix`)
2. Import it from `.config/nix/home-manager/default.nix`

If the tool needs raw config files rather than a `programs.<tool>` HM module, manage them as symlinks instead (see below).

## Add a dotfile symlink

Edit `.config/nix/home-manager/dotfiles.nix`:

- For `~/.config/<...>` files, append to the `configFiles` list. An entry may name a directory instead of a file (`karabiner`) when the tool wants the whole directory linked
- For files at `$HOME`, add an entry to `home.file` using the `mkLink` helper defined in the same file

`mkLink` produces an out-of-store symlink back into this repo, so edits in the working tree are picked up without rebuilding.

## Add an agent skill or MCP server

- A third-party skill: add a `flake = false` input for its repository in `.config/nix/flake.nix` (see `skills-gh-stack`), then map the skill name to the directory holding its `SKILL.md` in `skills` in `.config/nix/home-manager/skills.nix`. It is linked into both `~/.agents/skills` (Codex) and `~/.claude/skills` (Claude Code); like the Homebrew taps, `nix flake update` is what moves it
- Your own skill or MCP server: add it to the `base` plugin of `kkhys/claude-code-marketplace` (Claude Code) or `kkhys/codex-plugins` (Codex) and bump that plugin's version. Claude Code picks it up through `enabledPlugins` in `.config/claude/settings*.json`, where the `mcp__plugin_base_<server>__*` permission entries also live; Codex refreshes its git marketplaces at launch. Nothing in this repo needs to change
- Codex settings: `.config/codex/config.toml` (personal) and `config-work.toml` (work) are both the declared config and the file Codex writes to through the `~/.codex/config.toml` link; `dotfiles.nix` picks the file by `hostSpec.isWork`, like the Claude settings. Codex has no include, so a setting meant for both hosts is changed in both files. After changing something in Codex (`/model`, `codex plugin add`, trusting a project), review the diff here and commit or revert it. There is no second layer to fall back to, so do not add one under `/etc/codex`
- Orca (work only) writes a `[projects."…/orca/workspaces/…"]` trust table into the Codex config for every worktree it creates and removes it with the worktree. Codex already trusts a worktree through its main checkout, so the `codex-orca-trust` clean filter (`.gitattributes`, `.config/codex/strip-orca-trust.awk`, defined for the work host in `programs/git.nix`) keeps those tables out of commits and diffs. Git still lists the file as modified after Orca writes, because a size change marks it dirty before the filter runs; `git add` on the file clears that

## Change the pi coding agent setup

pi is the `pi` flake input, installed from `home-manager/packages.nix`; `nix flake update pi` moves it. Everything under `.config/pi/` is pi-only and linked into `~/.pi/agent/` by `dotfiles.nix` (`auth.json` and `sessions/` stay outside the repo). Only AGENTS.md is shared with Claude Code and Codex. Skills come from `~/.agents/skills` (see above), so nothing pi-specific is needed for them.

- Settings: `.config/pi/settings.json`. pi writes to it through the link (`/model` + Ctrl+S, `/settings`), so review the diff afterwards like the Codex config
- Permissions: `.config/pi/permissions.json` holds `deny` and `ask` globs per tool (`bash`, `read`, `edit`, `write`), read by `extensions/permission-gate/`. `*` matches anything in a command and one segment in a path, `**` crosses segments, `~/` and `//` anchor a path. Run `node --test .config/pi/extensions/permission-gate/rules.test.ts` after touching the matcher
- Extensions: only pi's own code. Copy from `packages/coding-agent/examples/extensions/` in the pinned source (`nix eval --raw --impure --expr '(builtins.getFlake (toString ./.config/nix)).inputs.pi.outPath'`), a file as `extensions/<name>.ts` or a directory as `extensions/<name>/index.ts`; pi discovers one level deep, so helper files and tests live inside a directory. After `nix flake update pi`, diff the copied files against the new examples
- Subagents and workflow prompts: `.config/pi/agents/*.md` (frontmatter `name`, `description`, `tools`, optional `model`) and `.config/pi/prompts/*.md` (`/name` commands)
- Model presets: `.config/pi/presets.json`, one entry per `/preset` name; add a provider's entry after its `/login`
- MCP servers: none yet. Create `.config/pi/mcp.json` and link it as `.pi/agent/mcp.json` in `dotfiles.nix`; set `exposure: "direct"` on a server whose tools the model should see like built-in tools

## Add a new host

1. Create `.config/nix/hosts/<host>/default.nix` modeled on `hosts/personal/default.nix`. It only sets `hostSpec.{hostName,username,isWork}` and imports a sibling `homebrew.nix` for host-only packages — hostname, primary user, and the `dr` / `drb` / `drc` aliases all derive from `hostSpec` automatically
2. Add `<host> = mkHost "<host>";` to `darwinConfigurations` in `.config/nix/flake.nix`
3. Apply with `sudo darwin-rebuild switch --flake .config/nix#<host>`

## Verify

Before committing:

```bash
sudo darwin-rebuild build --flake .config/nix#personal   # build only, no activation
nix flake check .config/nix
(cd .config/nix && nix fmt)                              # nixfmt-tree, from the flake's formatter output
```

Build on the host you actually use; for cross-host changes, build both `personal` and `work` if possible.
