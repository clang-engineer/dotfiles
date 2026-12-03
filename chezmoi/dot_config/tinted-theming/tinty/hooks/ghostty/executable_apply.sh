#!/bin/sh
set -eu
"${XDG_CONFIG_HOME:-$HOME/.config}/tinted-theming/tinty/hooks/install-theme.sh" copy "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/themes/tinted-theming" || exit 1
# Ghostty reloads its live surfaces on SIGUSR2 (official Tinted integration).
if pgrep -u "$(id -u)" -x ghostty >/dev/null; then
    pkill -USR2 -u "$(id -u)" -x ghostty
fi
