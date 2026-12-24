#!/usr/bin/env bash
set -eu

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source_dir="$repo/chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/xxh-navi-cheats.XXXXXX")"
trap 'rm -rf -- "$fixture"' EXIT
stage="$fixture/plugin"
remote="$fixture/remote"
mkdir -p -- "$stage/bin" "$stage/autoload" "$remote/.local/share/navi/cheats"
touch "$stage/autoload/plug.vim"
cp -- "$(command -v rg)" "$stage/bin/rg"
cp -- "$source_dir/prerun.sh" "$stage/prerun.sh"
chezmoi --source "$repo/chezmoi" execute-template <"$source_dir/executable_build.sh.tmpl" >"$stage/build.sh"
bash "$stage/build.sh"
test "$(readlink "$stage/build/bin/ripgrep")" = rg
"$stage/build/bin/ripgrep" --version | grep -q '^ripgrep '

for cheat in "$repo"/chezmoi/dot_config/navi/exact_cheats/linux/*.cheat; do
  cmp -- "$cheat" "$stage/build/cheats/${cheat##*/}"
done
printf '%% linux, custom\n\n# Remote unique marker\necho remote-custom-ok\n' >"$remote/.local/share/navi/cheats/custom.cheat"
HOME="$remote" XXH_HOME='' bash -c '
  source "$1"
  source "$1"
  test -L "$HOME/.local/share/navi/cheats/dotfiles-linux"
  test "$(navi --print --best-match --query "List failed units before choosing a service")" = "systemctl --failed"
  test "$(navi --print --best-match --query "Remote unique marker")" = "echo remote-custom-ok"
' bash "$stage/build/prerun.sh"

mkdir -p -- "$fixture/existing/.local/share/navi/cheats/dotfiles-linux"
HOME="$fixture/existing" XXH_HOME='' bash -c '
  source "$1"
  test ! -L "$HOME/.local/share/navi/cheats/dotfiles-linux"
' bash "$stage/build/prerun.sh"

printf '%s\n' 'xxh packages the Linux folder and preserves remote personal cheats'
