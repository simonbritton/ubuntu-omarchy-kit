# ubuntu-omarchy-kit

One-shot setup for a fresh Ubuntu 24.04 machine (WSL or bare-metal) used with VS Code and Claude Code:
an [Omarchy](https://omarchy.org)-inspired terminal on stock Ubuntu bash.

## Quick start

```bash
git clone https://github.com/<you>/ubuntu-omarchy-kit.git && cd ubuntu-omarchy-kit
```

**With Claude Code** (open the folder, start `claude`) — one prompt:

> Set up this machine with the kit.

Claude reads `CLAUDE.md`, checks the machine, asks a few questions (prompt badge, git identity, extras),
and runs the installer.

**Without Claude:**

```bash
cp kit.local.conf.example kit.local.conf   # edit: badge, git name/email, extras
./install.sh                               # system part (sudo) + user part, then a check
exec bash
```

## What you get

| Area | Contents |
|---|---|
| CLI tools (apt) | git, curl, jq, build-essential, eza, bat, fd, fzf, zoxide, ripgrep, btop, tldr, tmux |
| User tools (`~/.local/bin`) | starship, lazygit, neovim, fastfetch — latest GitHub releases |
| Font | JetBrainsMono Nerd Font (`~/.local/share/fonts`) |
| Shell | `eza` listings with icons, `bat` as `cat`, zoxide-powered `cd`, fzf on Ctrl+R / Ctrl+T / Alt+C, `g`, `gs`, `lg`, `n` |
| Prompt | Minimal starship prompt with an optional coloured badge (e.g. `[ WORK ]`) to tell machines apart |
| Git | `main` default branch, GitHub HTTPS auth through `gh` |
| Optional | GitHub CLI (on by default), Azure CLI, Google Cloud CLI, PowerShell + Microsoft.Graph / ExchangeOnlineManagement, Ansible, open-iscsi + fio, Claude Code |
| WSL (optional) | `wsl/isolate.sh`: no Windows drives mounted and no Windows PATH, with only the folders VS Code Remote-WSL needs mounted read-only |

## Commands

```
./install.sh            everything (asks for sudo once)
./install.sh --system   apt repos + packages
./install.sh --user     tools, font, dotfiles, git, Claude Code (no sudo)
./install.sh --check    what's installed / missing; changes nothing
```

Every step checks before it acts, so it's safe to re-run. Existing `~/.bashrc` and `~/.config/starship.toml`
are backed up before they change.

## Customising

- `kit.conf`: public defaults and feature toggles.
- `kit.local.conf`: your answers (git-ignored).
- `~/.config/bash/local.bash`: machine-only aliases and PATHs, loaded automatically, never part of the repo.

## After install (only you can do these)

- `gh auth login` (and `az login`, `gcloud auth login` if installed).
- **On WSL**, VS Code draws the terminal on Windows, so install JetBrainsMono Nerd Font on Windows too,
  then add `vscode/settings.json` to your VS Code user settings.

## Uninstall

Remove the `# >>> omarchy-kit >>>` block from `~/.bashrc`, delete `~/.config/bash/omarchy-style.bash`, and
restore `~/.config/starship.toml` from its `.bak-*` copy.
