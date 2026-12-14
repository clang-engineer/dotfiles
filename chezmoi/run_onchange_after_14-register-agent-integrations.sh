#!/bin/sh
# Register native agent hooks and plugins after installing their tools.
set -eu

for tool in graphify rtk pi jq; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf '%s is required; install packages and retry chezmoi apply\n' "$tool" >&2
    exit 1
  }
done

graphify pi guard install
rtk init --agent pi --global --no-patch
pi install npm:@upstash/context7-pi@0.2.0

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
