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
  "$src/run_onchange_after_14-register-agent-integrations.sh.tmpl" "$fixture/source/"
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
registration=$(cm execute-template --file "$fixture/source/run_onchange_after_14-register-agent-integrations.sh.tmpl")
printf '%s\n' "$registration" | sh -n
printf '# updated\n' >>"$fixture/source/run_onchange_after_13-install-agent-tools.sh"
test "$registration" != "$(cm execute-template --file "$fixture/source/run_onchange_after_14-register-agent-integrations.sh.tmpl")"
cm status | grep -q '13-install-agent-tools.sh'
cm status | grep -q '14-register-agent-integrations.sh'
if cm --override-data '{"chezmoi":{"os":"windows"}}' status |
  grep -Eq '13-install-agent-tools.sh|14-register-agent-integrations.sh'; then
  echo 'Windows must not run the Unix agent installers' >&2
  exit 1
fi

printf '%s\n' "$registration" >"$fixture/registration.sh"
mkdir "$fixture/bin"
cat >"$fixture/bin/agent-stub" <<'EOF'
#!/bin/sh
printf '%s %s\n' "${0##*/}" "$*" >>"$calls"
case "${0##*/}:$*" in
  'graphify:pi guard path') printf '/tmp/graphify-guard\n' ;;
  'omp:plugin list --json') printf '{"marketplace":[]}\n' ;;
esac
EOF
chmod +x "$fixture/bin/agent-stub"
for tool in graphify rtk pi omp; do
  ln -s agent-stub "$fixture/bin/$tool"
done
calls="$fixture/calls" PATH="$fixture/bin:$PATH" HOME="$fixture/home" sh "$fixture/registration.sh"
cat >"$fixture/expected" <<'EOF'
graphify pi guard install
graphify pi guard path
omp plugin install /tmp/graphify-guard
rtk init --agent pi --global --no-patch
rtk init --agent omp --global --no-patch
pi install npm:@upstash/context7-pi@0.2.0
omp plugin install @upstash/context7-pi@0.2.0
pi install git:github.com/DietrichGebert/ponytail
omp plugin marketplace add DietrichGebert/ponytail
omp plugin list --json
omp plugin install ponytail@ponytail
EOF
diff -u "$fixture/expected" "$fixture/calls"

rm "$fixture/bin/omp"
: >"$fixture/calls"
calls="$fixture/calls" PATH="$fixture/bin" HOME="$fixture/home" /bin/sh "$fixture/registration.sh"
cat >"$fixture/expected" <<'EOF'
graphify pi guard install
rtk init --agent pi --global --no-patch
pi install npm:@upstash/context7-pi@0.2.0
pi install git:github.com/DietrichGebert/ponytail
EOF
diff -u "$fixture/expected" "$fixture/calls"
printf '%s\n' 'Agent configuration placement and platform gating passed'
