# Load before Omarchy's Starship initialization; attach at the end of .bashrc.
[[ $- == *i* && ${TERM:-} != dumb ]] || return 0
[[ ! ${BLE_VERSION:-} && -r "$HOME/.local/share/blesh/ble.sh" ]] || return 0

# Non-login SSH shells may not have loaded /etc/profile.d/locale.sh yet.
# Ble.sh needs the locale before Omarchy's regular envs fragment runs.
if [[ -z ${LANG:-} ]]; then
  [[ ! -r /etc/locale.conf ]] || source /etc/locale.conf
  export LANG="${LANG:-C.UTF-8}"
fi

source -- "$HOME/.local/share/blesh/ble.sh" --attach=none
# Starship already shows failed commands; retain the compact prompt output.
bleopt exec_errexit_mark= prompt_eol_mark=
