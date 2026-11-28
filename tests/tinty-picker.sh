#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config"
mkdir -p "$tmp/bin" "$XDG_CACHE_HOME/tinted-theming/tinty" "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/tmux"
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/tinty" <<'EOF'
#!/bin/sh
if [ "${2:-}" = --json ]; then
  printf '%s\n' '[{"id":"base16-fixture","system":"base16","variant":"dark"},{"id":"base24-fixture","system":"base24","variant":"light"},{"id":"base16-middle","system":"base16","variant":"light"},{"id":"base16-z-fixture","system":"base16","variant":"dark"},{"id":"base16-other","system":"base16","variant":"dark"}]'
else
  printf '%s\n' base16-fixture base24-fixture base16-middle base16-z-fixture base16-other
fi
EOF
chmod +x "$tmp/bin/tinty"
cache="$XDG_CACHE_HOME/tinted-theming/tinty"
printf '%s\n' '{"items":[]}' > "$cache/radar-ranks.json"
printf '%s\n' '{"version":1,"families":{"fixture":{"stars":1234},"middle":{"stars":1234}},"schemes":{"base16-fixture":"fixture","base24-fixture":"fixture","base16-z-fixture":"fixture","base16-middle":"middle"}}' > "$cache/theme-families.json"
printf '%s\n' '{"themes":[{"schemes":["fixture"]}]}' > "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/tmux/native-themes.json"
src="$root/chezmoi/dot_config/fish/functions/__tinty_ranked_schemes.fish"
fish -n "$src"
fish -c 'source $argv[1]; __tinty_ranked_schemes' "$src" > "$tmp/result"
cat "$tmp/result"
test "$(wc -l < "$tmp/result" | tr -d ' ')" = 4
grep '^base16-fixture' "$tmp/result" | grep -F '1,234' | grep -F 'fixture' | grep -F '[TMUX]'
grep '^base16-z-fixture' "$tmp/result" | grep -F 'fixture / z-fixture'
grep '^base16-middle' "$tmp/result" | grep -F 'middle' | grep -F '[light]'
if grep '^base24-' "$tmp/result"; then exit 1; fi
if grep '^base16-other' "$tmp/result" | grep -F '[TMUX]'; then exit 1; fi
test "$(cut -f1 "$tmp/result")" = "$(printf '%s\n' base16-fixture base16-z-fixture base16-middle base16-other)"
