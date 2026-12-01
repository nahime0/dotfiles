#!/usr/bin/env bash
# Shared by the macOS profile and the legacy symlink installer.
link_file "$DOTFILES_ROOT/config/starship.toml" "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"

# Retire only links installed by dotfiles; retain independent local configs.
for prompt_config in p10k.zsh p10k-overrides.zsh; do
  for prompt_target in "$HOME/.zsh/$prompt_config" "$HOME/.$prompt_config"; do
    if [[ -L "$prompt_target" && $(readlink "$prompt_target") == "$DOTFILES_ROOT/config/zsh/$prompt_config" ]]; then
      backup_path "$prompt_target"
    fi
  done
done

# Preserve the installed theme in the normal backup directory when migrating.
prompt_theme="$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
if [[ -d "$prompt_theme/.git" && $(git -C "$prompt_theme" remote get-url origin 2>/dev/null) == https://github.com/romkatv/powerlevel10k.git ]]; then
  backup_path "$prompt_theme"
fi
unset prompt_config prompt_target prompt_theme
