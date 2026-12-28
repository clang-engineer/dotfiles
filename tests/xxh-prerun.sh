#!/usr/bin/env bash
set -eu

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
hook="$repo/chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools/prerun.sh"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/xxh-home-guard.XXXXXX")"
trap 'rm -rf -- "$fixture"' EXIT
account="$fixture/account"
isolated="$fixture/xxh"
mkdir -p -- "$account/.vim/config" "$account/.vim/autoload" "$account/.vim/dashboard" "$isolated"
printf '%s\n' 'Existing account configuration' >"$fixture/expected"
for path in config/protected.vim autoload/protected.vim dashboard/protected.txt; do
  cp -- "$fixture/expected" "$account/.vim/$path"
done

assert_protected() {
  local label="$1" path
  shift
  if ! "$@" >"$fixture/stdout" 2>"$fixture/stderr"; then
    printf 'Prerun unexpectedly failed for %s\n' "$label" >&2
    exit 1
  fi
  for path in config/protected.vim autoload/protected.vim dashboard/protected.txt; do
    cmp -s -- "$fixture/expected" "$account/.vim/$path"
  done
}

# No forced Vim startup configuration for a HOME override or profile symlink.
for mode in override missing empty; do
  case "$mode" in
    override) export XXH_HOME="$isolated" ;;
    missing) unset XXH_HOME ;;
    empty) export XXH_HOME= ;;
  esac
  assert_protected "$mode" env -u VIMINIT -u XXH_VIMRC HOME="$account" \
    "$BASH" -eu -c 'source "$1"; test -z "${VIMINIT+x}"; test -z "${XXH_VIMRC+x}"' prerun "$hook"
done
ln -s -- "$account/.vim" "$isolated/.vim"
assert_protected 'symlinked Vim profile' env -u VIMINIT -u XXH_VIMRC HOME="$isolated" XXH_HOME="$isolated" \
  "$BASH" -eu -c 'source "$1"; test -z "${VIMINIT+x}"; test -z "${XXH_VIMRC+x}"' prerun "$hook"
unlink "$isolated/.vim"
mkdir -p -- "$isolated/.vim/plugged" "$isolated/.vim/dashboard"
cp -- "$fixture/expected" "$isolated/.vim/plugged/protected"
cp -- "$fixture/expected" "$isolated/.vim/dashboard/legacy.txt"
env HOME="$isolated" XXH_HOME="$isolated" "$BASH" -eu -c '
  source "$1"
  test "$XXH_VIMRC" = "$(dirname "$1")/vim/vimrc"
  test "${PATH%%:*}" = "$(dirname "$1")/bin"
  test "$EDITOR" = vim
  test "$ATUIN_AUTO_SYNC" = false
  test -n "$VIMINIT"
  source "$1"
' prerun "$hook"
cmp -s -- "$fixture/expected" "$isolated/.vim/plugged/protected"
cmp -s -- "$fixture/expected" "$isolated/.vim/dashboard/legacy.txt"
test ! -e "$isolated/.vim/vimrc"
printf '%s\n' 'xxh Prerun exports environments without changing files or overriding an account Vim profile'
