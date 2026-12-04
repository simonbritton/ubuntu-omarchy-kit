# ubuntu-omarchy-kit — instructions for Claude Code

This repo sets up an Ubuntu (WSL or bare-metal) dev machine with an Omarchy-style shell.
When the user asks to "set up this machine", "run the kit" or similar, follow these steps in order.

## 1. Look before acting
- Run `./install.sh --check` and `cat /etc/os-release`, and `grep -qi microsoft /proc/version && echo WSL`.
- If `kit.local.conf` already exists, read it and treat its answers as given. Skip questions already answered.

## 2. Ask once (one AskUserQuestion call, at most 4 questions)
- Prompt badge: none / WORK / HOME / custom text (and colour).
- Git identity: name + email (suggest their GitHub noreply address for public work).
- Which optional extras: Azure CLI, Google Cloud CLI, PowerShell (+ M365 modules), Ansible, storage tools (open-iscsi, fio).
- WSL only: isolate this distro from Windows (wsl/isolate.sh)? Default no.

Write the answers to `kit.local.conf` (git-ignored; see `kit.local.conf.example`). Never commit it, and never put
personal details into tracked files.

## 3. System part (needs sudo)
- Test `sudo -n true`. If it works, run `./install.sh --system` yourself.
- If it needs a password, ask the user to run it in their own terminal: `./install.sh --system`
  (or in Claude Code: `! ./install.sh --system`). Wait for them to say it finished.

## 4. User part (no sudo) — run it yourself
- `./install.sh --user`, then `./install.sh --check`. Fix anything it reports as missing except sign-ins.

## 5. Hand back to the user
Tell them, briefly, what is left that only they can do:
- `gh auth login` (HTTPS), and `az login` / `gcloud auth login` if those were installed.
- Fonts on the *client* side: VS Code renders the terminal on the machine with the window. On WSL that means
  installing JetBrainsMono Nerd Font **on Windows** (https://www.nerdfonts.com/font-downloads), then pasting
  `vscode/settings.json` into VS Code user settings.
- If WSL isolation was chosen: `sudo ./wsl/isolate.sh <hostname> <windows-username>`, then `wsl --terminate <distro>` from Windows.
- Open a new terminal (or `exec bash`) to load the shell.

## Rules
- Re-running is safe; prefer `--check` over guessing.
- Never print secrets or token values. Never run sign-in commands for the user.
- Personal or machine-only tweaks go in `~/.config/bash/local.bash`, not in this repo.
