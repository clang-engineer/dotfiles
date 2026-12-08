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
cp "$src/executable_apply.sh" "$tmp/hooks/apply.sh"
for f in "$tmp/hooks/"*.sh; do sh -n "$f"; done
git init -q "$tmp/origin"
printf 'set -g status-left fixture\n' >"$tmp/origin/theme.conf"
printf '#!/usr/bin/env bash\nprintf launched > "%s"\n' "$tmp/launched" >"$tmp/origin/launch.sh"
chmod +x "$tmp/origin/launch.sh"
git -C "$tmp/origin" add .
git -C "$tmp/origin" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
git -C "$tmp/origin" tag v1
git init -q "$tmp/unused"
printf 'unrelated\n' >"$tmp/unused/README"
git -C "$tmp/unused" add .
git -C "$tmp/unused" -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
jq -n --arg url "file://$tmp/origin" --arg unused "file://$tmp/unused" '{
  repositories:[{path:"fixture/theme",url:$url},{path:"fixture/unused",url:$unused}],
  themes:[
    {schemes:["fixture","fixture-alt"],repository:"fixture/theme",entrypoint:"fixture/theme/theme.conf",
     mode:"source",option:"@fixture_variant",variants:{"fixture":"first","fixture-alt":"second"}},
    {schemes:["fixture-run"],repository:"fixture/theme",entrypoint:"fixture/theme/launch.sh",
     requiresBash:"4.2"}
  ]
}' >"$tmp/hooks/native-themes.json"
export TINTY_THEME_FILE_PATH="$tmp/palette" TINTY_SCHEME_ID=base16-fixture
printf 'set -g status-right palette\n' >"$TINTY_THEME_FILE_PATH"
cache="$HOME/.local/share/tmux/themes/fixture/theme"
out="$XDG_CONFIG_HOME/tinted-theming/tinty/generated"
# Missing installation falls back without cloning anything.
sh "$tmp/hooks/apply.sh"
test ! -e "$cache"
test ! -s "$out/tmux-native.conf"

# Exercise the real chezmoi external template with a local fixture registry.
source="$tmp/source"
mkdir -p "$source/chezmoi/.chezmoiexternals" "$source/chezmoi/dot_config/tinted-theming/tinty/hooks/tmux"
printf 'chezmoi\n' >"$source/.chezmoiroot"
cp "$root/chezmoi/.chezmoiexternals/tmux-themes.toml.tmpl" "$source/chezmoi/.chezmoiexternals/"
cp "$tmp/hooks/native-themes.json" "$source/chezmoi/dot_config/tinted-theming/tinty/hooks/tmux/"
touch "$tmp/chezmoi.toml"
chezmoi --source "$source" --destination "$HOME" --config "$tmp/chezmoi.toml" apply
test -f "$cache/theme.conf"
test -f "$HOME/.local/share/tmux/themes/fixture/unused/README"

# Apply is offline and must not touch the git origins.
mv "$tmp/origin" "$tmp/offline"
sh "$tmp/hooks/apply.sh"
mv "$tmp/offline" "$tmp/origin"
grep -F "$cache/theme.conf" "$out/tmux-native.conf"
grep -F 'set -g @fixture_variant first' "$out/tmux-native.conf"
cmp "$TINTY_THEME_FILE_PATH" "$out/tmux.conf"

# Validate the production template/registry including the pinned archive.
cp "$src/native-themes.json" "$source/chezmoi/dot_config/tinted-theming/tinty/hooks/tmux/"
chezmoi --source "$source" --destination "$HOME" --config "$tmp/chezmoi.toml" execute-template <"$source/chezmoi/.chezmoiexternals/tmux-themes.toml.tmpl" >"$tmp/externals.toml"
python3 - "$src/native-themes.json" "$tmp/externals.toml" <<'PY'
import json, sys, tomllib
from pathlib import Path
registry = json.loads(Path(sys.argv[1]).read_text())
externals = tomllib.loads(Path(sys.argv[2]).read_text())
assert len(registry['themes']) == 10
schemes = [scheme for row in registry['themes'] for scheme in row['schemes']]
assert len(schemes) == len(set(schemes))
assert len(externals) == len(registry['repositories'])
for repo in registry['repositories']:
    entry = externals['.local/share/tmux/themes/' + repo['path']]
    if 'revision' in repo:
        assert entry['type'] == 'archive' and entry['exact']
        assert entry['url'] == repo['url'].removesuffix('.git') + '/archive/refs/tags/' + repo['revision'] + '.tar.gz'
    else:
        assert entry['type'] == 'git-repo' and entry['url'] == repo['url']
        assert entry['pull']['args'] == ['--ff-only']
PY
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
# A source-file failure during post-load application must clear the native
# config and reapply the official palette instead of leaving partial options.
printf 'set -g status-left baseline\nset -g status-right baseline\n' >"$HOME/.tmux.conf"
socket=$(tmux -L tinty-test-$$ display-message -p '#{socket_path}')
TMUX="$socket,0,0" TINTY_SCHEME_ID=base16-fixture sh "$tmp/hooks/apply.sh"
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = fixture
tmux -L tinty-test-$$ set -g status-left baseline
TMUX="$socket,0,0" sh "$tmp/hooks/apply.sh" --load
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = fixture
printf 'not-a-tmux-command\n' >"$cache/theme.conf"
TMUX="$socket,0,0" TINTY_SCHEME_ID=base16-fixture sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
test "$(tmux -L tinty-test-$$ show-option -gv status-left)" = baseline
test "$(tmux -L tinty-test-$$ show-option -gv status-right)" = palette
git -C "$cache" checkout -- theme.conf

# macOS' system Bash is 3.2; a newer Bash on the hook's PATH must also be
# used when tmux's server has a different PATH.
real_bash=$(command -v bash)
mkdir -p "$tmp/new bin's" "$tmp/old-bin"
printf '#!/bin/sh\nprintf "called\\n" >> "%s"\nexec "%s" "$@"\n' "$tmp/bash-invocations" "$real_bash" >"$tmp/new bin's/bash"
printf '#!/bin/sh\nexit 1\n' >"$tmp/old-bin/bash"
chmod +x "$tmp/new bin's/bash" "$tmp/old-bin/bash"
TINTY_SCHEME_ID=base16-fixture-run PATH="$tmp/old-bin:$PATH" sh "$tmp/hooks/apply.sh"
test ! -s "$out/tmux-native.conf"
if "$real_bash" -c '(( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 2) ))'; then
  TINTY_SCHEME_ID=base16-fixture-run PATH="$tmp/new bin's:$PATH" sh "$tmp/hooks/apply.sh"
  tmux -L tinty-test-$$ source-file "$out/tmux-native.conf"
  test -f "$tmp/launched"
  test "$(wc -l <"$tmp/bash-invocations")" -eq 2
fi
XDG_CONFIG_HOME= XDG_DATA_HOME= TINTY_SCHEME_ID=base16-unsupported sh "$tmp/hooks/apply.sh"
default_out="$HOME/.config/tinted-theming/tinty/generated"
cmp "$TINTY_THEME_FILE_PATH" "$default_out/tmux.conf"
test ! -s "$default_out/tmux-native.conf"
echo 'Native tmux hook tests passed'
