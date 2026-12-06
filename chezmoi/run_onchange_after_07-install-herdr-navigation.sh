#!/bin/sh
# Install the pinned Herdr half of the Vim/Neovim navigation integration.
set -eu

command -v herdr >/dev/null 2>&1 || {
  printf 'herdr is required; install packages and retry chezmoi apply\n' >&2
  exit 1
}

herdr plugin install paulbkim-dev/vim-herdr-navigation \
  --ref 7873100eb47212269005c693effb2a844986b30f --yes
