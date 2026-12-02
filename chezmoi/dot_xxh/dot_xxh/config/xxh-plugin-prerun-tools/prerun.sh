# Sourced by the xxh entrypoint before starting the selected shell.
# Keep mutable Vim plugin data outside xxh's replaceable package build.
# Never replace account configuration through a HOME override or profile symlink.
if [ -z "${XXH_HOME:-}" ] || [ "${HOME:-}" != "$XXH_HOME" ] || [ -L "$HOME/.vim" ]; then
  printf '%s\n' 'xxh-tools: Vim requires isolated HOME and a non-symlink ~/.vim' >&2
  return 1
fi
_xxh_tools_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# Replace managed directories so deleted settings cannot survive a deployment.
mkdir -p -- "$HOME/.vim" || return 1
rm -rf -- "$HOME/.vim"/{config,autoload,dashboard} || return 1
cp -R -- "$_xxh_tools_dir/vim/." "$HOME/.vim/" || return 1
export XXH_TOOLS_BIN="$_xxh_tools_dir/bin"
export PATH="$XXH_TOOLS_BIN:$HOME/.local/bin:$PATH"
export EDITOR=vim VISUAL=vim
unset _xxh_tools_dir
