# Dotfiles

My personal configuration files, managed with [chezmoi](https://www.chezmoi.io/).

## How it works

One Go-templated source tree under `home/` renders into a different home directory on
every machine, branched on a handful of variables and topped up with out-of-band secrets:

![chezmoi Configuration Workflow](assets/chezmoi-configuration-workflow.jpg)

## Key Variables

The following variables are used in generating appropriate configurations for different environments and contexts:
- **Host type (`.host.type`)**: `native`, `wsl`, or `container` (for dev containers and possibly other containerized environments)
- **Host purpose (`.host.purpose`)**: `personal`, `work`, or `unknown`
- **Operating system (`.chezmoi.os`)**: OS-specific settings, including the shell (zsh on macOS, Bash everywhere else)
- **Hostname (`.chezmoi.hostname`)**: Special handling for specific machines (e.g., personal desktop with Git signing keys)

## Private VS Code Settings

You can store private VS Code settings (such as API keys, tokens, or machine-specific configurations) securely using [chezmoi's keyring integration](https://www.chezmoi.io/user-guide/password-managers/keychain-and-windows-credentials-manager/).

**Setup command**:
```bash
chezmoi secret keyring set --service "vscode" --user="local-settings"
```

**Value format**: Enter your settings as a one-line, comma-separated list of JSON key-value pairs:
```
"setting1": value1, "setting2": value2
```

These settings are automatically appended to your VS Code `settings.json` on any Windows or macOS host. The entry must exist before you apply, or `chezmoi apply` will fail.

## macOS Setup

Assumes an Apple Silicon Mac using the default shell, zsh.

1. Install [Homebrew](https://brew.sh), then some tools these dotfiles expect:
   ```bash
   eval "$(/opt/homebrew/bin/brew shellenv zsh)"
   brew install chezmoi git-delta
   brew install --cask git-credential-manager font-caskaydia-cove-nerd-font
   ```
2. Install VS Code, [lazygit](https://github.com/jesseduffield/lazygit/tree/master#installation), `ccstatusline` for Claude Code's status line, [Rex](https://www.superlogical.com/rex/docs), and the two apps behind the [keyboard shortcuts](#keyboard-shortcuts): [kanata](https://github.com/jtroo/kanata) and [Hammerspoon 2](https://github.com/Hammerspoon/Hammerspoon2). Also install [Espanso](https://espanso.org) for text expansion, and allow it under System Settings > Privacy & Security > System & App Protection Override.
3. Store the secrets in the Keychain. The company name and email are only used on work machines, by the prompt and Espanso. The email must be set there before applying:
   ```bash
   chezmoi secret keyring set --service=vscode --user=local-settings
   chezmoi secret keyring set --service=company --user=name
   chezmoi secret keyring set --service=company --user=email
   ```
4. Initialize, review, and apply. Choose `native` as the host type:
   ```bash
   chezmoi init bijancamp/dotfiles
   chezmoi diff
   chezmoi apply -v
   ```

On work Macs, Git uses the work identity and GitHub account by default, and the personal ones for
repos under `~/Repos/GH/bijancamp/`. If a clone picks the wrong account, put the username in the URL:
`https://bijancamp@github.com/...`.

Machine-local additions go in `~/.zsh_aliases_additional` and `~/.zshrc_local_end`.

### Keyboard Shortcuts

kanata (`~/.config/kanata`) remaps individual keys, and Hammerspoon 2 (`~/.config/Hammerspoon2`) handles the hotkeys for text navigation, apps, and windows. Many of them use MiniHyper, which is the physical Left Ctrl key sending Ctrl+Cmd.

They need some settings that chezmoi doesn't manage:
- **Hammerspoon 2 > Settings**: turn on "Launch at login". In the permissions tab, request Accessibility and Event Posting. macOS 27.3 and later list both under System Settings > Privacy & Security > System & App Protection Override. Reopen Hammerspoon 2 after allowing them.
- **System Settings > Keyboard > Keyboard Shortcuts > Accessibility**: turn off "Invert colors" and "Contrast", which use the same keys as `MiniHyper-Option-8`, `,` and `.`.
- **Beyond Compare > Install Command Line Tools**: needed by `MiniHyper-c`, which compares the last two copied texts. Also set "Open sessions in" to "A new window" in its Tabs settings, or comparisons may open in a background tab. If macOS asks, also allow Hammerspoon 2 to paste from other apps, under System Settings > Privacy & Security.
- **Rex > Settings > Terminal > Keyboard**: make the Option key send Alt, so that `Option-f`, `Option-b` and `Option-d` work in the shell.

After changing either config, check it with `kanata --check --cfg ~/.config/kanata/kanata.kbd`, or choose "Reload Config" from Hammerspoon's menu bar icon.

## Dev Container Setup

### VS Code Settings

I use the following settings provided by the [VS Code Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers):

```json
{
    "dev.containers.copyGitConfig": false,
    "dotfiles.installCommand": "install-devcontainer.sh",
    "dotfiles.repository": "bijancamp/dotfiles",
    "dotfiles.targetPath": "~/.local/share/chezmoi"
}
```

These settings ensure that:
- The host's .gitconfig is not automatically copied into the container (we generate it within the container via a chezmoi template)
- This repository is cloned to the default chezmoi source path within the container
- The custom installation script is executed after the repo is cloned

### install-devcontainer.sh

Automates the initial setup of chezmoi and dotfiles within dev containers.

![install-devcontainer.sh execution output](assets/install-devcontainer-output.png)

**What it does**:
- Installs chezmoi
- Initializes chezmoi for containers with purpose "unknown"
- Applies dotfiles

**Usage**: This script is automatically executed by VS Code when creating dev containers (via the `dotfiles.installCommand` setting). Run `chezmoi init --apply` after the container has finished starting to reapply the dotfiles with the necessary purpose.
