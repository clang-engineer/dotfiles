#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
src="$root/chezmoi/dot_config/tinted-theming/tinty"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home user's" XDG_CONFIG_HOME="$tmp/config dir's"
unset NVIM_APPNAME YAZI_CONFIG_HOME
# Test native deployment against the same default paths as chezmoi.
export XDG_CONFIG_HOME="$HOME/.config"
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
items = {item['name']: item for item in config['items']}
home = Path(os.environ['HOME'])
theme = Path(os.environ['TINTY_THEME_FILE_PATH']).read_text()
def run(hook, **values):
    subprocess.run(['sh', '-c', hook], env=dict(os.environ, **values), check=True)

# Exercise actual Tinty native writes with isolated local fixture repositories.
targets = {
    'tinted-nvim': '~/.config/nvim/colors/tinted-theming.vim',
    'tinted-terminal': '~/.config/ghostty/themes/tinted-theming',
    'tinted-yazi': '~/.config/yazi/flavors/tinted-scheme.yazi/flavor.toml',
    'tinted-lazygit': '~/.config/tinted-theming/tinty/generated/lazygit.yml',
}
root = home.parent
fixture = root / 'native.toml'
data = root / 'native-data'
scheme = data / 'scheme-repos/schemes/base16/fixture.yaml'
scheme.parent.mkdir(parents=True)
scheme.write_text('system: base16\nname: Fixture\nslug: fixture\nauthor: Test\nvariant: dark\npalette:\n' +
                  ''.join(f"  base{i:02X}: '#{i:06x}'\n" for i in range(16)))
(data / 'artifacts').mkdir()
blocks = Path(sys.argv[1]).read_text().split('[[items]]')[1:]
selected = []
for name, target in targets.items():
    item = items[name]
    assert item['write-to-file'] == [target], item
    if name == 'tinted-terminal':
        assert 'pkill' in item['hook'] and 'cp ' not in item['hook'], item
    else:
        assert 'hook' not in item, item
    selected.append(next(block for block in blocks if f'name = "{name}"' in block))
    source = data / 'repos' / name / item['themes-dir'] / 'base16-fixture'
    source.parent.mkdir(parents=True)
    source.write_text(name + '\n')
fixture.write_text('[[items]]' + '[[items]]'.join(selected))
cmd = ['tinty', f'--config={fixture}', f'--data-dir={data}', 'apply', 'base16-fixture']
for suffix in ('', ' updated'):
    for name in targets:
        source = data / 'repos' / name / items[name]['themes-dir'] / 'base16-fixture'
        source.write_text(name + suffix + '\n')
    subprocess.run(cmd, check=True)
    for name, target in targets.items():
        assert Path(target).expanduser().read_text() == name + suffix + '\n', target

items = {name: item['hook'] for name, item in items.items() if 'hook' in item}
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
print('Native Tinty file deployment and Vim supported systems tests passed')
PY
