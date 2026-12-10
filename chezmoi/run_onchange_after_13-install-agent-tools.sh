#!/bin/sh
# Install local Graphify and official integrations for the optional OMP runtime.
set -eu

for tool in uv rtk jq; do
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
  omp plugin install @upstash/context7-pi@0.2.0

  # Marketplace add/install reject existing entries rather than acting as upserts.
  marketplace_present=false
  if [ -f "$HOME/.omp/marketplaces.json" ]; then
    marketplace_present=$(jq 'any(.marketplaces[]; .name == "ponytail")' "$HOME/.omp/marketplaces.json")
  fi
  if [ "$marketplace_present" != true ]; then
    omp plugin marketplace add DietrichGebert/ponytail
  fi
  plugins=$(omp plugin list --json)
  ponytail_installed=$(printf '%s\n' "$plugins" | jq 'any(.marketplace[]; .id == "ponytail@ponytail")')
  if [ "$ponytail_installed" != true ]; then
    omp plugin install ponytail@ponytail
  fi
else
  printf 'OMP is not installed; skipped its RTK, Graphify, Context7 and Ponytail integrations\n'
fi
