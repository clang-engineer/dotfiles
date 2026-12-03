#!/bin/sh
set -eu
# Install a complete generated theme atomically. Vim adds its background line.
case "${1:-}" in
  copy)
    [ "$#" -eq 2 ] || exit 2
    target=$2
    theme="${TINTY_THEME_FILE_PATH:?Tinty theme file is required}"
    ;;
  vim|vim-fallback)
    [ "$#" -eq 1 ] || exit 2
    target="$HOME/.vim/colors/tinted-theming.vim"
    if [ "$1" = vim-fallback ]; then
      [ "${TINTY_SCHEME_SYSTEM:-}" = tinted8 ] || exit 0
      scheme=${TINTY_SCHEME_ID#tinted8-}
      themes="$(tinty config --data-dir-path)/repos/tinted-vim/colors"
      theme="$themes/base24-$scheme.vim"
      [ -f "$theme" ] || theme="$themes/base16-$scheme.vim"
      # No matching theme: preserve the current Vim colors.
      [ -f "$theme" ] || exit 0
    else
      theme="${TINTY_THEME_FILE_PATH:?Tinty theme file is required}"
    fi
    ;;
  *) printf 'Usage: %s copy TARGET | vim | vim-fallback\n' "$0" >&2; exit 2 ;;
esac
dir=$(dirname -- "$target")
mkdir -p -- "$dir"
tmp=$(mktemp "$dir/.tinted-theming.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
if [ "$1" = copy ]; then
  cp -- "$theme" "$tmp"
else
  { printf "set background=%s\n" "${TINTY_SCHEME_VARIANT:?Tinty variant is required}"; cat -- "$theme"; } > "$tmp"
fi
mv -f -- "$tmp" "$target"
