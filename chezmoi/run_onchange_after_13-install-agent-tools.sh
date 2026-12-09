#!/bin/sh
# Install local Graphify and hook into OMP when its optional runtime is present.
set -eu

for tool in uv rtk; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf '%s is required; install packages and retry chezmoi apply\n' "$tool" >&2
    exit 1
  }
done

uv tool install 'graphifyy==0.9.129'
command -v graphify >/dev/null 2>&1 || {
  printf 'graphify is not on PATH; add uv tool binaries and retry chezmoi apply\n' >&2
  exit 1
}

graphify install --platform pi
if command -v omp >/dev/null 2>&1; then
  rtk init --agent omp --global --no-patch
  omp plugin install "$(graphify pi guard path)"
else
  printf 'OMP is not installed; skipped its RTK and Graphify integrations\n'
fi
