#!/usr/bin/env bash
set -eu
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# xxh supplies build flags; the payload is already prepared by chezmoi.
rm -rf -- "$root/build"
mkdir -p -- "$root/build"
cp -R -- "$root/bin" "$root/vim" "$root/build/"
cp -- "$root/prerun.sh" "$root/build/prerun.sh"
