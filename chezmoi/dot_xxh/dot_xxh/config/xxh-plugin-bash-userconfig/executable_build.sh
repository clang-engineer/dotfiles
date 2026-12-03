#!/usr/bin/env bash
set -eu
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p -- "$root/build"
cp -- "$root/pluginrc.sh" "$root/build/pluginrc.sh"
