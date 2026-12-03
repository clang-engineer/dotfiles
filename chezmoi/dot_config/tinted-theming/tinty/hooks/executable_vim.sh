#!/bin/sh
set -eu
# Apply the official Vim theme, or resolve a Tinted8 scheme to Base24/Base16.
case "${1:-}" in
  --fallback)
    [ "${TINTY_SCHEME_SYSTEM:-}" = tinted8 ] || exit 0
    scheme=${TINTY_SCHEME_ID#tinted8-}
    themes="$(tinty config --data-dir-path)/repos/tinted-vim/colors"
    theme="$themes/base24-$scheme.vim"
    [ -f "$theme" ] || theme="$themes/base16-$scheme.vim"
    # No matching theme: preserve the current Vim colors.
    [ -f "$theme" ] || exit 0
    ;;
  '')
    theme="${TINTY_THEME_FILE_PATH:?Tinty theme file is required}"
    ;;
  *) exit 2 ;;
esac
dir="$HOME/.vim/colors"
mkdir -p "$dir"
tmp=$(mktemp "$dir/.tinted-theming.XXXXXX")
trap 'rm -f "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
{ printf "set background=%s\n" "${TINTY_SCHEME_VARIANT:?Tinty variant is required}"; cat "$theme"; } > "$tmp"
mv -f "$tmp" "$dir/tinted-theming.vim"
