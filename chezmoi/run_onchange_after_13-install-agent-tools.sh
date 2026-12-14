#!/bin/sh
# Install shared agent tools and skills before agent-specific registration.
set -eu

for tool in uv npm openspec; do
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
if [ ! -f "$HOME/.agents/skills/graphify/SKILL.md" ]; then
  graphify install --platform agents
fi

# Install upstream skills without enabling provider hooks or cloud reporting.
DO_NOT_TRACK=1 npm exec --yes --package=impeccable@4.13.6 -- \
  impeccable install --providers=codex --scope=global --no-hooks --yes
DO_NOT_TRACK=1 npm exec --yes --package=impeccable@4.13.6 -- impeccable telemetry off

# init also creates project files: keep those in a disposable directory, not cwd.
openspec_setup=$(mktemp -d)
trap 'rm -rf "$openspec_setup"' EXIT
OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1 openspec init "$openspec_setup" \
  --scope global --tools oh-my-pi,pi --profile core --no-animation --no-copilot-cloud

# Install only the interview and retrospective skills, not the workflow suite.
DO_NOT_TRACK=1 npm exec --yes --package=skills@latest -- skills add mattpocock/skills \
  -g -a pi -s grill-me grilling retro writing-for-agents -y

DO_NOT_TRACK=1 npm exec --yes --package=unslop-anything@4.0.0 -- \
  unslop-anything --dir "$HOME/.agents/skills"
