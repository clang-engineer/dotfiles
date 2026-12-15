#!/bin/sh
# Install pinned Herdr plugins after the Homebrew step.
set -eu

command -v herdr >/dev/null 2>&1 || {
  printf 'herdr is required; install packages and retry chezmoi apply\n' >&2
  exit 1
}

herdr plugin install paulbkim-dev/vim-herdr-navigation \
  --ref 7873100eb47212269005c693effb2a844986b30f --yes
herdr plugin install ntindle/herdr-resurrect \
  --ref dab5bed632ccb28b480ae1bd601b4f60a41f66f1 --yes
herdr plugin install rmarganti/herdr-pluck \
  --ref b6cc132320bd07277347c4b7bd5d88472ddfd542 --yes
herdr plugin install clang-engineer/herdr-spread-panes \
  --ref c26de7f9533d387c329a47dff89fc14dcef5ac9e --yes
mise install rust@stable
mise exec rust@stable -- herdr plugin install qq88976321/herdr-copy-search \
  --ref 51bba7022ad59c18b1387bd7d78be8abacb34c7d --yes
for obsolete in local.equalize-splits local.tmux-equalize; do
  if herdr plugin list --plugin "$obsolete" --json |
    jq -e '.result.plugins | length > 0' >/dev/null; then
    herdr plugin uninstall "$obsolete"
  fi
done
