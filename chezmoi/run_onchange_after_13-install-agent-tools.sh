#!/bin/sh
# Install shared agent tools and register Pi/OMP integrations.
set -eu

for tool in uv npm openspec rtk pi jq; do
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
if [ ! -f "$HOME/.pi/agent/skills/graphify/SKILL.md" ]; then
  graphify install --platform pi
fi

# Install upstream skills without enabling provider hooks or cloud reporting.
DO_NOT_TRACK=1 npm exec --yes --package=impeccable@4.13.6 -- \
  impeccable install --providers=pi --scope=global --no-hooks --yes
DO_NOT_TRACK=1 npm exec --yes --package=impeccable@4.13.6 -- impeccable telemetry off

# init also creates project files: keep those in a disposable directory, not cwd.
openspec_setup=$(mktemp -d)
trap 'rm -rf "$openspec_setup"' EXIT
OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1 openspec init "$openspec_setup" \
  --scope global --tools oh-my-pi,pi --profile core --no-animation --no-copilot-cloud

# Install only the interview and retrospective skills, not the workflow suite.
DO_NOT_TRACK=1 npm exec --yes --package=skills@latest -- skills add mattpocock/skills \
  -g -a pi -s grill-me grilling retro writing-for-agents -y

# Pi: Graphify guard, RTK command rewrite, Context7 docs.
graphify pi guard install
rtk init --agent pi --global --no-patch
pi install npm:@upstash/context7-pi@0.2.0

# OMP: RTK command rewrite, Graphify guard, Context7 docs, Ponytail.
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
