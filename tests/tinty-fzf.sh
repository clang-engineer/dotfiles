#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
python3 - "$root" <<'PY'
import os
import shutil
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
    installed = config_home / "tinted-theming/tinty/hooks/fzf/apply.sh"
    installed.parent.mkdir(parents=True)
    shutil.copyfile(src / "hooks/fzf/executable_apply.sh", installed)
    installed.chmod(0o755)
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

    # Missing upstream roles must remain in the selected palette, including
    # a missing final role (without a trailing comma).
    colors = apply("bg:#dce0e8,fg:#4c4f69,hl:#df8e1d,header:#6c6f85,border:#,prompt:#,pointer:#,spinner:#")
    assert colors["border"] == colors["header"] == "#6c6f85", colors
    assert all(colors[role] == colors["hl"] == "#df8e1d" for role in ("prompt", "pointer", "spinner")), colors
    assert all(value.startswith("#") and len(value) == 7 for value in colors.values()), colors

    # Valid upstream colors and intentional terminal defaults win over the
    # repair, including after switching away from an incomplete theme.
    colors = apply("bg:#282a36,fg:#f8f8f2,hl:#f1fa8c,header:#6272a4,border:#44475a,prompt:#bd93f9,pointer:#ff79c6,spinner:-1")
    assert colors["border"] == "#44475a", colors
    assert colors["prompt"] == "#bd93f9", colors
    assert colors["pointer"] == "#ff79c6", colors
    assert colors["spinner"] == "-1", colors

print("fzf theme regression tests passed")
PY
