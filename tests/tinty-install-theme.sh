#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
src="$root/chezmoi/dot_config/tinted-theming/tinty"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home user's" XDG_CONFIG_HOME="$tmp/config dir's"
export NVIM_APPNAME=custom-nvim YAZI_CONFIG_HOME="$tmp/yazi custom"
mkdir -p "$HOME" "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks" "$tmp/bin" "$tmp/data/repos/tinted-vim/colors"
cp "$src/hooks/executable_install-theme.sh" "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/install-theme.sh"
chmod +x "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/install-theme.sh"
mkdir -p "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/ghostty"
cp "$src/hooks/ghostty/executable_apply.sh" "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/ghostty/apply.sh"
chmod +x "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/ghostty/apply.sh"
export TEST_DATA="$tmp/data" TINTY_THEME_FILE_PATH="$tmp/theme" TINTY_SCHEME_VARIANT=dark
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/tinty" <<'EOF'
#!/bin/sh
[ "$*" = 'config --data-dir-path' ] || exit 2
printf '%s\n' "$TEST_DATA"
EOF
chmod +x "$tmp/bin/tinty"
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
data = Path(os.environ['TEST_DATA'])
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
assert all('\n' not in h for h in config['hooks'])
assert all('\n' not in h for h in items.values())
vim = home / '.vim/colors/tinted-theming.vim'
run(items['tinted-vim'])
assert vim.read_text() == 'set background=dark\n' + theme
fallback = next(h for h in config['hooks'] if 'vim-fallback' in h)
run(fallback, TINTY_SCHEME_SYSTEM='base16')
assert vim.read_text() == 'set background=dark\n' + theme
colors = data / 'repos/tinted-vim/colors'
(colors / 'base16-fixture.vim').write_text('base16\n')
(colors / 'base24-fixture.vim').write_text('base24\n')
env = dict(TINTY_SCHEME_SYSTEM='tinted8', TINTY_SCHEME_ID='tinted8-fixture', TINTY_SCHEME_VARIANT='light')
run(fallback, **env)
assert vim.read_text() == 'set background=light\nbase24\n'
(colors / 'base24-fixture.vim').unlink()
run(fallback, **env)
assert vim.read_text() == 'set background=light\nbase16\n'
(colors / 'base16-fixture.vim').unlink()
run(fallback, **env)
assert vim.read_text() == 'set background=light\nbase16\n'
print('Shared theme install and Vim fallback tests passed')
PY
