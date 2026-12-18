#!/usr/bin/env bash
set -eu
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
src="$repo/chezmoi"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/source/dot_config" "$fixture/source/dot_vim" "$fixture/home"
cp -R "$src/dot_config/nvim" "$fixture/source/dot_config/"
cp -R "$src/dot_hammerspoon" "$fixture/source/"
cp "$src/dot_sops.yaml" "$fixture/source/"
cp "$src/dot_vim/vimrc" "$fixture/source/dot_vim/"
cp -R "$src/dot_vim/config" "$fixture/source/dot_vim/"
mkdir -p "$fixture/source/dot_vim/autoload"
cp -R "$src/dot_vim/autoload/"* "$fixture/source/dot_vim/autoload/"
# Isolated fixture: no package downloads, scripts, secrets or real home changes.
: >"$fixture/config.toml"
cm() {
  chezmoi --source "$fixture/source" --destination "$fixture/home" \
    --config "$fixture/config.toml" --persistent-state "$fixture/state.boltdb" \
    --cache "$fixture/cache" --no-tty "$@"
}
if [[ $(uname -s) == Darwin ]]; then
  cp "$src/.chezmoiremove.tmpl" "$fixture/source/"
  legacy_modules=(localsend-{status.lua,icon.png,icon-license.txt} wireguard-{status.lua,icon.png,icon-license.txt,disconnect.sh})
  mkdir -p "$fixture/home/.hammerspoon/modules"
  for file in "${legacy_modules[@]}"; do
    touch "$fixture/home/.hammerspoon/modules/$file"
  done
fi
cm apply
if [[ $(uname -s) == Darwin ]]; then
  for file in "${legacy_modules[@]}"; do
    test ! -e "$fixture/home/.hammerspoon/modules/$file"
  done
fi
for file in .config/nvim/init.lua .config/nvim/lazy-lock.json .vim/vimrc .hammerspoon/init.lua .sops.yaml; do
  test -f "$fixture/home/$file"
  test ! -L "$fixture/home/$file"
done
test ! -L "$fixture/home/.config/nvim"
test ! -L "$fixture/home/.vim/config"
for file in settings render search clipboard actions navigation ignored; do
  test -f "$fixture/home/.vim/autoload/nerdtree_ext/$file.vim"
  test ! -L "$fixture/home/.vim/autoload/nerdtree_ext/$file.vim"
done
for file in buffers windows fzf_ext; do
  test -f "$fixture/home/.vim/autoload/$file.vim"
  test ! -L "$fixture/home/.vim/autoload/$file.vim"
done
for file in nerdtree airline startify fzf which-key buffers git lsp markdown; do
  test -f "$fixture/home/.vim/config/plugins/$file.vim"
done
test ! -L "$fixture/home/.hammerspoon"
test -x "$fixture/home/.hammerspoon/modules/aerospace-move-node.sh"
test -f "$fixture/home/.hammerspoon/modules/localsend/status.lua"
test -f "$fixture/home/.hammerspoon/modules/localsend/localsend-icon.png"
test -f "$fixture/home/.hammerspoon/modules/wireguard/status.lua"
test -f "$fixture/home/.hammerspoon/modules/wireguard/wireguard-icon.png"
test -f "$fixture/home/.hammerspoon/modules/wireguard/wireguard-disconnect.sh"
lock="$fixture/home/.config/nvim/lazy-lock.json"
printf '\n' >>"$lock"
cm status | grep -E '^MM[[:space:]]+.*lazy-lock.json$'
cm diff "$lock" | grep -q 'lazy-lock.json'
cm re-add "$lock"
cmp "$lock" "$fixture/source/dot_config/nvim/lazy-lock.json"
mkdir -p "$fixture/home/.vim/plugged" "$fixture/home/.config/nvim/colors"
touch "$fixture/home/.vim/plugged/keep" "$fixture/home/.config/nvim/colors/keep"
cm apply
test -f "$fixture/home/.vim/plugged/keep"
test -f "$fixture/home/.config/nvim/colors/keep"
printf '%s\n' 'Managed config deployment and lockfile reconciliation passed'
