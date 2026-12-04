# Omarchy-style shell for Ubuntu (installed by ubuntu-omarchy-kit).
# Sourced from ~/.bashrc. Delete the "omarchy-kit" block there to disable.

export PATH="$HOME/.local/bin:$PATH"

# Ubuntu ships bat/fd as batcat/fdfind
_bat=$(type -P bat || type -P batcat)
_fd=$(type -P fd || type -P fdfind)
[ -n "$_bat" ] && [ "$(basename "$_bat")" = batcat ] && alias bat='batcat'
[ -n "$_fd" ]  && [ "$(basename "$_fd")" = fdfind ]  && alias fd='fdfind'

# Editor: VS Code when available (e.g. VS Code terminal), else nvim, else nano
if command -v code >/dev/null; then export EDITOR="code --wait"
elif command -v nvim >/dev/null; then export EDITOR=nvim
else export EDITOR=nano; fi
export VISUAL="$EDITOR"
export BAT_THEME="ansi"

# File listing
if command -v eza >/dev/null; then
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias lsa='ls -a'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'
fi

# Viewing / finding
if [ -n "$_bat" ]; then
  alias cat="$(basename "$_bat") --paging=never --style=plain"
  alias ff="fzf --preview '$(basename "$_bat") --style=numbers --color=always {}'"
fi

# Shortcuts
alias ..='cd ..'
alias ...='cd ../..'
alias g='git'
alias gs='git status -sb'
command -v lazygit >/dev/null && alias lg='lazygit'
command -v nvim >/dev/null && alias n='nvim'

# Smarter cd: plain cd for real paths, zoxide jump otherwise
if command -v zoxide >/dev/null; then
  eval "$(zoxide init bash)"
  zd() {
    if [ $# -eq 0 ]; then builtin cd ~ || return
    elif [ -d "$1" ]; then builtin cd "$1" || return
    else z "$@" && printf '\U000F17A9 ' && pwd || echo "Not found: $*"
    fi
  }
  alias cd='zd'
fi

# fzf: Ctrl+R history, Ctrl+T files, Alt+C dirs (fd for speed)
if [ -f /usr/share/doc/fzf/examples/key-bindings.bash ]; then
  . /usr/share/doc/fzf/examples/key-bindings.bash
  [ -n "$_fd" ] && export FZF_DEFAULT_COMMAND="$(basename "$_fd") --type f --hidden --exclude .git"
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi
[ -f /usr/share/bash-completion/completions/fzf ] && . /usr/share/bash-completion/completions/fzf

# Optional per-machine extras (aliases, PATHs) that should not live in the public kit
[ -f ~/.config/bash/local.bash ] && . ~/.config/bash/local.bash

unset _bat _fd

# Prompt
command -v starship >/dev/null && eval "$(starship init bash)"
