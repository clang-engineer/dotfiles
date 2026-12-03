#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
src="$root/chezmoi/dot_config/tinted-theming/tinty"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home user's" XDG_CONFIG_HOME="$tmp/config dir's"
export NVIM_APPNAME=custom-nvim YAZI_CONFIG_HOME="$tmp/yazi custom"
mkdir -p "$HOME" "$tmp/bin"
export TINTY_THEME_FILE_PATH="$tmp/theme" TINTY_SCHEME_VARIANT=dark
export PATH="$tmp/bin:$PATH"
# Never signal an actual Ghostty process in a test.
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/pgrep"
chmod +x "$tmp/bin/pgrep"
printf 'theme body\n' > "$TINTY_THEME_FILE_PATH"
python3 - "$src/config.toml" <<'PY'
import os, sys, tomllib, subprocess
from pathlib import Path
config = tomllib.loads(Path(sys.argv[1]).read_text())
items = {item['name']: item['hook'] for item in config['items']}
home = Path(os.environ['HOME'])
conf = Path(os.environ['XDG_CONFIG_HOME'])
theme = Path(os.environ['TINTY_THEME_FILE_PATH']).read_text()
def run(hook, **values):
    subprocess.run(['sh', '-c', hook], env=dict(os.environ, **values), check=True)
for name, output in [
    ('tinted-nvim', conf / 'custom-nvim/colors/tinted-theming.vim'),
    ('tinted-terminal', conf / 'ghostty/themes/tinted-theming'),
    ('tinted-yazi', Path(os.environ['YAZI_CONFIG_HOME']) / 'flavors/tinted-scheme.yazi/flavor.toml'),
    ('tinted-lazygit', conf / 'tinted-theming/tinty/generated/lazygit.yml'),
]:
    run(items[name])
    assert output.read_text() == theme, output
assert all('install-theme.sh' not in h for h in [*config['hooks'], *items.values()])
vim = home / '.vim/colors/tinted-theming.vim'
run(items['tinted-vim'])
assert vim.read_text() == 'set background=dark\n' + theme
run(items['tinted-vim'], TINTY_SCHEME_VARIANT='light', TINTY_SCHEME_SYSTEM='base24')
assert vim.read_text() == 'set background=light\n' + theme
vim_item = next(item for item in config['items'] if item['name'] == 'tinted-vim')
assert vim_item['supported-systems'] == ['base16', 'base24']
assert all('vim.sh' not in hook for hook in [*config['hooks'], *items.values()])
assert all('--fallback' not in hook for hook in config['hooks'])
print('Inline theme copy and Vim supported systems tests passed')
PY
