#!/bin/sh
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
src="$repo/chezmoi"
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/source/private_dot_pi/agent" \
  "$fixture/source/private_dot_omp/private_agent/rules" "$fixture/home/.omp/agent"
cp "$src/private_dot_pi/agent/settings.json" "$fixture/source/private_dot_pi/agent/"
cp "$src/private_dot_omp/private_agent/modify_private_config.yml" "$fixture/source/private_dot_omp/private_agent/"
cp "$src/private_dot_omp/private_agent/rules/agent-workflows.md" "$fixture/source/private_dot_omp/private_agent/rules/"
cp "$src/.chezmoiignore.tmpl" "$src/run_onchange_after_13-install-agent-tools.sh" "$fixture/source/"
printf 'customSetting: retained\n' >"$fixture/home/.omp/agent/config.yml"
: >"$fixture/config.toml"
cm() {
  chezmoi --source "$fixture/source" --destination "$fixture/home" \
    --config "$fixture/config.toml" --persistent-state "$fixture/state.boltdb" \
    --cache "$fixture/cache" --no-tty "$@"
}
cm apply --exclude=scripts,externals
python3 -m json.tool "$fixture/home/.pi/agent/settings.json" >/dev/null
grep -qx 'defaultThinkingLevel: auto' "$fixture/home/.omp/agent/config.yml"
grep -qx 'customSetting: retained' "$fixture/home/.omp/agent/config.yml"
test -f "$fixture/home/.omp/agent/rules/agent-workflows.md"
cm status | grep -q '13-install-agent-tools.sh'
if cm --override-data '{"chezmoi":{"os":"windows"}}' status | grep -q '13-install-agent-tools.sh'; then
  echo 'Windows must not run the Unix agent installer' >&2
  exit 1
fi
printf '%s\n' 'Agent configuration placement, parsing, and platform gating passed'
