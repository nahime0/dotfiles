#!/usr/bin/env bash

install_blesh() {
  local checkout="$HOME/.local/share/dotfiles/vendor/ble.sh"
  # Ble.sh 0.4 is required by Starship's Bash right prompt. Pin the source so
  # subsequent profile applications reproduce the same integration.
  local revision=152942758f567e51fd17bdc7b3783d27b3c476aa
  if [[ "$DOTFILES_APPLY" == true ]]; then
    command -v make >/dev/null 2>&1 || die "GNU make is required to install Ble.sh"
    command -v gawk >/dev/null 2>&1 || die "GNU awk is required to install Ble.sh"
  fi
  clone_git_repo "https://github.com/akinomyoga/ble.sh.git" "$checkout" "$revision"
  run git -C "$checkout" submodule update --init --recursive --depth 1
  run make -C "$checkout" install "PREFIX=$HOME/.local"
}

configure_blesh_startup() {
  local target="$HOME/.bashrc" temporary
  local loader='[[ -r "$HOME/.config/bash/prompt.sh" ]] && source "$HOME/.config/bash/prompt.sh"'
  local attach='[[ ! ${BLE_VERSION:-} ]] || { ble-import -d integration/fzf-key-bindings; ble-attach; }'

  # Load before Omarchy initializes Starship and fzf; attach after all local
  # integrations. Move only our exact lines if other tools append to .bashrc.
  if [[ -f "$target" && $(head -n 1 "$target") == "$loader" && $(tail -n 1 "$target") == "$attach" ]]; then
    log "unchanged: $target already loads Ble.sh before Starship"
    return
  fi
  backup_copy_path "$target"
  if [[ "$DOTFILES_APPLY" != true ]]; then
    log "+ load Ble.sh at the start of $target and attach it at the end"
    return
  fi
  temporary=$(mktemp "$target.XXXXXX")
  [[ ! -f "$target" ]] || cp -p "$target" "$temporary"
  {
    printf '%s\n' "$loader"
    if [[ -f "$target" ]]; then
      awk -v loader="$loader" -v attach="$attach" '$0 != loader && $0 != attach' "$target"
    fi
    printf '\n%s\n' "$attach"
  } >"$temporary"
  mv "$temporary" "$target"
}

install_omarchy_shell() {
  install_blesh
  link_file "$DOTFILES_ROOT/config/starship.toml" "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
  link_file "$DOTFILES_ROOT/profiles/omarchy/shell/prompt.sh" "$HOME/.config/bash/prompt.sh"
  configure_blesh_startup
}
