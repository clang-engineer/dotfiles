#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config"
mkdir -p "$tmp/bin" "$XDG_CACHE_HOME/tinted-theming/tinty" "$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/tmux"
export PATH="$tmp/bin:$PATH"
cat >"$tmp/bin/tinty" <<'EOF'
#!/bin/sh
case "$1" in
  current)
    printf 'current\n' >> "$TINTY_CURRENT_CALLS"
    [ -n "${TINTY_CURRENT-base24-fixture}" ] || exit 1
    printf '%s\n' "${TINTY_CURRENT-base24-fixture}" ;;
  list)
    if [ "${2:-}" = --json ]; then
      printf '%s\n' '[{"id":"base16-fixture","system":"base16","variant":"dark"},{"id":"base24-fixture","system":"base24","variant":"light"},{"id":"tinted8-fixture","system":"tinted8","variant":"dark"},{"id":"future-fixture","system":"future","variant":"dark"},{"id":"base16-middle","system":"base16","variant":"light"},{"id":"base16-z-fixture","system":"base16","variant":"dark"},{"id":"base16-other","system":"base16","variant":"dark"},{"id":"base24-other","system":"base24","variant":"dark"}]'
    else
      printf '%s\n' base16-fixture base24-fixture tinted8-fixture future-fixture base16-middle base16-z-fixture base16-other-dark base16-other-light base24-other
    fi ;;
esac
EOF
chmod +x "$tmp/bin/tinty"
cache="$XDG_CACHE_HOME/tinted-theming/tinty"
printf '%s\n' '{"items":[{"id":"owner/fixture","stars":1234,"createdAt":"2020-02-03T12:00:00Z","pushedAt":"2025-06-07T08:00:00Z"}]}' >"$cache/radar-ranks.json"
printf '%s\n' '{"version":1,"families":{"fixture":{"stars":1234,"representative":"owner/fixture"},"middle":{"stars":1234,"representative":"owner/middle"}},"schemes":{"base16-fixture":"fixture","base24-fixture":"fixture","tinted8-fixture":"fixture","future-fixture":"fixture","base16-z-fixture":"fixture","base16-middle":"middle"},"groups":{"base16-fixture":"fixture","base24-fixture":"fixture","base16-z-fixture":"fixture","base16-middle":"middle","base16-other-dark":"other","base16-other-light":"other","base24-other":"other"},"labels":{"fixture":"Fixture","middle":"Middle","other":"Other"}}' >"$cache/theme-families.json"
printf '%s\n' '{"themes":[{"schemes":["fixture"]}]}' >"$XDG_CONFIG_HOME/tinted-theming/tinty/hooks/tmux/native-themes.json"
src="$root/chezmoi/dot_config/fish/functions/__tinty_ranked_schemes.fish"
fish -n "$src"
# Fish expands $argv; the POSIX shell must pass this program literally.
# shellcheck disable=SC2016
fish -c 'source $argv[1]; __tinty_ranked_schemes base24-fixture' "$src" >"$tmp/result"
cat "$tmp/result"
test "$(grep -c '^F	' "$tmp/result")" = 3
test "$(grep -c '^V	' "$tmp/result")" = 9
grep '^F	base16-fixture' "$tmp/result" | grep -F '1,234' | grep -F 'Fixture  (2 variants)'
grep '^F	base16-middle' "$tmp/result" | grep -F 'Middle  (1 variant)'
grep '^F	base24-other' "$tmp/result" | grep -F 'Other  (3 variants)' | grep -F ' - '
grep '^F	base16-fixture' "$tmp/result" | awk -F '	' '$5 == "owner/fixture" && $6 == "2020-02-03" && $7 == "2025-06-07" { found=1 } END { exit !found }'
grep '^F	base16-fixture' "$tmp/result" | awk -F '	' '$8 == "Fixture" { found=1 } END { exit !found }'
awk -F '	' '$1 == "F" && $4 ~ /^\* / { count++; if ($3 != "fixture") bad=1 } END { exit (bad || count != 1) }' "$tmp/result"
grep '^F	base16-middle' "$tmp/result" | awk -F '	' '$5 == "owner/middle" && $6 == "-" && $7 == "-" { found=1 } END { exit !found }'
grep '^V	base16-fixture' "$tmp/result" | grep -F '16      default'
grep '^V	base24-fixture' "$tmp/result" | grep -F '* 24  󰖨   default'
grep '^V	base16-other-light' "$tmp/result" | grep -F '16  󰖨    '
grep '^V	base16-z-fixture' "$tmp/result" | grep -F '16       z-fixture'
if grep '^V	base16-fixture' "$tmp/result" | grep -F '󰖨'; then exit 1; fi
if grep '^V	base16-other' "$tmp/result" | grep -F ''; then exit 1; fi
test "$(awk -F '	' '$1=="F" {print $3}' "$tmp/result")" = "$(printf '%s\n' fixture middle other)"
test "$(awk -F '\t' '$1=="V" && $3=="fixture" {print $2}' "$tmp/result")" = "$(printf '%s\n' base16-fixture base24-fixture tinted8-fixture future-fixture base16-z-fixture)"
grep '^V	tinted8-fixture' "$tmp/result" | grep -F 'T8'
awk -F '	' '$1 == "V" && $4 ~ /^\* / { count++; if ($2 != "base24-fixture") bad=1 } END { exit (bad || count != 1) }' "$tmp/result"
cat >"$tmp/bin/fzf" <<'EOF'
#!/bin/sh
printf 'CALL\n' >> "$FZF_CALLS"
printf '%s\n' "$*" >> "$FZF_ARGS"
case "$*" in
  *Family*)
    if [ -n "${FZF_TOGGLE_STATE:-}" ]; then
      toggles=0
      if [ -f "$FZF_TOGGLE_STATE" ]; then toggles=$(cat "$FZF_TOGGLE_STATE"); fi
      if [ "$toggles" -lt "${FZF_TOGGLES:-1}" ]; then
        printf '%s\n' "$((toggles + 1))" > "$FZF_TOGGLE_STATE"
        printf '\n0\n__tinty_light__\n'
        exit "${FZF_TOGGLE_STATUS:-0}"
      else
        cat > "$FZF_VISIBLE_FAMILIES"
        printf '\n1\n'
        awk -F '\t' -v family="${FZF_FAMILY:-fixture}" '$3 == family {print; exit}' "$FZF_VISIBLE_FAMILIES"
      fi
      exit
    fi ;;
esac
case "$*" in
  *Variant*)
    if [ -n "${FZF_VISIBLE_VARIANTS:-}" ]; then
      cat > "$FZF_VISIBLE_VARIANTS"
      awk -F '\t' -v id="${FZF_SCHEME:-base24-fixture}" '$2 == id {print; exit}' "$FZF_VISIBLE_VARIANTS"
      exit
    fi
    if [ "${FZF_CANCEL_VARIANT:-0}" = 1 ]; then exit 130; fi
    if [ -n "${FZF_RETURN_STATE:-}" ] && [ ! -e "$FZF_RETURN_STATE" ]; then
      : > "$FZF_RETURN_STATE"
      printf '%s\n' __tinty_back__
      exit
    fi
    awk -F '\t' -v id="${FZF_SCHEME:-base24-fixture}" '$1 == "V" && $2 == id { print; exit }' ;;
  *Family*)
    # fzf --print-query and the Enter transform emit query, position, then row.
    if [ -n "${FZF_RETURN_STATE:-}" ] && [ -e "$FZF_RETURN_STATE" ]; then
      case "$*" in
        *'--bind load:pos(3)'*'--query=other'*) printf '%s\n' other 3; awk 'NR == 3 { print; exit }' ;;
        *) exit 1 ;;
      esac
    else
      family="${FZF_FAMILY:-fixture}"
      if [ -n "${FZF_RETURN_STATE:-}" ]; then query="$family"; else query=; fi
      printf '%s\n' "$query"
      awk -F '\t' -v family="$family" '$1 == "F" && $3 == family { print NR; print; exit }'
    fi ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/fzf"
export FZF_CALLS="$tmp/calls" FZF_ARGS="$tmp/args" TINTY_CURRENT_CALLS="$tmp/current-calls"
widget="$root/chezmoi/dot_config/fish/functions/__tinty_scheme_widget.fish"
fish -n "$widget"
run_widget() {
  # Fish expands $argv and $WIDGET_INPUT, not the POSIX shell.
  # shellcheck disable=SC2016
  WIDGET_INPUT="${1:-tinty apply }" fish -c '
    function commandline
      if contains -- --cut-at-cursor $argv
        echo "$WIDGET_INPUT"
      else if contains -- --replace $argv
        echo "SELECTED:$argv[-1]"
      end
    end
    source $argv[1]; source $argv[2]; __tinty_scheme_widget
  ' "$src" "$widget"
}
run_widget >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
test "$(wc -l <"$FZF_CALLS" | tr -d ' ')" = 2
test "$(wc -l <"$TINTY_CURRENT_CALLS" | tr -d ' ')" = 1
FZF_FAMILY=middle FZF_SCHEME=base16-middle run_widget >"$tmp/widget"
grep -qx 'SELECTED:base16-middle' "$tmp/widget"
test "$(wc -l <"$FZF_CALLS" | tr -d ' ')" = 4
FZF_FAMILY=fixture FZF_CANCEL_VARIANT=1 run_widget >"$tmp/widget"
if grep -q '^SELECTED:' "$tmp/widget"; then
  cat "$FZF_CALLS" "$tmp/widget" >&2
  exit 1
fi
FZF_FAMILY=other FZF_SCHEME=base24-other FZF_CANCEL_VARIANT=0 FZF_RETURN_STATE="$tmp/returned" run_widget >"$tmp/widget"
if ! grep -qx 'SELECTED:base24-other' "$tmp/widget"; then
  cat "$FZF_CALLS" "$tmp/widget" >&2
  exit 1
fi
test "$(wc -l <"$FZF_CALLS" | tr -d ' ')" = 10
: >"$FZF_ARGS"
TINTY_CURRENT=base16-unlisted FZF_FAMILY=fixture FZF_SCHEME=base24-fixture FZF_RETURN_STATE='' FZF_CANCEL_VARIANT=0 run_widget >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
test "$(grep -Fc -- '--border-label=Current: base16-unlisted' "$FZF_ARGS")" = 2
if grep -q 'Current: Fixture' "$FZF_ARGS"; then exit 1; fi
: >"$FZF_ARGS"
TINTY_CURRENT='' FZF_FAMILY=fixture FZF_RETURN_STATE='' run_widget >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
if grep -q 'Current:' "$FZF_ARGS"; then exit 1; fi
run_widget 'tinty info ' >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
test "$(wc -l <"$FZF_CALLS" | tr -d ' ')" = 16

# Metadata filtering includes light schemes without "light" in their name,
# excludes dark-only families, and selects a light family preview.
sed 's/"id":"base16-middle","system":"base16","variant":"light"/"id":"base16-middle","system":"base16","variant":"dark"/' "$tmp/bin/tinty" >"$tmp/bin/tinty.new"
mv "$tmp/bin/tinty.new" "$tmp/bin/tinty"
chmod +x "$tmp/bin/tinty"
export FZF_TOGGLE_STATE="$tmp/toggle" FZF_VISIBLE_FAMILIES="$tmp/families" FZF_VISIBLE_VARIANTS="$tmp/variants"
run_widget >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
test "$(cut -f3 "$FZF_VISIBLE_FAMILIES")" = "$(printf '%s\n' fixture other)"
awk -F '\t' '$3 == "fixture" {if ($2 != "base24-fixture") exit 1; found=1} END {if (!found) exit 1}' "$FZF_VISIBLE_FAMILIES"
test "$(cut -f2 "$FZF_VISIBLE_VARIANTS")" = base24-fixture

# A second toggle restores dark variants and dark-only families.
rm "$FZF_TOGGLE_STATE"
FZF_TOGGLES=2 FZF_FAMILY=middle FZF_SCHEME=base16-middle run_widget >"$tmp/widget"
grep -qx 'SELECTED:base16-middle' "$tmp/widget"
test "$(cut -f3 "$FZF_VISIBLE_FAMILIES")" = "$(printf '%s\n' fixture middle other)"

# fzf exits 1 on an empty match set even when the toggle action printed output.
rm "$FZF_TOGGLE_STATE"
FZF_TOGGLE_STATUS=1 FZF_TOGGLES=1 FZF_FAMILY=fixture FZF_SCHEME=base24-fixture run_widget >"$tmp/widget"
grep -qx 'SELECTED:base24-fixture' "$tmp/widget"
