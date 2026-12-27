# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Personal dotfiles managed with [chezmoi](https://www.chezmoi.io/). chezmoi renders
source files (many of them Go-templated) into the home directory of whatever machine
they're applied to, branching configuration by OS, host type, and host purpose. There
is no build/test/lint step — "running" the project means applying source state to the
target home directory with `chezmoi apply`.

## Source root is `home/`, not the repo root

`.chezmoiroot` contains `home`, so **all managed source state lives under `home/`.**
The repo root holds only meta files (`README.md`, `LICENSE`, `install-devcontainer.sh`,
`.vscode/`, `.specstory/`, `assets/`). When adding or editing a managed file, work
inside `home/`. The repo-root `.vscode/settings.json` only exists to give the `dot_*`
and `*.tmpl` source files correct syntax highlighting while editing.

## Filename conventions encode the target (source → target)

chezmoi derives each target path and its attributes from the source filename:
- `dot_bashrc` → `~/.bashrc` (the `dot_` prefix becomes a leading `.`)
- `*.tmpl` → rendered as a Go text/template, suffix stripped (`dot_gitconfig.tmpl` → `~/.gitconfig`)
- `empty_dot_hushlogin` → `~/.hushlogin`, kept even though zero-length (`empty_` permits empty files)
- `AppData/...` mirrors the Windows `%LOCALAPPDATA%`/`%APPDATA%` tree verbatim (Windows Terminal, VS Code, lazygit, TouchCursor)
- `private_Library/private_Application Support/...` mirrors `~/Library/Application Support` on macOS (VS Code); `private_` keeps the directories at mode 0700
- `.chezmoitemplates/` holds shared partials included via `{{ template "name" . }}` (used by the lazygit configs, the VS Code settings, and the shell config shared by Bash and zsh)

Renaming a source file relocates where it lands. Never rename without understanding the mapping.

## Templating model — the variables that drive everything

Every `.tmpl` branches on a small set of variables, set once at `chezmoi init` via the
`promptChoice`/`promptString` calls in `home/.chezmoi.toml.tmpl` and persisted to the
machine's local chezmoi config:
- `.chezmoi.os` — `windows` / `linux` / `darwin`
- `.chezmoi.hostname` — `DESKTOP-DIGAGVV` is the personal desktop; it is the only host that gets GPG commit signing and the WSL/native Ubuntu terminal profiles
- `.host.type` — `native` / `wsl` / `container`
- `.host.purpose` — `personal` / `work` / `unknown`

The same source tree therefore renders very differently per machine. `dot_gitconfig.tmpl`
is the clearest example: it selects entirely different `user`/`credential`/`includeIf`
blocks for Windows-personal vs Windows-work vs Linux-native/WSL vs dev-container vs macOS, keyed
on these variables.

## Secrets — never inline them

Secret values are pulled at render time from the OS keyring via the `keyring` template
function (`keyring "<service>" "<user>"`):
- `keyring "vscode" "local-settings"` — appends private VS Code settings as trailing JSON (Windows and macOS; a missing item aborts apply)
- `keyring "git" ...` — work gitconfig `includeIf` path conditions
- `keyring "ado" ...` / `keyring "wt" ...` — Azure DevOps org name (used in the container init MCP setup) and the starting directory for Claude Code agents view in Windows Terminal
- `keyring "company" "name"` — company name for the work shell-prompt context segment; unlike the others it is read at shell startup in `dot_bashrc.tmpl` and `dot_zshrc.tmpl` via `chezmoi secret keyring get --service=company --user=name ... || true` (only on `work` hosts), so a missing item degrades to empty (→ `Unknown`) rather than aborting apply
- `keyring "company" "email"` — work email that Espanso's `email\` and `upn\` triggers expand to (macOS `work` hosts; a missing item aborts apply)

Set one with e.g. `chezmoi secret keyring set --service vscode --user local-settings`.
Separately, `home/.chezmoiexternal.toml` clones a private repo (`secretfiles`) into
`~/.secretfiles`, which holds the work gitconfig that templates `include`. Anything from
keyring or `.secretfiles` is intentionally out-of-band — do not commit it here.

## File inclusion is OS/host-gated

`home/.chezmoiignore.tmpl` excludes files per environment: Windows-only files (`AppData`,
`.minttyrc`, `.gitconfig-windows`) are ignored on non-Windows; `.config/lazygit` and
`.hushlogin` are ignored on Windows; the Bash files and `.inputrc` are ignored on macOS;
`.zshrc`, `.zprofile`, `Library`, `.config/kanata`, and `.config/Hammerspoon2` are ignored
everywhere but macOS; and
`.gitconfig-user-personal-signing` is ignored except on `DESKTOP-DIGAGVV` and Windows work
machines (where repos opt in via the unmanaged `~/.gitconfig-user-local`). If
a file you expect isn't applying, check this file first.

## Common commands

Run from anywhere — chezmoi resolves the source via its own config, with `home/` as the
implicit source root.

```bash
chezmoi diff                       # preview what apply would change
chezmoi apply -v                   # render source -> home dir (the "deploy")
chezmoi cat ~/.bashrc              # render a single target and print it (no write) — use to test template changes
chezmoi execute-template '{{ .host.purpose }}'   # eval arbitrary template logic / inspect a variable
chezmoi data                       # dump all template variables for this machine
chezmoi managed                    # list every path chezmoi controls
chezmoi init --apply --promptChoice="Host type=container" --promptChoice="Host purpose=unknown"   # re-init non-interactively
```

**Editing-workflow caveat:** editing a source file under `home/` does **not** change the
live config until you `chezmoi apply`. To check template output without applying, use
`chezmoi cat <target>` or `chezmoi execute-template`. The managed shell config provides
wrapper aliases that apply-and-reload in one step: `cha` (apply), `chd` (diff), `che`
(edit), `chia` (init --apply), `chu` (update); each re-sources `~/.bashrc` (`~/.zshrc` on
macOS) afterward.

## Shell environment

Bash is used on Windows and Linux (`home/dot_bashrc.tmpl`), and zsh on macOS
(`home/dot_zshrc.tmpl`, plus `home/dot_zprofile` for Homebrew). Both include
`home/.chezmoitemplates/shell_common.sh`, which holds the PATH setup, aliases, chezmoi
wrappers, and `cl`. Put anything portable there, and make sure it works in both shells; it
receives a `.shell` value (`bash` or `zsh`) for the few places they differ. Prompt,
completion, key bindings, and shell integrations are defined separately in each rc file.

`~/.bash_profile` simply sources `~/.bashrc`. Between the bashrc and the shared partial, Bash gets: a git-aware colored prompt whose context segment
is computed from `.host.purpose` (and, on work hosts, the `keyring "company" "name"` value), a large family of `g*` git aliases (run `g?`
for a formatted, colorized listing), the chezmoi apply-and-reload wrapper functions (`ch?`, `cd?`, and `cl?` list those alias families the same way), and
OS/purpose-gated sections — Windows work machines get `build`/`rebuild` MSBuild helpers
(`build_closest` walks up to the nearest buildable dir), and the `container` branch's
`chezmoi-init-for-containers` installs Claude Code MCP servers. It also sources
`~/.bash_aliases_additional`, which is **not** managed by chezmoi (machine-local additions). The
zsh equivalents are `~/.zsh_aliases_additional` and `~/.zshrc_local_end`.

## macOS keyboard shortcuts

These port the Windows setup (TouchCursor, PowerToys Keyboard Manager, and AutoHotkey) in two layers.
`home/dot_config/kanata/kanata.kbd` remaps individual keys, including Left Ctrl to MiniHyper
(Ctrl+Cmd). `home/dot_config/Hammerspoon2/` binds the hotkeys: `init.js` loads `navigation.js`,
`apps.js`, `windows.js`, and `clipboard.js`, which share `common.js`. Changing the modifier means changing both
layers.

Hammerspoon **2** configs are JavaScript, and its API differs from the Lua-based Hammerspoon 1, so
check <https://www.hammerspoon.org/2> rather than relying on v1 examples. Only `apps.js.tmpl` is
templated, to include the hotkeys for the browser on `work` hosts. `BROWSER` in that file sets which
one (Chrome or Island).

## macOS text expansion

Espanso's matches are in `home/private_Library/private_Application Support/espanso/match/`. Keep
`base.yml` untemplated, because Espanso's `{{variable}}` syntax conflicts with chezmoi's. Matches that
need secrets go in `private_work.yml.tmpl`, which renders empty, and so isn't created, except on
`work` hosts.

## Dev containers

`install-devcontainer.sh` (wired via VS Code's `dotfiles.installCommand`) installs chezmoi
then runs `chezmoi init --apply` with `Host type=container` / `Host purpose=unknown`.
After the container starts, re-run `chezmoi init --apply` to set the real purpose; on a
`work` container that path also provisions the Claude Code MCP servers.
