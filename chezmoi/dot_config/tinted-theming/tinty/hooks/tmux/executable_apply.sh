#!/bin/sh
set -eu
: "${TINTY_SCHEME_ID:?Tinty scheme is required}"
: "${TINTY_THEME_FILE_PATH:?Tinty tmux theme is required}"
hook_dir=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
. "$hook_dir/common.sh"
dir="${XDG_CONFIG_HOME:-$HOME/.config}/tinted-theming/tinty/generated"
mkdir -p "$dir"
palette=$(mktemp "$dir/tmux.conf.XXXXXX")
native=
trap 'rm -f "$palette" "$native"' EXIT
trap 'exit 1' HUP INT TERM
native=$(mktemp "$dir/tmux-native.conf.XXXXXX")
cp "$TINTY_THEME_FILE_PATH" "$palette"

# Escape a path for a tmux double-quoted argument.
tmux_quote() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\$/\\$/g; s/`/\\`/g'; }
shell_quote() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
emit_run() {
  command=$(shell_quote "$2")
  if [ -n "$1" ]; then command="$(shell_quote "$1") $command"; fi
  printf 'run-shell "%s"\n' "$(tmux_quote "$command")"
}
render_native() (
  case "$TINTY_SCHEME_ID" in base16-*|base24-*) scheme=${TINTY_SCHEME_ID#base??-} ;; *) exit 0 ;; esac
  row=$(jq -c --arg scheme "$scheme" 'first(.themes[] | select(.schemes | index($scheme))) // empty' "$registry") || exit 1
  [ -n "$row" ] || exit 0
  field() { printf '%s' "$row" | jq -r "$1"; }
  requires=$(field '.requiresBash // empty') || exit 1
  if [ "$requires" = 4.2 ]; then
    bash_path=$(command -v bash) || exit 1
    "$bash_path" -c '(( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 2) ))' || exit 1
  fi
  keys=$(field '.repository, .dependencies[]?') || exit 1
  for key in $keys; do ensure_repo "$key" install || exit 1; done
  entry=$(field '.entrypoint') || exit 1
  case "$entry" in *%s*) entry=$(printf "$entry" "$scheme" "$scheme") ;; esac
  plugin="$plugins/$entry"
  [ -f "$plugin" ] || exit 1
  option=$(field '.option // empty') || exit 1
  variant=$(printf '%s' "$row" | jq -r --arg scheme "$scheme" '.variants[$scheme] // empty') || exit 1
  if [ -n "$option" ]; then printf 'set -g %s %s\n' "$option" "$variant"; fi
  field '.before[]?' || exit 1
  mode=$(field '.mode // "run"') || exit 1
  launcher=$(field '.launcher // empty') || exit 1
  if [ "$requires" = 4.2 ]; then launcher=$bash_path; fi
  case "$mode" in
    source) printf 'source-file "%s"\n' "$(tmux_quote "$plugin")" ;;
    run) emit_run "$launcher" "$plugin" || exit 1 ;;
    *) exit 1 ;;
  esac
  field '.after[]?' || exit 1
  modules=$(field '.modules[]?') || exit 1
  for module in $modules; do
    [ -f "$plugins/$module" ] || exit 1
    emit_run "" "$plugins/$module"
  done
)
if ! render_native > "$native"; then
  warn "native theme unavailable for $TINTY_SCHEME_ID; using Tinted fallback"
  : > "$native"
fi
mv -f "$palette" "$dir/tmux.conf"
mv -f "$native" "$dir/tmux-native.conf"
if command -v tmux >/dev/null 2>&1 && tmux -N has-session 2>/dev/null; then
  if ! tmux -N source-file "$HOME/.tmux.conf"; then
    warn "reload failed; retrying without native theme"
    : > "$dir/tmux-native.conf"
    tmux -N source-file "$HOME/.tmux.conf"
  fi
fi
