#!/usr/bin/env python3
"""Select an installed Harlequin theme without changing connection settings."""

import os
from pathlib import Path
import shutil
import sys
import tempfile


def main():
    config_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    path = Path(os.environ.get("HARLEQUIN_CONFIG_PATH") or config_home / "db/harlequin.toml").expanduser()
    launcher = shutil.which("harlequin")
    # Harlequin and its profiles are optional on a freshly installed machine.
    if not launcher or not path.exists():
        return
    if sys.argv[1:] != ["--runtime"]:
        # Homebrew/uv/pipx console scripts live beside their Python interpreter.
        # Use that environment's Harlequin registry and TOML writer, not global packages.
        python = Path(launcher).resolve().parent / "python"
        if not python.is_file():
            raise RuntimeError("cannot locate Harlequin's Python interpreter")
        os.execv(str(python), [str(python), str(Path(__file__).resolve()), "--runtime"])

    # The deployed harlequin.py would otherwise shadow the installed package.
    sys.path.pop(0)

    import tomlkit
    from harlequin.colors import VALID_THEMES

    slug = os.environ["TINTY_SCHEME_SLUG"]
    variant = os.environ["TINTY_SCHEME_VARIANT"]
    if variant not in ("dark", "light"):
        raise ValueError("Tinty scheme variant must be dark or light")
    theme = slug if slug in VALID_THEMES else "textual-" + variant
    if theme not in VALID_THEMES:
        raise ValueError("Harlequin does not provide the requested default theme")

    # Follow an explicitly configured symlink without replacing the link itself.
    path = path.resolve(strict=True)
    original = path.read_text()
    document = tomlkit.parse(original)
    config = document.get("tool", {}).get("harlequin", {}) if path.name == "pyproject.toml" else document
    profiles = config.get("profiles", {})
    for profile in profiles.values():
        profile["theme"] = theme
    updated = tomlkit.dumps(document)
    if updated == original:
        return

    fd, temporary = tempfile.mkstemp(prefix=".harlequin-theme-", dir=path.parent)
    try:
        # mkstemp creates mode 0600: profiles may contain credentials.
        with os.fdopen(fd, "w") as output:
            output.write(updated)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        # Do not print parser errors: they can contain credential-bearing input.
        print("Tinty Harlequin hook failed (" + type(error).__name__ + ").", file=sys.stderr)
        sys.exit(1)
