#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
python3 - "$root" <<'PY'
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import tomllib

src = Path(sys.argv[1]) / "chezmoi/dot_config/tinted-theming/tinty"
config = tomllib.loads((src / "config.toml").read_text())
hook = next(item["hook"] for item in config["items"] if item["name"] == "tinted-fzf")

with tempfile.TemporaryDirectory(prefix="tinty-fzf-") as temp:
    root = Path(temp)
    theme = root / "theme.sh"
    config_home = root / "config dir's"
    env = dict(os.environ, XDG_CONFIG_HOME=str(config_home), TINTY_THEME_FILE_PATH=str(theme))
    output = config_home / "tinted-theming/tinty/generated/fzf.opts"

    def apply(colors):
        theme.write_text('export FZF_DEFAULT_OPTS=" --color=' + colors + '"\n')
        subprocess.run(["sh", "-c", hook], env=env, check=True)
        options = output.read_text()
        # Let fzf itself validate the generated color specifications.
        result = subprocess.run(
            ["fzf", "--filter=alpha"], input="alpha\nbeta\n", text=True,
            env=dict(env, FZF_DEFAULT_OPTS_FILE=str(output), FZF_DEFAULT_OPTS=""),
            capture_output=True, check=True,
        )
        assert result.stdout == "alpha\n", result
        return dict(part.split(":", 1) for option in options.split() for part in option.removeprefix("--color=").split(","))

    # Empty colors use fzf's default; valid colors remain unchanged.
    # Exercise comma, whitespace and final-field boundaries, including adjacent empty values.
    colors = apply("bg:#dce0e8,fg:#4c4f69,hl:#df8e1d,header:#6c6f85,border:#,prompt:# --color=pointer:#,spinner:#")
    assert all(colors[role] == "-1" for role in ("border", "prompt", "pointer", "spinner")), colors
    assert colors["header"] == "#6c6f85" and colors["hl"] == "#df8e1d", colors
    assert colors["bg"] == "#dce0e8" and colors["fg"] == "#4c4f69", colors

    # Valid upstream colors and intentional terminal defaults win over the
    # repair, including after switching away from an incomplete theme.
    colors = apply("bg:#282a36,fg:#f8f8f2,hl:#f1fa8c,header:#6272a4,border:#44475a,prompt:#bd93f9,pointer:#ff79c6,spinner:-1")
    assert colors["border"] == "#44475a", colors
    assert colors["prompt"] == "#bd93f9", colors
    assert colors["pointer"] == "#ff79c6", colors
    assert colors["spinner"] == "-1", colors

print("fzf theme regression tests passed")
PY
