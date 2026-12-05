#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
opts="$root/chezmoi/dot_config/fzf/options"
test "$(cat "$opts")" = --color=base16
test "$(printf 'alpha\nbeta\n' | FZF_DEFAULT_OPTS_FILE="$opts" FZF_DEFAULT_OPTS= fzf --filter=alpha)" = alpha
python3 - "$root" <<'PY'
import sys, tomllib
from pathlib import Path
root = Path(sys.argv[1])
config = tomllib.loads((root / 'chezmoi/dot_config/tinted-theming/tinty/config.toml').read_text())
assert all(item['name'] != 'tinted-fzf' for item in config['items'])
template = (root / 'chezmoi/.chezmoitemplates/fzf-init').read_text()
assert '$HOME/.config/fzf/options' in template
assert 'generated/fzf.opts' not in template
for path, shell in (
    ('chezmoi/dot_bashrc.tmpl', 'bash'),
    ('chezmoi/dot_zshrc.tmpl', 'zsh'),
    ('chezmoi/dot_config/fish/config.fish.tmpl', 'fish'),
    ('chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-fish-userconfig/fish/config.fish.tmpl', 'fish'),
):
    content = (root / path).read_text()
    assert 'template "fzf-init"' in content and f'"shell" "{shell}"' in content, path
    assert 'generated/fzf.opts' not in content, path
    assert 'template "fish-fzf"' not in content, path
PY
printf '%s\n' 'Native fzf ANSI options tests passed'

# Render in isolation: no real home changes, externals, or shell startup files.
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/source/.chezmoidata" "$fixture/source/.chezmoitemplates" "$fixture/home"
cp "$root/chezmoi/.chezmoidata/fzf.yaml" "$fixture/source/.chezmoidata/"
cp "$root/chezmoi/.chezmoitemplates/fzf-init" "$fixture/source/.chezmoitemplates/"
: > "$fixture/config.toml"
printf '%s\n' '{{ template "fzf-init" (dict "fzf" .fzf "os" "linux" "shell" "bash") }}' |
  chezmoi --source "$fixture/source" --destination "$fixture/home" \
    --config "$fixture/config.toml" --persistent-state "$fixture/state.boltdb" \
    --cache "$fixture/cache" --no-tty execute-template > "$fixture/fzf-init.sh"
bash -n "$fixture/fzf-init.sh"
python3 - "$fixture/fzf-init.sh" <<'PY'
import itertools, shlex, subprocess, sys
rendered = sys.argv[1]
options = subprocess.check_output(
    ['bash', '-c', 'source "$1"; printf "%s" "$FZF_CTRL_T_OPTS"', 'bash', rendered],
    text=True,
)
args = shlex.split(options)
bindings = [args[i + 1] for i, arg in enumerate(args[:-1]) if arg == '--bind']
toggles = {item[0]: item.split(':transform:', 1)[1]
           for item in bindings if item.startswith(('H:transform:', 'I:transform:'))}
assert set(toggles) == {'H', 'I'}, toggles
for hidden, ignored in itertools.product(('off', 'on'), repeat=2):
    for key, transform in toggles.items():
        prompt = f'hidden:{hidden} ignored:{ignored} > '
        action = subprocess.check_output(
            ['bash', '-c', transform.replace('{fzf:prompt}', shlex.quote(prompt))],
            text=True,
        )
        next_hidden = ('off' if hidden == 'on' else 'on') if key == 'H' else hidden
        next_ignored = ('off' if ignored == 'on' else 'on') if key == 'I' else ignored
        flags = ('--hidden' if next_hidden == 'on' else '')
        if next_ignored == 'on':
            flags += ' --no-ignore'
        expected = (
            f'change-prompt[hidden:{next_hidden} ignored:{next_ignored} > ]'
            f'+reload[fd --type f --exclude .git {flags} . "${{FZF_FILE_ROOT:-.}}"]'
        )
        assert action == expected, (key, prompt, action, expected)
print('All eight independent H/I transitions passed')
PY
