#!/bin/sh
set -eu
dir="${XDG_CONFIG_HOME:-$HOME/.config}/tinted-theming/tinty/generated"
mkdir -p "$dir" || exit 1
# Evaluate the official POSIX template here, not in an interactive shell.
FZF_DEFAULT_OPTS=
. "$TINTY_THEME_FILE_PATH"
tmp=$(mktemp "$dir/.fzf.opts.XXXXXX") || exit 1
# Upstream Tinted8 templates leave some UI roles empty. Reuse the selected
# search accent and secondary foreground, not unrelated terminal defaults.
accent=$(printf "%s\n" "$FZF_DEFAULT_OPTS" | sed -n "s/.*[,=]hl:\(#[[:xdigit:]]\{6\}\).*/\1/p")
border=$(printf "%s\n" "$FZF_DEFAULT_OPTS" | sed -n "s/.*[,=]header:\(#[[:xdigit:]]\{6\}\).*/\1/p")
[ -n "$accent" ] && [ -n "$border" ] || { rm -f "$tmp"; exit 1; }
for option in $FZF_DEFAULT_OPTS; do
  printf "%s\n" "$option" | sed -E "s/(border):#(,|$)/\1:$border\2/g; s/:#(,|$)/:$accent\1/g"
done > "$tmp" && mv -f "$tmp" "$dir/fzf.opts" || { rm -f "$tmp"; exit 1; }
