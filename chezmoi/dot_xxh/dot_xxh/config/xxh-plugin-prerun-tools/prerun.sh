# shellcheck shell=bash
# Sourced by the xxh entrypoint before starting the selected shell.
# Shared environment only; shell-specific integrations belong to shell plugins.
# Example (remote default deployment): /home/user/.xxh/.xxh/plugins/xxh-plugin-prerun-tools/build
_xxh_tools_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$_xxh_tools_dir/bin:$HOME/.local/bin:$PATH"
mkdir -p -- "$HOME/.local/share/navi/cheats"
if [ ! -e "$HOME/.local/share/navi/cheats/dotfiles-linux" ] && [ ! -L "$HOME/.local/share/navi/cheats/dotfiles-linux" ]; then
  ln -s -- "$_xxh_tools_dir/cheats" "$HOME/.local/share/navi/cheats/dotfiles-linux"
fi
export EDITOR=vim VISUAL=vim
# Keep remote Atuin history local by default, even if a session is logged in.
export ATUIN_AUTO_SYNC=false
# Use the packaged Vim profile only in the isolated xxh HOME.
if [ -n "${XXH_HOME:-}" ] && [ "$HOME" = "$XXH_HOME" ] && [ ! -L "$HOME/.vim" ]; then
  export XXH_VIMRC="$_xxh_tools_dir/vim/vimrc"
  # Keep this reference for Vim to expand when it starts.
  # shellcheck disable=SC2016
  export VIMINIT='execute "source" fnameescape($XXH_VIMRC)'
fi
unset _xxh_tools_dir
