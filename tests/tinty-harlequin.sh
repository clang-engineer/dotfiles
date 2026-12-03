#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
launcher=$(command -v harlequin || :)
if [ -z "$launcher" ]; then
  printf 'SKIP: Harlequin is not installed\n'
  exit 0
fi

# Test the deployed filename: harlequin.py would shadow Harlequin's package.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/hooks"
cp "$root/chezmoi/dot_config/tinted-theming/tinty/hooks/executable_harlequin.py" \
  "$tmp/hooks/harlequin.py"
printf '[profiles.fixture]\ntheme = "textual-dark"\n' > "$tmp/harlequin.toml"
HARLEQUIN_CONFIG_PATH="$tmp/harlequin.toml" \
  TINTY_SCHEME_SLUG=tinted8-unknown-fixture TINTY_SCHEME_VARIANT=light \
  python3 "$tmp/hooks/harlequin.py"
grep -Fx 'theme = "textual-light"' "$tmp/harlequin.toml"
