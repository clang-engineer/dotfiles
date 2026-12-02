# Sourced by the xxh entrypoint before starting the selected shell.
# Keep mutable Vim plugin data outside xxh's replaceable package build.
# Never replace account configuration through a HOME override or profile symlink.
if [ -z "${XXH_HOME:-}" ] || [ "${HOME:-}" != "$XXH_HOME" ] || [ -L "$HOME/.vim" ]; then
  printf '%s\n' 'xxh-tools: Vim requires isolated HOME and a non-symlink ~/.vim' >&2
  return 1
fi
_xxh_tools_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
_xxh_vim_dir="$HOME/.vim"
# Replace managed directories so deleted settings cannot survive a deployment.
if ! mkdir -p -- "$_xxh_vim_dir" ||
  ! rm -rf -- "$_xxh_vim_dir/config" "$_xxh_vim_dir/autoload" "$_xxh_vim_dir/dashboard" ||
  ! cp -R -- "$_xxh_tools_dir/vim/." "$_xxh_vim_dir/"; then
  printf '%s\n' 'xxh-tools: cannot prepare Vim profile' >&2
  unset _xxh_tools_dir _xxh_vim_dir
  return 1
fi
# Move existing plugin and session data once; keep any default-path data intact.
for _xxh_data in plugged sessions; do
  _xxh_old_data="$XXH_HOME/.local/share/xxh-tools/vim/$_xxh_data"
  if [ -d "$_xxh_old_data" ] && [ ! -e "$_xxh_vim_dir/$_xxh_data" ] && [ ! -L "$_xxh_vim_dir/$_xxh_data" ]; then
    mv -- "$_xxh_old_data" "$_xxh_vim_dir/$_xxh_data" || return 1
  fi
done
export XXH_TOOLS_BIN="$_xxh_tools_dir/bin"
export PATH="$XXH_TOOLS_BIN:$HOME/.local/bin:$PATH"
export EDITOR=vim VISUAL=vim
unset _xxh_tools_dir _xxh_vim_dir _xxh_data _xxh_old_data
