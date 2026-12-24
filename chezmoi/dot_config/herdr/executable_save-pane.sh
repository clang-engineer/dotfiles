#!/bin/bash
set -euo pipefail

case ${1-} in
  screen)
    read_args=(--source visible)
    title='Visible pane saved'
    ;;
  # ANSI reads avoid paging through an idle agent's alternate screen.
  history)
    read_args=(--source recent-unwrapped --lines 1000 --ansi)
    title='Scrollback saved'
    ;;
  *) exit 2 ;;
esac

pane_id=${HERDR_ACTIVE_PANE_ID:?no active Herdr pane}
herdr_bin=${HERDR_BIN_PATH:?no Herdr binary path}

umask 077
log_dir="$HOME/logs/herdr"
mkdir -p "$log_dir"
file=$(mktemp "$log_dir/$1-$(date +%Y%m%dT%H%M%S).XXXXXX")
if ! "$herdr_bin" pane read "$pane_id" "${read_args[@]}" |
  sed -E $'s/\033\\[[0-9;:]*m//g' >"$file"; then
  rm -f "$file"
  exit 1
fi

# A notification failure does not undo a successful save.
"$herdr_bin" notification show "$title" --body "${file##*/}" --sound none >/dev/null || :
