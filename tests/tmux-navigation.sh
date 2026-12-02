#!/bin/sh
# Requires tmux, Python 3, a C compiler, and the installed vim-tmux-navigator tmux plugin.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
plugin=${TMUX_NAVIGATOR_PLUGIN:-"$HOME/.tmux/plugins/vim-tmux-navigator/vim-tmux-navigator.tmux"}
test -x "$plugin"
tmp=$(mktemp -d /tmp/tmux-navigation.XXXXXX)
socket="$tmp/socket"
trap 'tmux -S "$socket" kill-server 2>/dev/null || :; rm -rf "$tmp"' EXIT
unset TMUX
awk '/^set -g @vim_navigator_/' "$root/chezmoi/dot_tmux.conf.local.tmpl" >"$tmp/tmux.conf"
printf 'set -g default-shell /bin/sh\n' >>"$tmp/tmux.conf"
# Native input receivers exercise the real upstream ps check and terminal input.
# macOS kills relocated platform binaries, so build rather than copy /bin/cat.
${CC:-cc} -x c -o "$tmp/ssh" - <<'C'
#include <stdio.h>
int main(void) {
  int c;
  while ((c = getchar()) != EOF) {
    if (c < 32) printf("^%c", c + 64);
    else putchar(c);
    fflush(stdout);
  }
  return ferror(stdin) ? 1 : 0;
}
C
cp "$tmp/ssh" "$tmp/sshpass"
cp "$tmp/ssh" "$tmp/fzf"
cp "$tmp/ssh" "$tmp/vim"
tmux -S "$socket" -f "$tmp/tmux.conf" new-session -d -s navigation -x 100 -y 30 'sleep 60'
tmux -S "$socket" run-shell "$plugin"
python3 - "$socket" "$tmp" <<'PY'
import os
import pty
import select
import shlex
import subprocess
import sys
import time

socket, directory = sys.argv[1:]


def tmux(*args):
    return subprocess.check_output(["tmux", "-S", socket, *args], text=True).strip()


def wait_for(predicate, message):
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if predicate():
            return
        readable, _, _ = select.select([terminal], [], [], 0.05)
        if readable:
            os.read(terminal, 65536)
    raise AssertionError(message)


middle = tmux("split-window", "-h", "-P", "-F", "#{pane_id}", "sleep 60")
tmux("split-window", "-h", "sleep 60")
tmux("select-layout", "even-horizontal")
tmux("select-pane", "-t", middle)
client, terminal = pty.fork()
if client == 0:
    os.environ["TERM"] = "xterm-256color"
    os.execvp("tmux", ["tmux", "-S", socket, "attach-session", "-t", "navigation"])

try:
    wait_for(lambda: tmux("list-clients") != "", "tmux client did not attach")
    for name in ("ssh", "sshpass", "fzf", "vim"):
        command = "stty raw -echo; exec " + shlex.quote(directory + "/" + name) + " -v"
        tmux("respawn-pane", "-k", "-t", middle, command)
        tmux("select-pane", "-t", middle)
        wait_for(
            lambda: tmux("display-message", "-p", "-t", middle, "#{pane_current_command}") == name,
            name + " terminal consumer did not start",
        )
        if name == "vim":
            os.write(terminal, b"\x08\x0c")
            wait_for(
                lambda: "^H^L" in tmux("capture-pane", "-p", "-t", middle),
                "Ctrl+h/l did not reach local vim",
            )
            assert tmux("display-message", "-p", "#{pane_id}") == middle, "vim lost pane focus"
            print("vim: Ctrl+h/l reaches editor")
        else:
            for key in (b"\x08", b"\x0c"):
                tmux("select-pane", "-t", middle)
                os.write(terminal, key)
                wait_for(
                    lambda: tmux("display-message", "-p", "#{pane_id}") != middle,
                    name + " must permit local pane navigation",
                )
            assert "^H" not in tmux("capture-pane", "-p", "-t", middle), name + " received Ctrl+h"
            assert "^L" not in tmux("capture-pane", "-p", "-t", middle), name + " received Ctrl+l"
            print(name + ": Ctrl+h/l selects local panes")
finally:
    tmux("kill-server")
    os.close(terminal)
    os.waitpid(client, 0)
PY
