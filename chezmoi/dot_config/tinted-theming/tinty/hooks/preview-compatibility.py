"""Show configured Tinty item compatibility; not generated-file availability."""
import pathlib
import subprocess
import sys


def main():
    try:
        import tomllib

        path = subprocess.check_output(
            ["tinty", "config", "--config-path"],
            text=True, stderr=subprocess.DEVNULL,
        ).strip()
        items = tomllib.loads(pathlib.Path(path).read_text()).get("items", [])
        system = sys.argv[1].split("-", 1)[0]
        print("Configured compatibility (not file availability):")
        for item in items:
            supported = system in item.get("supported-systems", ["base16"])
            print(("  + " if supported else "  - ") + item["name"])
        print()
    except (ImportError, OSError, ValueError, subprocess.SubprocessError, KeyError):
        print("Compatibility unavailable")


if __name__ == "__main__":
    main()
