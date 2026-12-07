# shellcheck shell=bash
# Sourced by the xxh entrypoint before starting the selected shell.
# Shared environment only; shell-specific integrations belong to shell plugins.
# Example (remote default deployment): /home/user/.xxh/.xxh/plugins/xxh-plugin-prerun-tools/build
_xxh_tools_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$_xxh_tools_dir/bin:$HOME/.local/bin:$PATH"
# YAML apostrophes are output data, not shell quoting.
# shellcheck disable=SC2089
printf -v NAVI_CONFIG_YAML "cheats:\n  paths:\n    - '%s'\n    - '%s'" \
  "${_xxh_tools_dir//\'/\'\'}/navi/cheats" "${HOME//\'/\'\'}/.local/share/navi/cheats"
# shellcheck disable=SC2090
export NAVI_CONFIG_YAML
export EDITOR=vim VISUAL=vim
# Use the packaged Vim profile only in the isolated xxh HOME.
if [ -n "${XXH_HOME:-}" ] && [ "$HOME" = "$XXH_HOME" ] && [ ! -L "$HOME/.vim" ]; then
  export XXH_VIMRC="$_xxh_tools_dir/vim/vimrc"
  # Keep this reference for Vim to expand when it starts.
  # shellcheck disable=SC2016
  export VIMINIT='execute "source" fnameescape($XXH_VIMRC)'
fi
unset _xxh_tools_dir
