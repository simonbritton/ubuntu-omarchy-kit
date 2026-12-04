<!-- ubuntu-omarchy-kit rules: begin -->
## Machine conventions (from ubuntu-omarchy-kit)
- Never print the contents of secret files (vaults, password files, tokens, .env), not even "masked".
  Check secrets by structure only (key names, `>/dev/null && echo decrypts-ok`).
- sudo may need a password: give apt/system commands to the user to run; install user-level tools to ~/.local/bin.
- Use HTTPS git remotes authenticated through `gh auth login`.
- Shell tweaks live in ~/.config/bash/omarchy-style.bash (per-machine extras in ~/.config/bash/local.bash);
  the prompt is ~/.config/starship.toml. Keep any prompt badge (e.g. [WORK]) when editing it.
<!-- ubuntu-omarchy-kit rules: end -->
