# Sourced by the xxh entrypoint before starting the selected shell.
# Keep mutable Vim plugin data outside xxh's replaceable package build.
_xxh_tools_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
_xxh_vim_dir="$XXH_HOME/.local/share/xxh-tools/vim"
if ! mkdir -p -- "$_xxh_vim_dir" || ! cp -R -- "$_xxh_tools_dir/vim/." "$_xxh_vim_dir/"; then
    printf '%s\n' 'xxh-tools: cannot prepare Vim profile' >&2
    unset _xxh_tools_dir _xxh_vim_dir
    return 1
fi
export XXH_TOOLS_BIN="$_xxh_tools_dir/bin"
export PATH="$XXH_TOOLS_BIN:$HOME/.local/bin:$PATH"
export EDITOR=vim VISUAL=vim
export XXH_VIMRC="$_xxh_vim_dir/vimrc"
export VIMINIT='execute "source" fnameescape(expand("$XXH_VIMRC"))'
unset _xxh_tools_dir _xxh_vim_dir
