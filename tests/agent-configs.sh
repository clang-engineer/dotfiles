#!/bin/sh
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
src="$repo/chezmoi"
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/source/private_dot_omp/private_agent/rules" "$fixture/home/.omp/agent"
cp "$src/private_dot_omp/private_agent/modify_private_config.yml" "$fixture/source/private_dot_omp/private_agent/"
cp "$src/private_dot_omp/private_agent/rules/agent-workflows.md" "$fixture/source/private_dot_omp/private_agent/rules/"
cp "$src/.chezmoiignore.tmpl" "$src/run_onchange_after_13-install-agent-tools.sh" \
  "$src/run_onchange_after_14-register-pi.sh.tmpl" "$src/run_onchange_after_15-register-omp.sh.tmpl" \
  "$fixture/source/"
printf 'customSetting: retained\n' >"$fixture/home/.omp/agent/config.yml"
: >"$fixture/config.toml"
cm() {
  chezmoi --source "$fixture/source" --destination "$fixture/home" \
    --config "$fixture/config.toml" --persistent-state "$fixture/state.boltdb" \
    --cache "$fixture/cache" --no-tty "$@"
}
cm apply --exclude=scripts,externals
test ! -e "$fixture/home/.pi/agent/settings.json"
grep -qx 'defaultThinkingLevel: auto' "$fixture/home/.omp/agent/config.yml"
grep -qx 'customSetting: retained' "$fixture/home/.omp/agent/config.yml"
test -f "$fixture/home/.omp/agent/rules/agent-workflows.md"
pi_before=$(cm execute-template --file "$fixture/source/run_onchange_after_14-register-pi.sh.tmpl")
omp_before=$(cm execute-template --file "$fixture/source/run_onchange_after_15-register-omp.sh.tmpl")
printf '%s\n' "$pi_before" | sh -n
printf '%s\n' "$omp_before" | sh -n
printf '# updated\n' >>"$fixture/source/run_onchange_after_13-install-agent-tools.sh"
test "$pi_before" != "$(cm execute-template --file "$fixture/source/run_onchange_after_14-register-pi.sh.tmpl")"
test "$omp_before" != "$(cm execute-template --file "$fixture/source/run_onchange_after_15-register-omp.sh.tmpl")"
cm status | grep -q '13-install-agent-tools.sh'
cm status | grep -q '14-register-pi.sh'
cm status | grep -q '15-register-omp.sh'
if cm --override-data '{"chezmoi":{"os":"windows"}}' status |
  grep -Eq '13-install-agent-tools.sh|14-register-pi.sh|15-register-omp.sh'; then
  echo 'Windows must not run the Unix agent installers' >&2
  exit 1
fi
printf '%s\n' 'Agent configuration placement and platform gating passed'
