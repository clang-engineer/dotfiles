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
cp -- "$source_dir/prerun.sh" "$stage/prerun.sh"
chezmoi --source "$repo/chezmoi" execute-template <"$source_dir/executable_build.sh.tmpl" >"$stage/build.sh"
bash "$stage/build.sh"

for cheat in process-port systemd user-permissions; do
  cmp -- "$repo/chezmoi/dot_config/navi/exact_cheats/$cheat.cheat" "$stage/build/cheats/$cheat.cheat"
done
test "$(find "$stage/build/cheats" -type f | wc -l | tr -d ' ')" = 3
printf '%% linux, custom\n\n# Remote unique marker\necho remote-custom-ok\n' >"$remote/.local/share/navi/cheats/custom.cheat"
printf '%% linux, custom\n\n# Keep remote version\necho remote-owned-ok\n' >"$remote/.local/share/navi/cheats/process-port.cheat"
HOME="$remote" XXH_HOME='' bash -c '
  source "$1"
  source "$1"
  test -L "$HOME/.local/share/navi/cheats/systemd.cheat"
  test ! -L "$HOME/.local/share/navi/cheats/process-port.cheat"
  test "$(navi --print --best-match --query "List failed units before choosing a service")" = "systemctl --failed"
  test "$(navi --print --best-match --query "Remote unique marker")" = "echo remote-custom-ok"
  test "$(navi --print --best-match --query "Keep remote version")" = "echo remote-owned-ok"
' bash "$stage/build/prerun.sh"

printf '%s\n' 'xxh links Linux cheats without replacing remote personal cheats'
