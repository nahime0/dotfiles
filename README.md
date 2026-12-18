# Dotfiles

Personal dotfiles with separate macOS and Omarchy profiles.

## Safety model

The installer is a dry run unless `--apply` is explicitly supplied. Existing
targets are moved to a timestamped directory under
`~/.local/state/dotfiles/backups/` before a managed file is copied or linked.
It never runs `rm -rf`.

Backup directories are accessible only to their owner (0700). Repeated backups
of the same target receive numbered suffixes so earlier copies are preserved.
Set `DOTFILES_BACKUP_DIR` to group a reviewed installation's backups in a
specific directory, including those created by the private installer.

Always inspect a profile first:

```sh
./setup --profile omarchy
./setup --profile macos
```

Apply only after reviewing the output:

```sh
./setup --profile omarchy --apply
```

Tools supported by mise are declared per profile and are optional:

```sh
./setup --profile omarchy --apply --packages
```

With `--packages`, the declarations are merged into mise's global config so
the installed tools are active outside this repository as well.

The installer does not install Homebrew. System and desktop packages remain the
responsibility of Omarchy/pacman; mise is used for portable runtimes and CLIs.
When the Omarchy profile is run with `--packages`, it installs the minimal Arch
build dependencies through `omarchy pkg add`: `re2c` and `gd` for the
mise-managed PHP runtime used by PHPActor, and `git`, `make` and `gawk` for
Ble.sh. It also installs `ggg`
and `ggw` as mise-backed commands through `omarchy mise install`.

## Profiles

### Omarchy

The Omarchy profile is additive and deliberately leaves these under Omarchy's
control:

- terminal configuration and dynamic theme includes;
- Hyprland defaults, monitor/device configuration and unselected shell settings;
- Omarchy's base XDG Git configuration;
- `plugins/theme.lua` and Omarchy's theme definitions.

Personal Git overrides are kept in a linked `~/.gitconfig`, which Git reads
alongside Omarchy's XDG config. This currently sets the initial branch of new
repositories to `main` while preserving Omarchy's other Git defaults.

The selected desktop customizations are additive modules described below.
They load after the user files and before saved workspace layouts are restored.

It installs the personal tmux layout with symbolic ANSI colours so theme
switches continue to recolour tmux. Neovim runs the personal configuration as
its base, excluding the old macOS Nord/light-dark stack, and imports only
Omarchy's active colorscheme definitions. A profile watcher applies theme
changes to running Neovim instances without requiring a restart.
Tmux uses the current theme's darker background for inactive panes, adds arrows
to the active pane border, and refreshes its colours when the Omarchy theme changes.
Attaching from a client without `DISPLAY` or `WAYLAND_DISPLAY` makes tmux remove
those variables from the session, and `xdg-open` then opens the browser instead
of Nautilus. `profiles/omarchy/tmux/restore-graphical-env.sh` puts them back on
`client-attached` and `session-created`.

Both profiles install [tmux-binder](https://github.com/illegalstudio/tmux-binder)
at `~/.config/tmux/plugins/tmux-binder`. When
`~/Developer/illegalstudio/tmux-binder` exists, setup links that development
checkout directly; otherwise it clones the fork from GitHub. Use `prefix + t`
to toggle its pane tree. The fork includes our compact single-pane windows and
selection refresh fixes, so setup no longer applies local patches. A window
with one content pane occupies one selectable row, keeping its agent badge;
windows with multiple panes still show each pane. Existing plugin option names
remain compatible. The plugin requires tmux 3.5+, Python 3.10+ with curses,
and Bash. The session switcher below also needs a modern Bash.
On macOS, install a newer Bash (for example, `brew install bash`) and keep it on
`PATH` for tmux. Agent status hooks are optional and are not installed by
setup.

With the local checkout linked, shell changes are available on the next
invocation. After editing Python UI code, run
`bash ~/Developer/illegalstudio/tmux-binder/scripts/reload-live.sh` to reload
the plugin and restart only sidebar processes, preserving content panes.

Both profiles also clone `tmux-sessionx` to
`~/.config/tmux/plugins/tmux-sessionx`. Use `prefix + O` to search, preview,
create, rename, or delete tmux sessions. The popup opens with all windows
listed, as if `Ctrl+w` had been pressed. The preview starts at the bottom of
the captured output. It uses the popup built into
`fzf` 0.53+ and also requires `bat`; `zoxide` is optional.

Cursor receives Linux-specific settings and keybindings under
`~/.config/Cursor/User/`. Keybindings are linked directly. Settings are copied
because Omarchy updates `workbench.colorTheme` in place whenever its active
theme changes; this keeps that generated change out of the repository. The
profile uses Linux paths and Ctrl-based shortcuts while leaving Cursor's colour
theme under Omarchy's control. Reapplying the profile preserves the active
Cursor theme and installs its declared theme extension when Cursor is present.
The IllegalStudio Nord Light theme is installed alongside it for light-mode
use. VSCodeVim is also installed so the profile's Vim mappings are functional.

Portable personal aliases live in `profiles/omarchy/shell/aliases.sh`. The
profile links this fragment under `~/.config/bash/` and adds one idempotent
source line to the existing Omarchy `~/.bashrc`, whose previous contents are
copied to the timestamped backup directory. Omarchy's Bash defaults remain the
base configuration and the personal aliases load afterwards. The fragment
sets `SSH_AUTH_SOCK` to `~/.1password/agent.sock` for SSH clients and Git signing.
Enable the SSH agent in the 1Password desktop app before using it. The same fragment
loads the Bash completion and directory-navigation integrations generated by
`ggg shell-init bash` and `ggw shell-init bash` when those commands are present.
It also restores a missing local `WAYLAND_DISPLAY` and `DISPLAY` for interactive
shells that already inherited an empty tmux environment, so `open .` keeps
opening Nautilus. The local Wayland socket is required; a stale `SSH_CONNECTION`
inherited from tmux does not block the restore.

Both profiles link `config/starship.toml` to
`${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml`. The short hostname is always
shown on the right, including in local and SSH sessions. Omarchy's Bash needs
[Ble.sh 0.4](https://starship.rs/advanced-config/#enable-right-prompt) to draw the
right prompt. Setup builds a pinned Ble.sh source revision with Git, GNU make
and GNU awk and installs it under `~/.local/share/blesh`, without root access.
It backs up `.bashrc`, loads Ble.sh before Omarchy initializes Starship, and
attaches it after local integrations with Ble.sh's fzf key-binding adapter.
Open a new terminal after applying the profile.

The Omarchy profile also links `bin/tailscale-config` into
`~/.local/bin/tailscale-config`. It manages Tailscale exit nodes through an
interactive menu or CLI commands and requires `tailscale` and Python 3; `gum`
is optional for the menu. Run `tailscale-config --help` for available commands.

If `dotfiles-private/setup` is present, the selected profile and execution mode
are delegated to it. The public repository does not know or document which
private operations it performs. If it is absent, setup reports it and continues.

### macOS

The profile sets `InitialKeyRepeat=15` and `KeyRepeat=2`, matching the shortest
initial delay and fastest key repeat in System Settings. These preferences are
applied by `./setup --profile macos --apply`.

The macOS profile links the original terminal, Zsh, tmux and Neovim
configurations. Install platform applications separately; this repository no
longer bootstraps Homebrew.

Zsh uses the native 1Password SSH agent socket. Git commit signing uses
`/Applications/1Password.app/Contents/MacOS/op-ssh-sign`, including when Git runs
from a graphical application. Macs migrated to the system SSH agent by the
private repository (`~/.ssh/1password/.system-agent`) instead export the
`~/.ssh/system-agent.sock` link when it is valid, and the optional
`~/.config/git/system-agent-signing` include switches signing to `ssh-keygen`. Install 1Password at its standard application
path and enable its SSH agent. Setup backs up the old managed signing-wrapper
symlink when migrating an existing installation.

The macOS Zsh prompt uses Starship with the same compact layout as Omarchy:
the last two directory components, Git branch/status and a cyan `❯` (`✗` after
a failed command). The short hostname (for example, `Ada`) appears on the right
in both local and SSH sessions, including in the fallback prompt when Starship
is unavailable. ANSI colours follow the terminal's light/dark palette.
`config/starship.toml` is linked to `~/.config/starship.toml` (or
`$XDG_CONFIG_HOME/starship.toml`), and the macOS mise manifest installs Starship.
Setup backs up the old managed Powerlevel10k links and installed theme; Oh My
Zsh still provides completion and shell helpers. Open a new shell after
migrating. Omarchy uses the same shared Starship configuration.

Neovim's Vue support runs `vue_ls` alongside `vtsls` and the mise-managed
`@vue/typescript-plugin`. Vue uses vtsls's TypeScript SDK to avoid an incompatible
automatically resolved peer dependency. The macOS manifest also declares
ElixirLS, which is enabled by the shared Neovim configuration.

Installer regression checks run in temporary home directories and do not apply
configuration to the current account:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
```

## Repository layout

```text
config/                 original personal configuration (macOS source)
profiles/macos/         macOS installer and mise manifest
profiles/omarchy/       Omarchy adapters, app configs and mise manifest
lib/install.sh          backup-aware linking primitives
installers/             legacy installers; retained for reference, not called
```

## Private setup

If an executable `dotfiles-private/setup` exists, the main installer delegates
the selected profile and dry-run/apply mode to it. Its behavior is intentionally
defined and documented only in the private repository.

## Omarchy desktop preferences

The Omarchy profile installs the selected desktop preferences from
`profiles/omarchy/desktop/`. To preview or apply only this part, without fonts,
editor changes, package installation or delegating to the private setup:

```sh
./setup --profile omarchy --only desktop
./setup --profile omarchy --only desktop --apply
```

The modules provide:

- Super+H/J/K/L focus and Super+Shift+H/J/K/L window swapping;
- Super+Left split toggle, Super+Up next workspace and Super+Down keybindings;
- Super+Right cycling Tiling, Scrolling, Wide (95%) and native Floating;
- Super+Shift+S moving a window to the scratchpad without following it, plus
  scratchpad fade animations;
- Super+C/V support for Herdr, with the existing terminal behavior elsewhere;
- fullscreen RustDesk shortcut forwarding, keeping Super+1 as a local exit;
- automatic-focus protection for terminals and Brave, floating Nautilus,
  border resizing, natural scrolling, Right Alt Compose and Right Ctrl as
  Super (swapped with Right Win, which becomes Ctrl);
- the personal workspace widget, glassy bar, clock format, tray pins and dock
  preferences, plus the Call Recorder menu entry.

The installer links only user-owned modules. It adds one loader to
`hyprland.lua` before workspace layout restoration, migrating the exact reviewed
legacy overrides when present. A changed legacy binding block is refused for
manual review. Unrelated integrations, including generated dictation bindings,
stay in place. Previous files are backed up using the normal installer policy.
With a running Hyprland session, plugin discovery is refreshed and the config is
reloaded and checked for errors.

Shell preferences are merged into the existing JSON. Settings such as clock
personal data, cities, microphone/device choices, unknown widgets and idle
preferences are retained locally and are not exported into this repository.
The selected UI preferences are reapplied when setup is run; edit
`shell-preferences.json` to change those shared preferences. Existing-only
dictation integration is preserved, and missing third-party widgets are omitted
until their plugin is installed.

### Plugin recipes

Install and enable the six selected plugins separately from a running Omarchy session:

```sh
./setup --profile omarchy --only plugins
./setup --profile omarchy --only plugins --apply
```

`plugins.json` declares Cmdtab, Lazyagent, Call Recorder, Insta360, Firewall and
Omaphones. This runs Omarchy's plugin CLI for missing installations, then
applies the desktop preferences. Existing checkouts and development symlinks
are preserved and are never updated by setup. Plugin source remains in its own
repository. Installing new plugins requires network access; enabling them runs
their code in Omarchy's shell.

Lazyagent and Insta360 need their separately installed `lazyagent` and `linkctl`
commands; the other runtime prerequisites remain documented in each plugin's
README. Setup does not install those dependencies or start recordings, provider
requests or camera previews. Cmdtab bindings are loaded only when its bundled
Hyprland module is installed.

Monitor layouts, themes, Superwhisper settings and Herdr app layouts are outside
this selected desktop migration.

# What software and libraries ecc. will be installed?

- ComicShanns and Maple Mono fonts
- oh-my-zsh
- Kitty
- Neovim
- tmux

# CLI Tools

Portable CLI tools are declared in each profile's `mise.toml`.

## File manager

| Tool | Description | Usage |
|------|-------------|-------|
| `yazi` | Blazing fast TUI file manager written in Rust, with image/PDF preview and vim keybindings | `yazi` |
| `broot` | Interactive tree navigation, great for exploring large projects | `br` |

## Modern replacements for classic tools

| Tool | Replaces | Description | Alias |
|------|----------|-------------|-------|
| `eza` | `ls` | Colors, icons, tree view | `ls`, `ll`, `lt` |
| `bat` | `cat` | Syntax highlighting, git integration | `cat` |
| `fd` | `find` | Much faster and more intuitive | `find` |
| `ripgrep` | `grep` | Extremely fast, respects .gitignore | `grep` (command: `rg`) |
| `zoxide` | `cd` | Learns your most used directories | `z folder_name` |
| `dust` | `du` | Disk space usage visualization | `du` |
| `procs` | `ps` | Readable, colorful output | `ps` |
| `sd` | `sed` | Intuitive find & replace | `sd 'old' 'new' file.txt` |

## Productivity

| Tool | Description | Usage |
|------|-------------|-------|
| `fzf` | Universal fuzzy finder, integrates with everything | see [keymap](docs/keymap.md#fzf) |
| `tmux` | Terminal multiplexer | `tmux` |
| `lazygit` | TUI for git | `lazygit` |
| `difftastic` | Structural diff viewer with syntax awareness | `difft` |
| `lazyworktree` | TUI for git worktrees | `lazyworktree` |
| `lazydocker` | TUI for Docker | `lazydocker` |
| `tldr` | Simplified man pages with practical examples | `tldr command_name` |
| `btop` | Beautiful system monitor (replaces htop) | `btop` |

## Networking & utilities

| Tool | Replaces | Description | Usage |
|------|----------|-------------|-------|
| `httpie` | `curl` | Readable HTTP client for APIs | `http GET https://api.example.com` |
| `doggo` | `dig` | Modern DNS lookup | `doggo` |
| `gping` | `ping` | Ping with real-time graph | `gping` |

## Web browsing

| Tool | Description | Usage |
|------|-------------|-------|
| `carbonyl` | Optional reference: Chromium-based web browser that runs inside the terminal | `carbonyl https://example.com` |

## Configured aliases

```bash
# Modern replacements
alias ls="eza --icons"
alias ll="eza -la --icons"
alias lt="eza --tree --icons"
alias cat="bat"
alias find="fd"
alias grep="rg"
alias du="dust"
alias ps="procs"
alias ping="gping"
alias dig="doggo"

# Zoxide (replaces cd)
eval "$(zoxide init zsh)"

# fzf
source <(fzf --zsh)
```

## Top 5 essentials

If you could only pick 5: **fzf**, **zoxide**, **eza**, **ripgrep**, **lazygit**. They completely change the way you use the terminal.

# Keybindings

All configured keybindings (Tmux, Neovim, Vimium, fzf) are documented in
[docs/keymap.md](docs/keymap.md).

# Credits
A lot of the `nvim` and `tmux` configuration has been influenced by
jessarcher: https://github.com/jessarcher/dotfiles
