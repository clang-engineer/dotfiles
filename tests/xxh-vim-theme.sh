#!/usr/bin/env bash
set -eu

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source="$repo/chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools"
manager="${VIM_PLUG:-$HOME/.vim/autoload/plug.vim}"
fish="$(command -v fish)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/xxh-vim-theme.XXXXXX")"
trap 'rm -rf -- "$fixture"' EXIT
client="$fixture/client"
remote="$fixture/remote"
stage="$fixture/plugin"
mkdir -p -- "$client/.vim/colors" "$remote" "$stage/bin" "$stage/autoload" \
  "$stage/tldr-pages/pages/common" "$stage/tldr-pages/pages/linux"
cp -- "$manager" "$stage/autoload/plug.vim"
cp -- "$source/prerun.sh" "$stage/prerun.sh"
chezmoi --source "$repo/chezmoi" execute-template <"$source/executable_build.sh.tmpl" >"$stage/build.sh"
chezmoi --source "$repo/chezmoi" execute-template \
  <"$repo/chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-fish-userconfig/fish/config.fish.tmpl" \
  >"$fixture/config.fish"

cat >"$fixture/assert-theme.vim" <<'VIM'
call assert_equal('vim', v:progname, 'Both entrypoints run Vim rather than the server vi')
call assert_equal('tinted-theming', get(g:, 'colors_name', ''), 'The packaged profile loads its scheme')
call assert_equal(1, nerdtree_ext#search#refresh(), 'The packaged autoload namespace resolves')
call assert_true(!empty(globpath(&runtimepath, 'autoload/nerdtree_ext/navigation.vim')), 'The packaged profile includes navigation')
call assert_true(&termguicolors, 'Use RGB highlights in the remote terminal')
call assert_equal(expand('~/.vim/plugged'), g:plug_home, 'Keep plugins outside the package')
call assert_equal([], globpath(&runtimepath, 'dashboard/legacy.txt', 0, 1), 'Ignore stale copied dashboard assets')
call assert_equal($EXPECTED_COMMENT, synIDattr(hlID('Comment'), 'fg#', 'gui'), 'Use the client theme colors')
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
qa!
VIM

mkdir -p -- "$remote/.vim/dashboard" "$remote/.vim/plugged"
printf '%s\n' 'legacy' >"$remote/.vim/dashboard/legacy.txt"
printf '%s\n' 'persistent' >"$remote/.vim/plugged/keep"
# Build and deploy twice: a theme change must reach an existing remote profile.
for color in '#a6e3a1' '#89b4fa'; do
  cat >"$client/.vim/colors/tinted-theming.vim" <<VIM
set background=dark
highlight clear
let g:colors_name = 'tinted-theming'
highlight Normal guifg=#cdd6f4 guibg=#1e1e2e
highlight Comment guifg=$color
VIM
  HOME="$client" "$BASH" "$stage/build.sh"
  for editor in vim vi; do
    # These scripts expand in the nested Bash and Fish processes, not here.
    # shellcheck disable=SC2016
    env -u VIMINIT -u EXINIT HOME="$remote" XXH_HOME="$remote" \
      XDG_CONFIG_HOME="$remote/.config" TERM=xterm-256color EXPECTED_COMMENT="$color" \
      "$BASH" -eu -c 'source "$1"; exec "$2" --no-config --interactive --command "$3" "$4" "$5" "$6"' \
      prerun "$stage/build/prerun.sh" "$fish" \
      'source "$argv[1]"; or exit $status; "$argv[2]" -N -i NONE -n -X -S "$argv[3]" </dev/null >/dev/null' \
      "$fixture/config.fish" "$editor" "$fixture/assert-theme.vim"
  done
done

test "$(cat "$remote/.vim/plugged/keep")" = persistent
test "$(cat "$remote/.vim/dashboard/legacy.txt")" = legacy
# A client without Tinty can still build; no previous build's theme may leak in.
rm -- "$client/.vim/colors/tinted-theming.vim"
HOME="$client" "$BASH" "$stage/build.sh"
if [ -e "$stage/build/vim/colors/tinted-theming.vim" ]; then
  printf '%s\n' 'A theme from a previous build survived without client Tinty output' >&2
  exit 1
fi

printf '%s\n' 'xxh vi and vim load client colors, update them on redeploy, and build without Tinty output'
