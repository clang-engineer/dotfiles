#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
python3 - "$root" <<'PY'
import os, sys, tomllib
from pathlib import Path
root = Path(sys.argv[1])
config = tomllib.loads((root / 'chezmoi/dot_config/tinted-theming/tinty/config.toml').read_text())
assert all('delta' not in hook for hook in config['hooks'])
assert all(item['name'] != 'tinted-delta' for item in config['items'])
source = (root / 'chezmoi/dot_gitconfig.tmpl').read_text()
assert 'theme.gitconfig' not in source
Path(os.environ['GIT_CONFIG_GLOBAL']).write_text(source.replace('{{ .chezmoi.homeDir }}', os.environ['HOME']))
PY
test "$(git config --global --includes --get delta.syntax-theme)" = ansi
test "$(git config --global --includes --get delta.navigate)" = true
test "$(git config --global --includes --get delta.line-numbers)" = true
test "$(git config --global --includes --get delta.side-by-side)" = false
if git config --global --includes --get delta.light; then exit 1; fi
if git config --global --includes --get delta.dark; then exit 1; fi
if command -v delta >/dev/null 2>&1; then delta --show-config >/dev/null; fi
printf '%s\n' 'Native Delta configuration tests passed'
