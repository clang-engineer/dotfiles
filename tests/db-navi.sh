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
  connections:
    reader:
      username: reader
      password: fixture-pass
      databases: [test]
YAML
token=$(db-catalog databases fixture/reader | cut -f1)
export db_type=postgres server=fixture connection=reader database_token="$token"
# Select the single remaining argument candidate non-interactively.
export FZF_DEFAULT_OPTS='--filter=""'
cheats="$repo/chezmoi/dot_config/navi/exact_cheats"
navi --path "$cheats" --print --best-match --query 'Connect to a database (driver' >"$tmp/direct"
grep -F '$(db-password' "$tmp/direct"
! grep -F 'fixture-pass' "$tmp/direct"

export ssh_host=jump ssh_db_type=postgres ssh_server=fixture ssh_connection=reader ssh_database="$token" forward_port=15432
navi --path "$cheats" --print --best-match --query 'Connect to a database via SSH' >"$tmp/ssh"
grep -F -- '--ssh-host jump --ssh-forward' "$tmp/ssh"
grep -F '127.0.0.1:15432:db.invalid:5432' "$tmp/ssh"
! grep -F 'fixture-pass' "$tmp/ssh"

export usql_driver=postgres usql_server=fixture usql_connection=reader usql_database="$token"
navi --path "$cheats" --print --best-match --query 'Open a SQL shell with usql' >"$tmp/usql"
grep -F "db-catalog usql fixture/reader $token" "$tmp/usql"
! grep -F 'fixture-pass' "$tmp/usql"
