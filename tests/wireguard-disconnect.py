#!/usr/bin/env python3
"""Exercise the macOS teardown resolver without sudo, SOPS, or WireGuard."""

import os
import socket
import subprocess
import tempfile
from pathlib import Path

source = Path(__file__).resolve().parents[1] / "chezmoi/dot_hammerspoon/modules/wireguard/wireguard-disconnect.sh"
with tempfile.TemporaryDirectory() as temporary, socket.socket(socket.AF_UNIX) as tunnel:
    root = Path(temporary)
    runtime, config, alternate, bin_dir = (root / name for name in ("run", "cfg", "alt", "bin"))
    for directory in (runtime, config, alternate, bin_dir):
        directory.mkdir(mode=0o700)
    helper = source.read_text().replace('/private/var/run/wireguard', str(runtime))
    helper = helper.replace('/opt/homebrew/etc/wireguard', str(alternate))
    helper = helper.replace('/usr/local/etc/wireguard', str(root / 'unused'))
    helper = helper.replace('/etc/wireguard', str(config))
    helper = helper.replace('/opt/homebrew/bin', str(bin_dir))
    helper = helper.replace('[ "${metadata%%:*}" = 0 ]', f'[ "${{metadata%%:*}}" = {os.getuid()} ]')

    for name, command in {
        "wg": "printf 'utun3 utun8\\n'",
        "wg-quick": "printf '%s\\n' \"$1\" \"$2\"",
    }.items():
        stub = bin_dir / name
        stub.write_text(f"#!/bin/sh\n{command}\n")
        stub.chmod(0o700)

    endpoint = runtime / "utun8.sock"
    tunnel.bind(str(endpoint))
    metadata = endpoint.stat()
    identity = f"{metadata.st_dev}:{metadata.st_ino}:{int(metadata.st_mtime)}"
    mapping = runtime / "example.name"
    profile = config / "example.conf"
    mapping.write_text("utun8\n")
    mapping.chmod(0o600)
    profile.touch(mode=0o600)

    def attempt(interface="utun8", selected=identity):
        return subprocess.run(
            ["/bin/sh", "-c", helper, "sh", interface, selected, str(bin_dir)],
            capture_output=True, text=True,
        )

    result = attempt()
    assert result.returncode == 0 and result.stdout.splitlines() == ["down", str(profile)], result

    def blocked(**kwargs):
        result = attempt(**kwargs)
        assert result.returncode != 0 and not result.stdout, result

    blocked(interface="utun3")
    blocked(interface="utun8; exit 0")
    blocked(selected="0:0:0")
    duplicate = runtime / "duplicate.name"
    duplicate.write_text("utun8\n")
    blocked()
    duplicate.unlink()
    extra_profile = alternate / profile.name
    extra_profile.touch(mode=0o600)
    blocked()
    extra_profile.unlink()
    profile.chmod(0o644)
    blocked()
    profile.unlink()
    blocked()
    profile.symlink_to(mapping)
    blocked()
    profile.unlink()
    profile.touch(mode=0o600)
    os.utime(mapping, (metadata.st_mtime - 4, metadata.st_mtime - 4))
    blocked()

print("WireGuard resolver selects one installed profile or fails closed.")
