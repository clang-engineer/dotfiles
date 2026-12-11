#!/bin/sh
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/bin"
export PATH="$fixture/bin:$PATH" XDG_CACHE_HOME="$fixture/cache"
export FONT_RANK_FIXTURE="$fixture/rankings.json"
cp "$repo/chezmoi/dot_local/bin/executable_ghostty-font" "$fixture/bin/ghostty-font"
cat >"$fixture/bin/ghostty" <<'EOF'
#!/bin/sh
[ "$1" = +list-fonts ] || exit 1
if [ -n "${FONT_LIST_FIXTURE:-}" ]; then cat "$FONT_LIST_FIXTURE"; exit; fi
printf '%s\n' 'JetBrains Mono' '  JetBrains Mono Regular' '' 'IBM Plex Mono' "Developer's Mono" 'PT Mono' 'FiraCode Nerd Font'
EOF
cat >"$fixture/bin/curl" <<'EOF'
#!/bin/sh
[ "${CURL_FAIL:-0}" = 0 ] || exit 22
cat "$FONT_RANK_FIXTURE"
EOF
chmod +x "$fixture/bin/ghostty" "$fixture/bin/ghostty-font" "$fixture/bin/curl"
cat >"$FONT_RANK_FIXTURE" <<'EOF'
{"categories":[{"id":"coding-fonts","items":[
  {"id":"tonsky/FiraCode","stars":9000},
  {"id":"IBM/plex","stars":8000},
  {"id":"dev/DevelopersMono","stars":200},
  {"id":"JetBrains/JetBrainsMono","stars":100}
]}]}
EOF
completions() {
  # Fish expands $argv, not the POSIX shell.
  # shellcheck disable=SC2016
  fish --no-config -c 'set -p fish_function_path $argv[1]; source $argv[2]; complete -C "ghostty-font "' \
    "$repo/chezmoi/dot_config/fish/functions" \
    "$repo/chezmoi/dot_config/fish/completions/ghostty-font.fish"
}
printf '%s\t%s\n' \
  'FiraCode Nerd Font' '#1 ·  9,000 Stars · tonsky/FiraCode' \
  "Developer's Mono" '#3 ·  200 Stars · dev/DevelopersMono' \
  'JetBrains Mono' '#4 ·  100 Stars · JetBrains/JetBrainsMono' \
  'IBM Plex Mono' '순위 미확인' \
  'PT Mono' '순위 미확인' >"$fixture/expected"
completions >"$fixture/result"
diff -u "$fixture/expected" "$fixture/result"
cache="$XDG_CACHE_HOME/ghostty/font-ranks.json"
cp "$cache" "$fixture/cached"
touch -t 200001010000 "$cache"
CURL_FAIL=1 completions >"$fixture/result"
diff -u "$fixture/expected" "$fixture/result"
cmp "$cache" "$fixture/cached"

# A missing remote category must not discard previously collected rankings.
printf '%s\n' '{"categories":[]}' >"$FONT_RANK_FIXTURE"
completions >"$fixture/result"
diff -u "$fixture/expected" "$fixture/result"
cmp "$cache" "$fixture/cached"

# Ambiguous repository names must not assign a guessed rank.
cat >"$FONT_RANK_FIXTURE" <<'EOF'
{"categories":[{"id":"coding-fonts","items":[
  {"id":"one/JetBrainsMono","stars":100},
  {"id":"two/jetbrains-mono","stars":200}
]}]}
EOF
completions >"$fixture/result"
printf 'JetBrains Mono\t순위 미확인\n' >"$fixture/unranked"
grep '^JetBrains Mono' "$fixture/result" | cmp - "$fixture/unranked"
rm "$cache"
CURL_FAIL=1 completions >"$fixture/result"
test "$(awk -F '\t' '$2 == "순위 미확인" { n++ } END { print n }' "$fixture/result")" -eq 5

# Patched family names must retain their upstream project, including renamed families.
export FONT_LIST_FIXTURE="$fixture/fonts"
cat >"$fixture/aliases" <<'EOF'
0xProto Nerd Font Mono	0xType/0xProto
3270 Nerd Font	rbanffy/3270font
3270 Nerd Font Mono	rbanffy/3270font
Agave Nerd Font Mono	blobject/agave
Cascadia Code NF	microsoft/cascadia-code
CommitMono Nerd Font Mono	eigilnikolajsen/commit-mono
FantasqueSansM Nerd Font	belluzj/fantasque-sans
FantasqueSansM Nerd Font Mono	belluzj/fantasque-sans
FiraCode Nerd Font Mono	tonsky/FiraCode
Iosevka Nerd Font Mono	be5invis/Iosevka
IoskeleyMonoTerm Nerd Font	ahatem/IoskeleyMono
IoskeleyMonoTerm Nerd Font Mono	ahatem/IoskeleyMono
JetBrains Mono NL	JetBrains/JetBrainsMono
Lilex Nerd Font Mono	mishamyrt/Lilex
Maple Mono NF	subframe7536/maple-font
MartianMono Nerd Font Mono	evilmartians/mono
MesloLGL Nerd Font Mono	andreberg/Meslo-Font
MesloLGMDZ Nerd Font Mono	andreberg/Meslo-Font
MesloLGS Nerd Font Mono	andreberg/Meslo-Font
Monocraft	IdreesInc/Monocraft
SauceCodePro Nerd Font	adobe-fonts/source-code-pro
SauceCodePro Nerd Font Mono	adobe-fonts/source-code-pro
VictorMono Nerd Font Mono	rubjo/victor-mono
EOF
cut -f1 "$fixture/aliases" >"$FONT_LIST_FIXTURE"
cut -f2 "$fixture/aliases" | jq -Rn '
  [inputs] | unique | map({id: ., stars: 100})
  | {categories: [{id: "coding-fonts", items: .}]}
' >"$FONT_RANK_FIXTURE"
completions >"$fixture/result"
while IFS="$(printf '\t')" read -r family project; do
  awk -F '\t' -v family="$family" -v project="$project" '
    $1 == family && substr($2, length($2) - length(project) + 1) == project { found = 1 }
    END { exit !found }
  ' "$fixture/result"
done <"$fixture/aliases"
printf '%s\n' 'Font completions: ranking, spaces, unknown and ambiguous names, and offline cache safety passed'
