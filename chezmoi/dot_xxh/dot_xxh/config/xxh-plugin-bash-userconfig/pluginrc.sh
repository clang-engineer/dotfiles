# shellcheck shell=bash
# Sourced by xxh-shell-bash's bashrc in an interactive shell.
set -o emacs
alias vi=vim

if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash)"
fi
if command -v atuin >/dev/null 2>&1; then
  eval "$(atuin init bash)"
fi
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init bash)"
fi
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi
