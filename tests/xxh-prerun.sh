#!/usr/bin/env bash
set -eu

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
hook="$repo/chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools/prerun.sh"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/xxh-home-guard.XXXXXX")"
trap 'rm -rf -- "$fixture"' EXIT
account="$fixture/account"
isolated="$fixture/xxh"
mkdir -p -- "$account/.vim/config" "$account/.vim/autoload" "$account/.vim/dashboard" "$isolated"
printf '%s\n' 'Existing account configuration' > "$fixture/expected"
for path in config/protected.vim autoload/protected.vim dashboard/protected.txt; do
  cp -- "$fixture/expected" "$account/.vim/$path"
done

assert_protected() {
  local label="$1" path
  shift
  if "$@" > "$fixture/stdout" 2> "$fixture/stderr"; then
    printf 'Expected Prerun to reject %s\n' "$label" >&2
    exit 1
  fi
  for path in config/protected.vim autoload/protected.vim dashboard/protected.txt; do
    if ! cmp -s -- "$fixture/expected" "$account/.vim/$path"; then
      printf 'Prerun changed account configuration for %s: %s\n' "$label" "$path" >&2
      exit 1
    fi
  done
}

assert_protected 'overridden HOME' env HOME="$account" XXH_HOME="$isolated" \
  "$BASH" -eu -c 'source "$1"' prerun "$hook"
assert_protected 'missing XXH_HOME' env -u XXH_HOME HOME="$account" \
  "$BASH" -eu -c 'source "$1"' prerun "$hook"
assert_protected 'empty XXH_HOME' env HOME="$account" XXH_HOME= \
  "$BASH" -eu -c 'source "$1"' prerun "$hook"
ln -s -- "$account/.vim" "$isolated/.vim"
assert_protected 'symlinked Vim profile' env HOME="$isolated" XXH_HOME="$isolated" \
  "$BASH" -eu -c 'source "$1"' prerun "$hook"

printf '%s\n' 'xxh HOME overrides and profile symlinks cannot change account Vim configuration'
