#!/usr/bin/env bash
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config"
mkdir -p "$XDG_CONFIG_HOME/db/connections" "$tmp/bin"
(cd "$repo/tools/db-tools" && go build -o "$tmp/bin/" ./cmd/...)
export PATH="$tmp/bin:$PATH"
age-keygen -o "$tmp/key" >/dev/null 2>&1
export SOPS_AGE_KEY_FILE="$tmp/key"
cat <<'YAML' | sops encrypt --age "$(age-keygen -y "$tmp/key")" --input-type yaml --output-type yaml /dev/stdin >"$XDG_CONFIG_HOME/db/connections/test.sops.yaml"
fixture:
  driver: postgres
  host: db.invalid
  port: 5432
  ssh_host: jump
  connections:
    reader:
      username: reader
      password: fixture-pass
      databases: [test]
unmapped:
  driver: postgres
  host: other-db.invalid
  port: 5432
  connections:
    reader:
      username: reader
      password: manual-fixture-pass
      databases: [test]
YAML
token=$(db-catalog databases fixture/reader | cut -f1)
export db_type=postgres server=fixture connection=reader database_token="$token"
# Select the single remaining argument candidate non-interactively.
export FZF_DEFAULT_OPTS='--filter=""'
cheats="$repo/chezmoi/dot_config/navi/exact_cheats"
navi --path "$cheats" --print --best-match --query 'Connect to a database (driver' >"$tmp/direct"
# shellcheck disable=SC2016 # The substitution must remain literal in the generated command.
grep -F '$(db-password' "$tmp/direct"
if grep -Fq 'fixture-pass' "$tmp/direct"; then exit 1; fi

test "$(db-catalog ssh-hosts)" = jump
test "$(db-catalog drivers jump)" = postgres
test "$(db-catalog groups postgres jump)" = fixture
test -z "$(db-catalog groups postgres other-jump)"
export ssh_host=jump ssh_db_type=postgres ssh_server=fixture ssh_connection=reader ssh_database="$token" forward_port=15432
navi --path "$cheats" --print --best-match --query 'Connect to a mapped database via SSH' >"$tmp/ssh"
grep -F -- '--ssh-host jump --ssh-forward' "$tmp/ssh"
grep -F '127.0.0.1:15432:db.invalid:5432' "$tmp/ssh"
if grep -Fq 'fixture-pass' "$tmp/ssh"; then exit 1; fi
# Only the mapped driver, group, account and database should remain as candidates.
unset ssh_db_type ssh_server ssh_connection ssh_database
navi --path "$cheats" --print --best-match --query 'Connect to a mapped database via SSH' >"$tmp/ssh-filtered"
grep -F -- '--ssh-host jump --ssh-forward' "$tmp/ssh-filtered"
if grep -Fq 'fixture-pass' "$tmp/ssh-filtered"; then exit 1; fi

export manual_ssh_host=jump manual_ssh_db_type=postgres manual_ssh_server=unmapped manual_ssh_connection=reader manual_ssh_database="$token" manual_forward_port=15432
navi --path "$cheats" --print --best-match --query 'manual' >"$tmp/manual-ssh"
grep -F -- '--ssh-host jump --ssh-forward' "$tmp/manual-ssh"
grep -F '127.0.0.1:15432:other-db.invalid:5432' "$tmp/manual-ssh"
if grep -Fq 'manual-fixture-pass' "$tmp/manual-ssh"; then exit 1; fi

export usql_driver=postgres usql_server=fixture usql_connection=reader usql_database="$token"
navi --path "$cheats" --print --best-match --query 'Open a SQL shell with usql' >"$tmp/usql"
grep -F "db-catalog usql fixture/reader $token" "$tmp/usql"
! grep -F 'fixture-pass' "$tmp/usql"
