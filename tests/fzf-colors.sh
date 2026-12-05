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
