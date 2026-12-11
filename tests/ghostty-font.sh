#!/bin/sh
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/source/dot_config/ghostty" "$fixture/source/dot_local/bin" \
  "$fixture/home" "$fixture/bin"
cp "$repo/chezmoi/dot_config/ghostty/config" \
  "$repo/chezmoi/dot_config/ghostty/font-fallbacks.conf" "$fixture/source/dot_config/ghostty/"
cp "$repo/chezmoi/dot_local/bin/executable_ghostty-font" "$fixture/source/dot_local/bin/"
: >"$fixture/chezmoi.toml"
cm() {
  chezmoi --source "$fixture/source" --destination "$fixture/home" \
    --config "$fixture/chezmoi.toml" --persistent-state "$fixture/state.boltdb" \
    --cache "$fixture/cache" --no-tty "$@"
}
cm apply
config="$fixture/home/.config/ghostty/font.conf"
helper="$fixture/home/.local/bin/ghostty-font"
test ! -e "$config"

cat >"$fixture/bin/ghostty" <<'EOF'
#!/bin/sh
[ "$1" = +list-fonts ] || exit 1
[ "${FONT_LIST_FAIL:-0}" = 0 ] || exit 1
printf '%s\n' 'JetBrains Mono' '  JetBrains Mono Regular' '' 'IBM Plex Mono' "Developer's Mono"
EOF
chmod +x "$fixture/bin/ghostty"
export PATH="$fixture/bin:$PATH"
export XDG_CONFIG_HOME="$fixture/home/.config"
cp "$fixture/home/.config/ghostty/font-fallbacks.conf" "$fixture/fallbacks"
cp "$fixture/home/.config/ghostty/config" "$fixture/main-config"

"$helper" 'IBM Plex Mono'
printf 'font-family = ""\nfont-family = "IBM Plex Mono"\n' >"$fixture/expected"
cmp "$config" "$fixture/expected"
cmp "$fixture/fallbacks" "$fixture/home/.config/ghostty/font-fallbacks.conf"
cmp "$fixture/main-config" "$fixture/home/.config/ghostty/config"
"$helper" "Developer's Mono"
test "$(sed -n '2p' "$config")" = "font-family = \"Developer's Mono\""
cp "$config" "$fixture/selected"
cm apply
cmp "$config" "$fixture/selected"

for invalid in '' 'Missing Font' 'JetBrains Mono Regular' 'bad"font' 'bad\font' 'IBM Plex Mono
font-size = 99'; do
  if "$helper" "$invalid"; then
    printf 'Unexpectedly accepted invalid font: %s\n' "$invalid" >&2
    exit 1
  fi
  cmp "$config" "$fixture/selected"
done
if FONT_LIST_FAIL=1 "$helper" 'IBM Plex Mono'; then
  printf '%s\n' 'Unexpectedly saved a font after font discovery failed' >&2
  exit 1
fi
cmp "$config" "$fixture/selected"

# First use without deployed configuration must fail without writing a selection.
rm "$config" "$fixture/home/.config/ghostty/config"
if "$helper" 'IBM Plex Mono'; then exit 1; fi
test ! -e "$config"
printf '%s\n' 'Ghostty font selection, fallbacks, failure safety and chezmoi persistence passed'
