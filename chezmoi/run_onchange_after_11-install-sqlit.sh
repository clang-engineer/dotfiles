#!/bin/sh
# Install the Vertica-enabled SQLit trial at a reviewed revision.
# Do not sync connections or start SSH tunnels during chezmoi apply.
set -eu

command -v uv >/dev/null 2>&1 || {
  printf 'uv is required; install packages and retry chezmoi apply\n' >&2
  exit 1
}

uv tool install 'sqlit-tui[postgres,oracle,vertica,ssh] @ git+https://github.com/clang-engineer/sqlit.git@3c145861d5d9b38eab0e4b1488806b30c79a2bf9'
