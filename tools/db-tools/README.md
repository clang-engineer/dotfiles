# DB tools

Three Go binaries share one SOPS + age database catalog. Navi chooses the driver,
group, connection, and database, then inserts an editable native Harlequin
command, or opens a native usql session. No per-connection TOML profiles or
launch wrappers are generated for Harlequin. The separate sqlit-sync command
updates sqlit's native connection index on demand.

## Setup

`chezmoi apply` builds three native Go executables directly into
`~/.local/bin/` on macOS/Linux: db-catalog, db-password, and sqlit-sync. No shell
wrappers or separate libexec copies are required. The build hook replaces only
its previous wrappers or owned binaries and removes owned old libexec copies.
Register the encrypted source directory once if not already configured:

```sh
db-catalog init /path/to/secrets/databases
db-catalog validate
```

The existing `~/.config/db/config.toml` and `connections_dir` remain supported
(with `XDG_CONFIG_HOME` honored). Sources are `*.sops.yaml` grouped catalogs.
Group IDs are globally unique; connection IDs are scoped to a group.

```sh
db-catalog groups postgres
db-catalog ssh-hosts
db-catalog drivers example-bastion  # only drivers mapped to this SSH alias
db-catalog groups postgres example-bastion  # only groups mapped to this SSH alias
db-catalog connections example-group
db-catalog databases example-group/reader
db-catalog port example-group
```

Navi obtains driver-specific groups via the first command. Harlequin's mapped
SSH recipe offers only catalog `ssh_host` aliases, then narrows drivers and groups
to exact matches. A separate manual SSH recipe retains all OpenSSH aliases and
non-H2 groups, including unmapped ones. Direct connections are unchanged. `args` and
`ssh-args` are narrow helpers for native connection arguments and driver-specific
encoding; Navi owns the command and SSH alias option. Database tokens identify
only a selected account's allowed database.

`db-password GROUP/CONNECTION` returns the raw password on stdout; use only in
a quoted command substitution, not on its own in a terminal. Navi uses the
argument mode to preserve empty passwords, special characters, and produce an
invalid CLI option if lookup fails (preventing a passwordless connection attempt).
For example:

```sh
harlequin --adapter postgres 'postgresql://reader@localhost:5432/demo' "$(db-password example-group/reader --option)"
```

Oracle/Vertica use an ODBC argument with an editable password-free prefix
passed to `db-password --odbc-prefix`. No password is included in the editable
line, shell history, or Navi candidates. Runtime process arguments can still
contain credentials. Do not enable shell tracing or print resolved secrets.
Before migration, rotate passwords exposed in prior history and remove those
entries from both Atuin and shell history.

## usql

`brew bundle --file packages/Brewfile` installs [usql](https://github.com/xo/usql)
from its upstream tap. Select **Open a SQL shell with usql** in Navi; it reuses
the same driver, group, connection and database selection. PostgreSQL, Oracle
(SID and service name) and Vertica are supported by this direct connection path.
H2 and SSH forwarding remain Harlequin-only for now. Harlequin is unchanged.

`db-catalog usql GROUP/CONNECTION TOKEN` resolves the selected account at launch
and hands the URL to native usql via `USQL_DSN` (requires usql 0.22.1 or newer).
No password is printed, written to disk or placed in process arguments; the
child process environment briefly holds the DSN. Do not enable shell or driver
tracing. Oracle uses the native usql driver rather than ODBC, so Harlequin-specific
catalog schema behavior is not applied. Vertica parameters must use the native
Go driver names; check TLS and driver options before connecting to production.
Use `usql -c '\drivers'` (or `\drivers` in the shell) to inspect installed drivers.

## sqlit

On macOS/Linux, `chezmoi apply` installs the trial SQLit client through `uv tool`
with PostgreSQL, Oracle, Vertica and SSH extras. The installation hook pins a
reviewed commit of the Vertica provider fork; it does not generate connections
or start a tunnel. The pinned fork binds local forwards to loopback and requires a trusted server
host key in `~/.ssh/known_hosts` or `/etc/ssh/ssh_known_hosts`.
Harlequin remains available. Use a separate configuration directory for the trial.

For a manually installed upstream release without Vertica, use
`uv tool install 'sqlit-tui[postgres,oracle,ssh]'` instead (this replaces the trial
installation if it uses the same uv tool environment).

Close sqlit before syncing. The command reads the same encrypted catalog and
updates `connections.json` in `SQLIT_CONFIG_DIR` or `$XDG_CONFIG_HOME/sqlit`
(default `~/.config/sqlit`). Each supported database has a connection named
`GROUP/CONNECTION/DATABASE` under a folder named after its source file (without
`.sops.yaml`). Only records marked with `source: dotfiles-sops` are replaced or
removed; unmanaged records are preserved, and a name collision stops the sync
without writing. Do not edit generated records in sqlit; change the catalog
and rerun the command.

PostgreSQL and Oracle (SID/service name) are supported. PostgreSQL parameters
are passed to its native driver, except endpoint or credential-source
overrides, which stop sync. H2 is skipped. Vertica is opt-in until the native
Vertica provider is upstream. Use `sqlit-sync --include-vertica` only with a
Vertica-enabled build; keep its generated configuration isolated from a stable
release. Vertica `tlsmode` or `sslmode` is mapped to sqlit's TLS mode; other
Vertica parameters stop sync rather than being silently ignored.

### Native SSH connections

Define an optional `ssh_host` on a group in the existing encrypted catalog:

```yaml
example-group:
  driver: vertica
  host: db.example.invalid
  port: 5433
  ssh_host: example-bastion
  connections:
    reader:
      username: reader
      password: EXAMPLE_ONLY
      databases: [demo]
```

The value is an OpenSSH config alias, not a duplicate host or credential.
With `--include-ssh`, `ssh -G` resolves hostname, port, user and the first existing identity
file. sqlit creates and closes the actual native tunnel at connection time.
Do not enable this option with a sqlit build that leaves the local forwarding
address unspecified: sshtunnel defaults to binding all interfaces. A
loopback-bound build is required. Without `--include-ssh`, supported groups
with an SSH mapping stop sync rather than generating a direct connection.
Groups without `ssh_host` retain direct connections; each mapped group uses
a tunnel instead of direct access. If SSH resolution fails, sync stops without
writing. ProxyJump/ProxyCommand and keyless/password-only SSH configurations
are not generated; use the existing Navi/Harlequin forwarding workflow instead.
TLS settings are not weakened for a tunnel; hostname-verifying modes can fail
when sqlit connects to the local forwarding endpoint, and require testing.
Harlequin and usql behavior is unchanged.

For the installed development build, regenerate the connection index with both
supported options enabled. With mapped SSH groups, the fork opens tunnels only
when a connection is selected. Use the same configuration directory when syncing
and starting SQLit; the default is used in this example.

```sh
sqlit-sync --include-vertica --include-ssh --dry-run
sqlit-sync --include-vertica --include-ssh
sqlit
```

Before connecting, verify unknown SSH host fingerprints through OpenSSH using the
usual trusted host verification procedure. Do not bypass host verification.
The fork's loopback binding and trusted-key handling have mocked regression tests;
actual SSH connections and database TLS behavior still require live verification.

The connection index
contains no catalog passwords: sqlit invokes `db-password GROUP/CONNECTION`
on connection. sqlit strips password-command stdout, so accounts with
surrounding password whitespace are rejected instead of silently altered.
Sync does not modify the system keyring. Do not save generated passwords
manually in sqlit's keyring; sqlit may prefer an existing stored password.
No live DB is contacted during sync; driver installation, TLS, permissions
and Oracle client requirements should be verified before using production DBs.

## SSH

Navi selects an SSH config alias, driver (excluding H2), group, connection, DB,
and an editable local port (default: DB server port). One local forward is
created. PostgreSQL keeps the original hostname for TLS checks and sets
`hostaddr=127.0.0.1`. Multi-host connections are deliberately retired: keep one host in the
encrypted value and alternate hosts in encrypted comments. No primary filter
or automatic primary failover is assumed.

## Drivers

- PostgreSQL: standard Harlequin postgres adapter.
- Oracle: `harlequin-odbc-oracle`, Oracle Instant Client ODBC registered as
  `Oracle`. SID and SERVICE_NAME are preserved; known MICS groups retain their
  schema behavior. Oracle credentials with semicolons/braces/surrounding
  whitespace remain unsupported by this driver path.
- Vertica: `harlequin-odbc-vertica` and vendor ODBC driver registered as `Vertica`.
- H2: `harlequin-h2` with JDBC jar; full JDBC URL belongs in the database value.
  Embedded password options are not allowed; empty passwords are supported.

### macOS: Vertica ODBC connection errors

The native driver is available through the [Rocket Customer Community download
portal](https://my.rocketsoftware.com/RocketCommunity/RCLogin) after login:
**Download → SELECT A PRODUCT: Vertica → macOS ODBC**.

This machine used an Apple Silicon Homebrew unixODBC and a vendor `.pkg`, but
driver locations and installation methods vary by machine. The `.pkg` put
`libverticaodbc.dylib` in `/Library/Vertica/ODBC/lib/` and registered it in
`/etc/odbcinst.ini`. Homebrew unixODBC reads its own driver registry instead;
check the active path and driver name:

```sh
odbcinst -j
odbcinst -q -d
odbcinst -q -d -n Vertica
```

**`Can't open lib 'Vertica' : file not found`** means unixODBC cannot resolve
`DRIVER={Vertica}`. If the library is installed but `odbcinst -q -d` does not
list `[Vertica]`, add this stanza to the active `odbcinst.ini` reported by
`odbcinst -j`, using the *actual* library path on that machine (do not copy
the vendor's `[ODBC Drivers]` section):

```ini
[Vertica]
Driver = /path/to/libverticaodbc.dylib
```

**`('H000', '[H000] [ (50404) (SQLDriverConnect)')`** occurred here after
registration because the vendor's `vertica.ini` targeted iODBC (`UTF-32` and
`libiodbcinst.dylib`), while Harlequin's `pyodbc` used Homebrew unixODBC.
For that combination, create a **machine-local**, untracked `vertica.ini`
in `${XDG_CONFIG_HOME:-$HOME/.config}/db/`, using the installed driver's
messages directory and the *actual* unixODBC installer library path:

```ini
[Driver]
ErrorMessagesPath=/path/to/vertica/messages/
ODBCInstLib=/path/to/libodbcinst.2.dylib
DriverManagerEncoding=UTF-16
```

The managed Bash, Zsh, and Fish configurations export this file as `VERTICAINI` if present;
an existing environment value takes precedence. This Mac's verified paths are
`/Library/Vertica/ODBC/messages/` and
`/opt/homebrew/lib/libodbcinst.2.dylib`. Do not copy them to a different Mac
without checking its installation. `odbcinst -q -d` alone only verifies
registration, not this encoding mismatch; a successful native `harlequin` launch
reaches the Harlequin Data Catalog.

## Migration

The former Harlequin profile generator is superseded. Legacy individual entries are no longer accepted;
convert them to groups before applying. The previous generated
`~/.config/db/harlequin.toml` is no longer automatically selected; do not delete
user-owned files or manually authored profiles. Harlequin uses the native
`~/.harlequin.toml` (or explicit config override), with the Tinty hook updating
the native profile's theme. Existing custom keymap choices should be migrated
to native Harlequin config. `db-tools` never writes connection credentials to TOML.

## Source layout

- `cmd/db-catalog/`: catalog CLI and driver-specific connection/SSH arguments.
- `cmd/db-password/`: password lookup CLI and argument formatting.
- `cmd/sqlit-sync/`: sync the native sqlit connection index on demand.
- `internal/db/`: shared catalog models, SOPS decryption, validation and configuration.
- One Go module builds all three independent executables.

## Tests

```sh
go test ./...
go vet ./...
go build ./cmd/...
```
Tests use synthetic connections and locally generated age fixture keys; install
`sops`, `age-keygen`, and Bash/Zsh/Fish to exercise available shells.
