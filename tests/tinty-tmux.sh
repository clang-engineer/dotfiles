#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
src="$root/chezmoi/dot_config/tinted-theming/tinty/hooks/tmux"
tmp=$(mktemp -d)
socket_dir=$(mktemp -d /tmp/tinty-tmux.XXXXXX)
trap 'rm -rf "$tmp" "$socket_dir"' EXIT
export HOME="$tmp/home user's" XDG_CONFIG_HOME="$tmp/config dir's" XDG_DATA_HOME="$tmp/data dir's"
export TMUX_TMPDIR="$socket_dir"
unset TMUX
mkdir -p "$HOME" "$tmp/hooks" "$tmp/origin" "$tmp/unused"
cp "$src/common.sh" "$tmp/hooks/"
cp "$src/executable_apply.sh" "$tmp/hooks/apply.sh"
cp "$src/executable_sync.sh" "$tmp/hooks/sync.sh"
for f in "$tmp/hooks/"*.sh; do sh -n "$f"; done
git init -q "$tmp/origin"
printf 'set -g status-left fixture\n' > "$tmp/origin/theme.conf"
printf '#!/usr/bin/env bash\nprintf launched > "%s"\n' "$tmp/launched" > "$tmp/origin/launch.sh"
chmod +x "$tmp/origin/launch.sh"
git -C "$tmp/origin" add .
git -C "$tmp/origin" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
git -C "$tmp/origin" tag v1
git init -q "$tmp/unused"
printf 'unrelated\n' > "$tmp/unused/README"
git -C "$tmp/unused" add .
git -C "$tmp/unused" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
jq -n --arg url "file://$tmp/origin" --arg unused "file://$tmp/unused" '{
  repositories:[{path:"fixture/theme",url:$url,revision:"v1"},{path:"fixture/unused",url:$unused}],
  themes:[
    {schemes:["fixture","fixture-alt"],repository:"fixture/theme",entrypoint:"fixture/theme/theme.conf",
     mode:"source",option:"@fixture_variant",variants:{"fixture":"first","fixture-alt":"second"}},
    {schemes:["fixture-run"],repository:"fixture/theme",entrypoint:"fixture/theme/launch.sh",
     requiresBash:"4.2"}
  ]
}' > "$tmp/hooks/native-themes.json"
export TINTY_THEME_FILE_PATH="$tmp/palette" TINTY_SCHEME_ID=base16-fixture
printf 'set -g status-right palette\n' > "$TINTY_THEME_FILE_PATH"
sh "$tmp/hooks/apply.sh"
cache="$XDG_DATA_HOME/tinted-theming/tinty/native-repos/fixture/theme"
out="$XDG_CONFIG_HOME/tinted-theming/tinty/generated"
test -f "$cache/theme.conf"
grep -F "$cache/theme.conf" "$out/tmux-native.conf"
cmp "$TINTY_THEME_FILE_PATH" "$out/tmux.conf"
test ! -e "$XDG_DATA_HOME/tinted-theming/tinty/native-repos/fixture/unused"
# Cached pinned repositories must work without the origin or an update.
mv "$tmp/origin" "$tmp/offline"
sh "$tmp/hooks/apply.sh"
mv "$tmp/offline" "$tmp/origin"
grep -F 'set -g @fixture_variant first' "$out/tmux-native.conf"
sh "$tmp/hooks/apply.sh"
sh "$tmp/hooks/sync.sh"
test ! -e "$XDG_DATA_HOME/tinted-theming/tinty/native-repos/fixture/unused"
printf dirty >> "$cache/theme.conf"
if sh "$tmp/hooks/sync.sh"; then echo 'dirty update unexpectedly succeeded' >&2; exit 1; fi
git -C "$cache" checkout -- theme.conf
sh "$tmp/hooks/sync.sh" --all
test -f "$XDG_DATA_HOME/tinted-theming/tinty/native-repos/fixture/unused/README"
# Switch from native to the official palette and back without another clone.
TINTY_SCHEME_ID=base16-unsupported sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
tmux -L tinty-test-$$ -f /dev/null new-session -d
trap 'tmux -L tinty-test-$$ kill-server 2>/dev/null || :; rm -rf "$tmp" "$socket_dir"' EXIT
reset_and_source() {
  tmux -L tinty-test-$$ set -g status-left baseline
  tmux -L tinty-test-$$ set -g status-right baseline
  tmux -L tinty-test-$$ source-file "$out/tmux.conf"
  tmux -L tinty-test-$$ source-file "$out/tmux-native.conf"
}
reset_and_source
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = baseline
test "$(tmux -L tinty-test-$$ show-option -gv status-right)" = palette
TINTY_SCHEME_ID=base24-fixture-alt sh "$tmp/hooks/apply.sh"
grep -F 'set -g @fixture_variant second' "$out/tmux-native.conf"
reset_and_source
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = fixture
test "$(tmux -L tinty-test-$$ show-option -gv @fixture_variant)" = second
rm "$cache/theme.conf"
sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
git -C "$cache" checkout -- theme.conf
sh "$tmp/hooks/apply.sh"
reset_and_source
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = fixture
# A source-file failure during an active reload must clear the native config
# and reapply the official palette instead of leaving partial native options.
printf 'set -g status-left baseline\nset -g status-right baseline\nsource-file "%s/tmux.conf"\nsource-file "%s/tmux-native.conf"\n' "$out" "$out" > "$HOME/.tmux.conf"
socket=$(tmux -L tinty-test-$$ display-message -p '#{socket_path}')
TMUX="$socket,0,0" TINTY_SCHEME_ID=base16-fixture sh "$tmp/hooks/apply.sh"
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = fixture
printf 'not-a-tmux-command\n' > "$cache/theme.conf"
TMUX="$socket,0,0" TINTY_SCHEME_ID=base16-fixture sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = baseline
test "$(tmux -L tinty-test-$$ show-option -gv status-right)" = palette
git -C "$cache" checkout -- theme.conf

# macOS' system Bash is 3.2; a newer Bash on the hook's PATH must also be
# used when tmux's server has a different PATH.
real_bash=$(command -v bash)
mkdir -p "$tmp/new bin's" "$tmp/old-bin"
printf '#!/bin/sh\nprintf "called\\n" >> "%s"\nexec "%s" "$@"\n' "$tmp/bash-invocations" "$real_bash" > "$tmp/new bin's/bash"
printf '#!/bin/sh\nexit 1\n' > "$tmp/old-bin/bash"
chmod +x "$tmp/new bin's/bash" "$tmp/old-bin/bash"
TINTY_SCHEME_ID=base16-fixture-run PATH="$tmp/old-bin:$PATH" sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
if "$real_bash" -c '(( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 2) ))'; then
  TINTY_SCHEME_ID=base16-fixture-run PATH="$tmp/new bin's:$PATH" sh "$tmp/hooks/apply.sh"
  tmux -L tinty-test-$$ source-file "$out/tmux-native.conf"
  test -f "$tmp/launched"
  test "$(wc -l < "$tmp/bash-invocations")" -eq 2
fi
XDG_CONFIG_HOME= XDG_DATA_HOME= TINTY_SCHEME_ID=base16-unsupported sh "$tmp/hooks/apply.sh"
default_out="$HOME/.config/tinted-theming/tinty/generated"
cmp "$TINTY_THEME_FILE_PATH" "$default_out/tmux.conf"
test ! -s "$default_out/tmux-native.conf"
echo 'Native tmux hook tests passed'
