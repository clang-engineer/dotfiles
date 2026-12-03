#!/bin/sh
set -eu
dir="${XDG_CONFIG_HOME:-$HOME/.config}/delta"
mkdir -p "$dir" || exit 1
syntax=base16-256; [ "$TINTY_SCHEME_SYSTEM" != tinted8 ] || syntax=ansi
light=false; [ "$TINTY_SCHEME_VARIANT" != light ] || light=true
git config --file "$dir/theme.gitconfig" delta.syntax-theme "$syntax" &&
git config --file "$dir/theme.gitconfig" delta.light "$light"
