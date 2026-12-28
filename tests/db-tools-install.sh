#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GOCACHE=$(go env GOCACHE)
export GOMODCACHE=$(go env GOMODCACHE)
chezmoi --source "$repo/chezmoi" execute-template <"$repo/chezmoi/run_onchange_after_11-build-db-tools.sh.tmpl" >"$tmp/install.sh"
bash -n "$tmp/install.sh"

verify_binary() {
  local home=$1 binary=$2
  test -x "$home/.local/bin/$binary"
  go version -m "$home/.local/bin/$binary" |
    grep -F $'\tpath\tgithub.com/clang-engineer/dotfiles/tools/db-tools/cmd/'"$binary" >/dev/null
  "$home/.local/bin/$binary" --help >/dev/null
}

# A fresh home installs direct executables.
fresh="$tmp/fresh"
mkdir -p "$fresh"
HOME="$fresh" bash "$tmp/install.sh"
for binary in db-catalog db-password sqlit-sync; do
  verify_binary "$fresh" "$binary"
  test ! -e "$fresh/.local/libexec/$binary"
done

# A previous installation migrates only the two known wrappers and binaries.
legacy="$tmp/legacy"
mkdir -p "$legacy/.local/bin" "$legacy/.local/libexec"
for binary in db-catalog db-password; do
  cp "$fresh/.local/bin/$binary" "$legacy/.local/libexec/$binary"
  sed "s/@NAME@/$binary/g" >"$legacy/.local/bin/$binary" <<'WRAPPER'
#!/bin/sh
set -eu
binary="$HOME/.local/libexec/@NAME@"
if [ ! -x "$binary" ]; then
  printf '%s\n' "@NAME@: run 'chezmoi apply' to build the binary" >&2
  exit 1
fi
exec "$binary" "$@"
WRAPPER
  chmod +x "$legacy/.local/bin/$binary"
done
printf 'unrelated\n' >"$legacy/.local/libexec/custom"
HOME="$legacy" bash "$tmp/install.sh"
for binary in db-catalog db-password sqlit-sync; do
  verify_binary "$legacy" "$binary"
  test ! -e "$legacy/.local/libexec/$binary"
done
grep -Fx unrelated "$legacy/.local/libexec/custom"

# Reinstall over the now-owned native binaries without requiring wrappers.
HOME="$legacy" bash "$tmp/install.sh"
verify_binary "$legacy" db-password
verify_binary "$legacy" sqlit-sync

# Preserve user-owned files and links, even if the other name is free.
collision="$tmp/collision"
mkdir -p "$collision/.local/bin"
printf 'custom command\n' >"$collision/.local/bin/db-password"
if HOME="$collision" bash "$tmp/install.sh" >"$tmp/error" 2>&1; then
  echo 'Expected unmanaged-file collision to fail' >&2
  exit 1
fi
grep -F 'refusing to replace unmanaged' "$tmp/error"
grep -Fx 'custom command' "$collision/.local/bin/db-password"
test ! -e "$collision/.local/bin/db-catalog"
rm "$collision/.local/bin/db-password"
ln -s "$tmp/missing" "$collision/.local/bin/db-password"
if HOME="$collision" bash "$tmp/install.sh" >"$tmp/error" 2>&1; then
  echo 'Expected symlink collision to fail' >&2
  exit 1
fi
test -L "$collision/.local/bin/db-password"

rm "$collision/.local/bin/db-password"
printf 'custom sqlit sync\n' >"$collision/.local/bin/sqlit-sync"
if HOME="$collision" bash "$tmp/install.sh" >"$tmp/error" 2>&1; then
  echo 'Expected sqlit-sync collision to fail' >&2
  exit 1
fi
grep -F 'refusing to replace unmanaged' "$tmp/error"
grep -Fx 'custom sqlit sync' "$collision/.local/bin/sqlit-sync"
test ! -e "$collision/.local/bin/db-catalog"

echo 'db-tools native installation and owned-wrapper migration passed'
