# Hammerspoon

`~/.hammerspoon` links to this directory. Enable Hammerspoon in macOS
Settings → Privacy & Security → Accessibility, then reload its configuration.

## Native macOS Spaces

- `Cmd+1` … `Cmd+9`: switch to that desktop on the active monitor.
- `Cmd+0`: open Mission Control.
- `Cmd+Ctrl+1` … `Cmd+Ctrl+9`: move the focused window to that desktop on its
  monitor, without following it. `Cmd+Ctrl+0` is not bound.

Only ordinary desktops are counted, in Mission Control order. Fullscreen
applications and native Split View Spaces are excluded. Missing desktops are
created automatically up to the requested number, for both shortcuts. Disable
automatic Space rearrangement in Mission Control to keep the numbering stable.
Exit native fullscreen before moving a window.

The shortcuts apply globally and replace the applications' `Cmd+number`
shortcuts while Hammerspoon is running. Existing WindowManager and application
launcher shortcuts are also loaded by `init.lua`.

Spaces support uses [hs.spaces](https://www.hammerspoon.org/docs/hs.spaces.html).
When [Space Rabbit](https://space-rabbit.app/) is running and enabled, switching
uses its accelerated native Desktop-N shortcuts without opening Mission Control. Mission Control
is used when a desktop must be created or as a fallback.

With Space Rabbit installed, the macOS profile also runs
`Spoons/Spaces.spoon/configure-space-rabbit`. It supplies missing native
"Switch to Desktop 1…9" bindings on `Ctrl+Option+1…9`, which Hammerspoon
forwards internally. Existing native bindings are preserved; the previous
helper's exact `Ctrl+Option+0` binding is disabled when upgrading. The preferences
are backed up under `~/.local/state/dotfiles/backups` before any change.
Run the helper once and restart Space Rabbit if configuring an existing
installation without reapplying the macOS profile. Space Rabbit must reload
its native shortcuts after the helper changes them.

Your daily shortcuts remain `Cmd+number` and `Cmd+Ctrl+number`. The global
native desktop index is resolved from the target Space ID, so the accelerated
path keeps the same per-monitor numbering as the Mission Control fallback.
Targets beyond the first nine native desktops globally use Mission Control.

On macOS 27, Mission Control's accessibility tree lives in WindowManager rather
than the Dock. This Spoon supports both trees. On macOS 26+, a small native Lua
module supplies the bridged Space move operation pending the upstream
[Hammerspoon fix](https://github.com/Hammerspoon/hammerspoon/pull/3889).
It is compiled on the first move using Apple's Command Line Tools and the
installed Hammerspoon headers, then cached under
`~/Library/Caches/dotfiles/hammerspoon` (or `$XDG_CACHE_HOME/dotfiles/hammerspoon`).
The actual window destination is checked after each asynchronous move.
