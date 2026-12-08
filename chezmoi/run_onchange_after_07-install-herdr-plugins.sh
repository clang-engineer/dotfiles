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
if herdr plugin list --plugin local.equalize-splits --json |
  jq -e '.result.plugins | length > 0' >/dev/null; then
  herdr plugin uninstall local.equalize-splits
fi
herdr plugin link "$HOME/.config/herdr/tmux-equalize"
