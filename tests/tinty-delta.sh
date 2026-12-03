#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
hook="$tmp/delta-hook.sh"
python3 - "$root" >"$hook" <<'PY'
from pathlib import Path
import sys
import tomllib

config = tomllib.loads((Path(sys.argv[1]) / "chezmoi/dot_config/tinted-theming/tinty/config.toml").read_text())
print(next(hook for hook in config["hooks"] if "/hooks/delta/apply.sh" in hook))
PY
export HOME="$tmp/home user's" XDG_CONFIG_HOME="$tmp/config dir's"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME"
# Install the managed hook into both the configured and fallback paths.
for conf in "$XDG_CONFIG_HOME" "$HOME/.config"; do
  dir="$conf/tinted-theming/tinty/hooks/delta"
  mkdir -p "$dir"
  cp "$root/chezmoi/dot_config/tinted-theming/tinty/hooks/delta/executable_apply.sh" "$dir/apply.sh"
  chmod +x "$dir/apply.sh"
done
cat >"$GIT_CONFIG_GLOBAL" <<EOF
[delta]
    navigate = true
    line-numbers = true
[include]
    path = "$XDG_CONFIG_HOME/delta/theme.gitconfig"
EOF
apply() {
  TINTY_SCHEME_SYSTEM="$1" TINTY_SCHEME_VARIANT="$2" sh "$hook"
}
check() {
  test "$(git config --global --includes --get delta.syntax-theme)" = "$1"
  test "$(git config --global --includes --get delta.light)" = "$2"
  test "$(git config --global --includes --get delta.navigate)" = true
  test "$(git config --global --includes --get delta.line-numbers)" = true
  # Delta must accept both the Git include and the selected syntax theme.
  if command -v delta >/dev/null 2>&1; then delta --show-config >/dev/null; fi
}
# Switching from a previous dark theme to Tinted8 light must replace both
# settings, not retain the previous Base16 syntax theme or dark diff mode.
apply base24 dark
check base16-256 false
apply tinted8 light
check ansi true
apply tinted8 dark
check ansi false
apply base16 light
check base16-256 true
# Empty XDG_CONFIG_HOME must use the same HOME fallback as Git config.
XDG_CONFIG_HOME='' apply tinted8 light
test "$(git config --file "$HOME/.config/delta/theme.gitconfig" --get delta.light)" = true
printf 'Delta theme transition tests passed\n'
