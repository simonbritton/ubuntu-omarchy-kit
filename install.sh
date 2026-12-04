#!/usr/bin/env bash
# ubuntu-omarchy-kit installer. Safe to re-run: every step checks before it acts.
#
#   ./install.sh            system part (asks for sudo) then user part
#   ./install.sh --system   apt repos + packages only (needs sudo)
#   ./install.sh --user     everything that needs no sudo (tools, font, dotfiles, git, Claude)
#   ./install.sh --check    report what is installed / missing, change nothing
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=kit.conf
. "$KIT_DIR/kit.conf"
[ -f "$KIT_DIR/kit.local.conf" ] && . "$KIT_DIR/kit.local.conf"

MODE="${1:-all}"
BIN="$HOME/.local/bin"
OPT="$HOME/.local/opt"
ARCH="$(dpkg --print-architecture)"   # amd64 | arm64

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
miss() { printf '  \033[31m✗\033[0m %s\n' "$*"; MISSING=$((MISSING+1)); }
have() { command -v "$1" >/dev/null 2>&1; }
gh_latest_tag() { curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" | sed 's#.*/tag/##'; }

# ---------------------------------------------------------------- system (sudo)
apt_repo() {   # name keyurl keyring_is_ascii repo_line
  local name="$1" key="$2" ascii="$3" line="$4" kr="/etc/apt/keyrings/$1.gpg"
  if [ ! -f "/etc/apt/sources.list.d/$name.list" ]; then
    say "Adding apt repo: $name"
    sudo install -d -m 0755 /etc/apt/keyrings
    if [ "$ascii" = 1 ]; then curl -fsSL "$key" | sudo gpg --dearmor --yes -o "$kr"
    else curl -fsSL "$key" | sudo tee "$kr" >/dev/null; fi
    sudo chmod a+r "$kr"
    echo "deb [arch=$ARCH signed-by=$kr] $line" | sudo tee "/etc/apt/sources.list.d/$name.list" >/dev/null
    NEED_UPDATE=1
  fi
}

do_system() {
  say "System packages (sudo)"
  sudo -v
  local codename release pkgs=()
  codename="$(. /etc/os-release && echo "$VERSION_CODENAME")"
  release="$(. /etc/os-release && echo "$VERSION_ID")"
  NEED_UPDATE=1

  sudo apt-get update -qq
  sudo apt-get install -y -qq ca-certificates curl gnupg lsb-release unzip wget xz-utils fontconfig

  [ "$INSTALL_CORE" = 1 ] && pkgs+=(git jq build-essential python3-venv apt-transport-https
                                    eza bat fd-find fzf zoxide ripgrep btop tldr tmux)
  if [ "$INSTALL_GH" = 1 ]; then
    apt_repo githubcli https://cli.github.com/packages/githubcli-archive-keyring.gpg 0 \
      "https://cli.github.com/packages stable main"
    pkgs+=(gh)
  fi
  if [ "$INSTALL_AZURE" = 1 ]; then
    apt_repo azure-cli https://packages.microsoft.com/keys/microsoft.asc 1 \
      "https://packages.microsoft.com/repos/azure-cli/ $codename main"
    pkgs+=(azure-cli)
  fi
  if [ "$INSTALL_PWSH" = 1 ]; then
    apt_repo microsoft-prod https://packages.microsoft.com/keys/microsoft.asc 1 \
      "https://packages.microsoft.com/ubuntu/$release/prod $codename main"
    pkgs+=(powershell)
  fi
  if [ "$INSTALL_GCLOUD" = 1 ]; then
    apt_repo google-cloud-sdk https://packages.cloud.google.com/apt/doc/apt-key.gpg 1 \
      "https://packages.cloud.google.com/apt cloud-sdk main"
    pkgs+=(google-cloud-cli)
  fi
  [ "$INSTALL_ANSIBLE" = 1 ] && pkgs+=(ansible)
  [ "$INSTALL_STORAGE" = 1 ] && pkgs+=(open-iscsi fio)

  sudo apt-get update -qq
  [ ${#pkgs[@]} -gt 0 ] && sudo apt-get install -y -qq "${pkgs[@]}"
  ok "apt packages: ${pkgs[*]:-none}"
}

# ---------------------------------------------------------------- user (no sudo)
install_tarball_bin() {  # name url path-inside-tar
  local name="$1" url="$2" inner="$3" tmp
  tmp="$(mktemp -d)"
  curl -fsSL "$url" -o "$tmp/pkg.tar.gz"
  tar -xf "$tmp/pkg.tar.gz" -C "$tmp"
  install -m 0755 "$tmp/$inner" "$BIN/$name"
  rm -rf "$tmp"
  ok "$name installed to $BIN"
}

do_user_tools() {
  [ "$INSTALL_USER_TOOLS" = 1 ] || return 0
  say "User tools in $BIN"
  mkdir -p "$BIN" "$OPT"
  local a_starship a_lg a_ff a_nvim
  case "$ARCH" in
    amd64) a_starship=x86_64-unknown-linux-gnu; a_lg=x86_64; a_ff=amd64; a_nvim=x86_64 ;;
    arm64) a_starship=aarch64-unknown-linux-musl; a_lg=arm64; a_ff=aarch64; a_nvim=arm64 ;;
    *) echo "Unsupported arch $ARCH for user tools"; return 0 ;;
  esac

  [ -x "$BIN/starship" ] || install_tarball_bin starship \
    "https://github.com/starship/starship/releases/latest/download/starship-$a_starship.tar.gz" starship

  if [ ! -x "$BIN/lazygit" ]; then
    local v; v="$(gh_latest_tag jesseduffield/lazygit)"; v="${v#v}"
    install_tarball_bin lazygit \
      "https://github.com/jesseduffield/lazygit/releases/download/v$v/lazygit_${v}_Linux_$a_lg.tar.gz" lazygit
  fi

  [ -x "$BIN/fastfetch" ] || install_tarball_bin fastfetch \
    "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-$a_ff.tar.gz" \
    "fastfetch-linux-$a_ff/usr/bin/fastfetch"

  if [ ! -x "$BIN/nvim" ]; then
    curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$a_nvim.tar.gz" \
      | tar -xz -C "$OPT"
    ln -sf "$OPT/nvim-linux-$a_nvim/bin/nvim" "$BIN/nvim"
    ok "nvim installed to $OPT"
  fi
}

do_font() {
  [ "$INSTALL_FONT" = 1 ] || return 0
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  if [ ! -d "$dir" ]; then
    say "JetBrainsMono Nerd Font"
    mkdir -p "$dir"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz \
      | tar -xJ -C "$dir"
    have fc-cache && fc-cache -f "$dir" >/dev/null
    ok "font installed (Linux side)"
  fi
}

do_dotfiles() {
  say "Shell + prompt"
  mkdir -p "$HOME/.config/bash"
  install -m 0644 "$KIT_DIR/dotfiles/bash/omarchy-style.bash" "$HOME/.config/bash/omarchy-style.bash"

  local badge=""
  if [ -n "$KIT_LABEL" ]; then
    badge="[ $KIT_LABEL ](bold bg:$KIT_LABEL_COLOR fg:bright-white) "
  fi
  local target="$HOME/.config/starship.toml"
  [ -f "$target" ] && ! grep -q 'ubuntu-omarchy-kit' "$target" && cp "$target" "$target.bak-$(date +%Y%m%d%H%M%S)"
  # Use awk so the badge text needs no escaping for sed
  awk -v b="$badge" '{ gsub(/__BADGE__/, b); print }' "$KIT_DIR/dotfiles/starship.toml.tmpl" > "$target"
  ok "starship.toml written (badge: ${KIT_LABEL:-none})"

  if ! grep -q 'omarchy-kit' "$HOME/.bashrc" 2>/dev/null; then
    cp "$HOME/.bashrc" "$HOME/.bashrc.bak-$(date +%Y%m%d%H%M%S)" 2>/dev/null || true
    cat >> "$HOME/.bashrc" <<'EOF'

# >>> omarchy-kit >>>
[ -f ~/.config/bash/omarchy-style.bash ] && . ~/.config/bash/omarchy-style.bash
# <<< omarchy-kit <<<
EOF
    ok "~/.bashrc now sources omarchy-style.bash"
  fi
}

do_git() {
  say "Git"
  have git || { echo "  git not installed yet (run --system)"; return 0; }
  git config --global init.defaultBranch main
  git config --global pull.rebase false
  [ -n "$GIT_NAME" ]  && git config --global user.name  "$GIT_NAME"
  [ -n "$GIT_EMAIL" ] && git config --global user.email "$GIT_EMAIL"
  if have gh; then
    git config --global --replace-all 'credential.https://github.com.helper' ''
    git config --global --add 'credential.https://github.com.helper' '!gh auth git-credential'
    git config --global --replace-all 'credential.https://gist.github.com.helper' ''
    git config --global --add 'credential.https://gist.github.com.helper' '!gh auth git-credential'
  fi
  ok "git configured"
}

do_pwsh_modules() {
  [ "$INSTALL_PWSH_M365" = 1 ] && have pwsh || return 0
  say "PowerShell modules (Microsoft.Graph, ExchangeOnlineManagement) — takes a few minutes"
  pwsh -NoProfile -Command '
    Set-PSRepository PSGallery -InstallationPolicy Trusted
    foreach ($m in "Microsoft.Graph","ExchangeOnlineManagement") {
      if (-not (Get-Module -ListAvailable $m)) { Install-Module $m -Scope CurrentUser -Force }
    }'
  ok "PowerShell modules present"
}

do_claude() {
  if [ "$INSTALL_CLAUDE" = 1 ] && ! have claude && [ ! -x "$BIN/claude" ]; then
    say "Claude Code"
    curl -fsSL https://claude.ai/install.sh | bash
  fi
  if [ "$INSTALL_CLAUDE_RULES" = 1 ]; then
    mkdir -p "$HOME/.claude"
    if ! grep -q 'ubuntu-omarchy-kit rules: begin' "$HOME/.claude/CLAUDE.md" 2>/dev/null; then
      { echo; cat "$KIT_DIR/claude/CLAUDE.md"; } >> "$HOME/.claude/CLAUDE.md"
      ok "kit rules added to ~/.claude/CLAUDE.md"
    fi
  fi
}

do_user() {
  do_user_tools
  do_font
  do_dotfiles
  do_git
  do_pwsh_modules
  do_claude
}

# ---------------------------------------------------------------- check
do_check() {
  MISSING=0
  say "Commands"
  local cmds=(git curl jq)
  [ "$INSTALL_CORE" = 1 ]       && cmds+=(eza batcat fdfind fzf zoxide rg btop tldr)
  [ "$INSTALL_GH" = 1 ]         && cmds+=(gh)
  [ "$INSTALL_AZURE" = 1 ]      && cmds+=(az)
  [ "$INSTALL_GCLOUD" = 1 ]     && cmds+=(gcloud)
  [ "$INSTALL_PWSH" = 1 ]       && cmds+=(pwsh)
  [ "$INSTALL_ANSIBLE" = 1 ]    && cmds+=(ansible)
  [ "$INSTALL_STORAGE" = 1 ]    && cmds+=(iscsiadm fio)
  [ "$INSTALL_USER_TOOLS" = 1 ] && cmds+=(starship lazygit nvim fastfetch)
  [ "$INSTALL_CLAUDE" = 1 ]     && cmds+=(claude)
  for c in "${cmds[@]}"; do
    if have "$c" || [ -x "$BIN/$c" ] || [ -x /usr/sbin/"$c" ]; then ok "$c"; else miss "$c"; fi
  done

  say "Files"
  [ "$INSTALL_FONT" = 1 ] && { [ -d "$HOME/.local/share/fonts/JetBrainsMonoNerdFont" ] && ok "Nerd Font" || miss "Nerd Font"; }
  [ -f "$HOME/.config/bash/omarchy-style.bash" ] && ok "omarchy-style.bash" || miss "omarchy-style.bash"
  grep -q 'omarchy-kit' "$HOME/.bashrc" 2>/dev/null && ok ".bashrc hook" || miss ".bashrc hook"
  [ -f "$HOME/.config/starship.toml" ] && ok "starship.toml" || miss "starship.toml"

  say "Sign-ins (do these yourself; never automated)"
  if have gh; then gh auth status >/dev/null 2>&1 && ok "gh logged in" || miss "gh auth login"; fi
  [ -n "$(git config --global user.email || true)" ] && ok "git identity set" || miss "git identity (GIT_NAME/GIT_EMAIL)"
  if [ "$INSTALL_AZURE" = 1 ] && have az; then az account show >/dev/null 2>&1 && ok "az logged in" || miss "az login (optional)"; fi
  if [ "$INSTALL_GCLOUD" = 1 ] && have gcloud; then
    [ -n "$(gcloud auth list --format='value(account)' 2>/dev/null)" ] && ok "gcloud logged in" || miss "gcloud auth login (optional)"
  fi

  echo
  if [ "$MISSING" -eq 0 ]; then say "All done."; else say "$MISSING item(s) missing."; fi
}

case "$MODE" in
  --system) do_system ;;
  --user)   do_user ;;
  --check)  do_check ;;
  all)      do_system; do_user; echo; do_check
            echo; say "Open a new terminal (or: exec bash) to load the new shell." ;;
  *) sed -n '2,8p' "$0"; exit 1 ;;
esac
