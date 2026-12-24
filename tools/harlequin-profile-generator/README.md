# harlequin-profile-generator

A Go configuration generator that reads an encrypted database connection catalog.
Connection groups are selected through navi; only legacy individual connections
generate native Harlequin profiles. It does not save launch choices, launch
database clients, or generate Rainfrog/Neovim configuration.

## Setup

The managed generator supports macOS/Linux only. Windows excludes its build hook
and shell wrapper.

`chezmoi apply` builds `~/.local/libexec/harlequin-profile-generator` and installs the
`harlequin-profile-generator` wrapper. For a manual build, run
`go build -o ~/.local/libexec/harlequin-profile-generator .` from this directory.

When upgrading from `harlequin-config`, run `chezmoi apply` to install the renamed
wrapper and binary. The build hook removes the former managed wrapper and binary
only when they still match this repository's versions; user replacements are left
untouched. Update any personal scripts that invoke the old command.

By default, put project-scoped SOPS YAML files in `~/.config/db/connections/`.
Install `sops` and make the matching age private key available before registering or
generating profiles. For an existing catalog elsewhere, register it once:

```sh
harlequin-profile-generator init --source /path/to/connections
```

This validates the catalog and saves its absolute path in
`~/.config/db/config.toml`, preserving unrelated settings and removing obsolete
`tool` and `connection` settings. It does not copy or modify the original catalog.
All `~/.config` paths below honor `XDG_CONFIG_HOME`. Generation ignores obsolete
launch settings and never persists a last choice.

```sh
harlequin-profile-generator           # validate catalog and remove obsolete native profiles
harlequin-profile-generator init zsh  # print generator shell completion
```

Help and completion do not regenerate files or connect to a database.
The former `db` executable, `sync`, `--select`, previews, and default/launch
commands are not supported. Select a grouped connection through navi's
server → connection → database picker instead.

To configure Harlequin keymaps, set `harlequin_keymaps = "vscode"` or
`harlequin_keymaps = ["vscode", "vim"]` in `~/.config/db/config.toml`.
The generator writes the nonempty, trimmed names to each Harlequin profile's
native `keymap_name` list, preserving order. When omitted, Harlequin uses its
native default. The former `DB_HARLEQUIN_KEYMAPS` environment override is not used.

## Catalog

Each `<project>.sops.yaml` file is one project; connection IDs must be unique
across files. Project and connection IDs use lowercase letters, digits, and
hyphens. Legacy individual connections become Harlequin profiles, but the private
catalogs now use connection groups and generate no native connection profiles. SOPS
encrypts connection values, not the YAML keys or filenames; any generated
legacy Harlequin TOML is plaintext.

A group shares connection settings while each connection pairs its username and
password with the databases it can use. Groups are selected interactively;
they do not generate native profiles:

```yaml
# connections/local.sops.yaml (shown decrypted; fictional values only)
local-server:
  driver: postgres
  host: localhost
  port: 5432
  params:
    sslmode: disable
  connections:
    reader:
      username: example_reader
      password: example-password
      databases: [example, reports]
    writer:
      username: example_writer
      password: another-password
      databases: [example]
```

Group and connection IDs are unencrypted YAML keys: use neutral aliases, not real
usernames. Database, username, and password are encrypted values. To insert a
command through navi, choose the host group, then connection, then one of that
connection's databases. The inserted Harlequin command includes the literal
password; it is visible in terminal scrollback and may enter shell history
after execution and process arguments. Use care when inserting or executing it;
the former `harlequin -P` catalog IDs disappear after group migration.

For PostgreSQL, Oracle, and Vertica, the separate navi entry **Insert a database
connection command via SSH** selects an SSH config alias, host group, connection,
and database, then offers that group's SOPS port as the local forwarding default.
Enter accepts the suggested port; type a different free port and press Tab to use it.
Harlequin manages the tunnel using `--ssh-host` and `--ssh-forward`; the database
host must be reachable from that SSH host.
PostgreSQL retains the original hostname for TLS checks. For a PostgreSQL group
with multiple hosts, it opens one forward per host on consecutive local ports
starting at the selected port and keeps `target_session_attrs=primary` so a new
connection can select the current primary. These local ports must be free; an
existing session does not move automatically when the primary changes. This entry
also inserts the existing literal password.

H2 groups use a full JDBC URL as each connection's database value and may use
an empty password:

```yaml
# connections/local.sops.yaml (shown decrypted; fictional values only)
local-h2:
  driver: h2
  connections:
    reader:
      username: example_reader
      password: ""
      databases: ["jdbc:h2:mem:example;DB_CLOSE_DELAY=-1"]
```

Edit an encrypted source with `sops connections/local.sops.yaml`; do not save
decrypted copies in the repository. Supported drivers: `postgres`, `vertica`,
`h2`, and `oracle`. Put H2 parameters in the JDBC URL. Harlequin needs the corresponding
installed adapter.

If an age private key is tracked alongside the encrypted catalogs, repository
readers can decrypt them. The private companion intentionally tracks its key;
there SOPS removes plaintext source files but does not restrict repository readers.

Oracle groups use `driver: oracle`, a host and port, and a connection `databases`
entry prefixed with `sid:` or `service:` (for example, `sid:TEST` or
`service:orclpdb`). The generator selects Harlequin's generic `odbc` adapter and
builds an Oracle Net descriptor, preserving SID versus SERVICE_NAME. Install
Oracle Instant Client ODBC for your OS and register its unixODBC driver under
`Oracle` (`odbcinst -q -d`); this is not the JDBC driver. On macOS ARM64,
`./install-oracle-odbc.sh` installs the pinned official Basic/ODBC packages
locally and registers the driver. Without that native driver, the generated
command cannot connect. Oracle ODBC receives unbraced `UID`/`PWD` values:
this driver's braced values caused ORA-01017 even with valid credentials.
Oracle usernames/passwords containing `;`, braces, or surrounding whitespace
are rejected during catalog validation rather than inserted incorrectly; use a
compatible credential or a different client for those values. As with other
grouped connections, the command includes the password in shell/process arguments.

Vertica connections use the `harlequin-odbc-vertica` plug-in (`odbc-vertica`),
which fixes Vertica catalog metadata that the generic `odbc` adapter cannot
retrieve. Install it into Harlequin's Python environment. Separately, install
the native Vertica ODBC driver and register it with unixODBC as `Vertica`.
DataGrip's JDBC driver and `vsql` do not replace this ODBC driver.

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

## Use Harlequin directly

Select a group, connection, and database with navi to insert a shell-quoted
Harlequin command. Run `harlequin-profile-generator` after editing encrypted
sources to regenerate configuration. The managed Bash, Zsh, and Fish
configurations point `HARLEQUIN_CONFIG_PATH` at the generated Harlequin file
when it exists, preserving an already-set value. Existing native Harlequin
configs are not automatically overwritten or linked.

Only legacy individual connections generate native profiles in
`~/.config/db/harlequin.toml`. Regeneration removes their `-P` IDs when those
connections migrate to groups; do not rely on the old profile commands or
completions after migration. Legacy profile themes remain preserved by ID
while those profiles exist; removed profiles are not retained for their themes.

### Select a host-group connection

The read-only generator commands `--list-groups`, `--list-connections GROUP`,
and `--list-databases GROUP CONNECTION` supply navi's fzf choices. The database
list uses a stable opaque selection token; it never passes the database or
password as an intermediate shell argument. `--render-command GROUP CONNECTION TOKEN`
validates the selection and emits the complete, shell-quoted Harlequin
command for insertion, not execution. These commands decrypt the registered
SOPS catalog without writing it to disk. When a legacy entry migrates to a
group, its native `-P` profile ID disappears. To roll back a private catalog
migration, restore the previous encrypted source
and regenerate the profiles.

Run `harlequin-profile-generator` after changing the encrypted catalog. Its generated
file remains private (0600) and contains no connection profiles when the catalog
has groups only. Full-catalog decryption and validation complete before writing;
a failed update leaves previous output untouched. An existing symlink at
`harlequin.toml` is replaced without modifying its former target.

## Migration from generate.py

Register the directory containing your encrypted project YAML files, then run
`harlequin-profile-generator`. The private companion keeps these in
`databases/*.sops.yaml`; its `setup.sh` registers that directory. Plaintext
`*.toml` files are no longer read as catalog sources. If migrating a tracked
plaintext catalog, stop tracking it only after validating the encrypted replacement;
the old content remains in Git history unless handled separately.

`index.toml` and Python/StyLua are no longer required by this generator. Connection
`label` and `tools` fields can be removed; any remaining values are ignored, so
former Rainfrog-only or Neovim-only individual connections require migration into
named connection groups to appear in navi.

Generation retires regular `rainfrog_config.toml` and `nvim/*.lua` files under
`~/.config/db/` only when the first line is exactly the appropriate comment:
`# Generated by harlequin-profile-generator. Do not edit.`,
`# Generated by harlequin-config. Do not edit.`, or
`# Generated by db sync. Do not edit.` for TOML, with `--` instead of `#` for Lua.
The marker must end with a newline. Manual files, file symlinks (including dangling
ones), directory symlinks, and their targets are preserved. No Rainfrog or Neovim
configuration is generated; maintain any configurations still needed for those
clients separately.

Update direct-client and Neovim integrations that still reference the old
`databases/generated/` tree. The private companion's bootstrap no longer links
Neovim connection lists or depends on Python or `databases/generated/`. Other
installations must likewise update old bootstrap scripts before removing their
previous generator and generated files.

## Code layout

```text
main.go                 # executable entry point: exit status and error reporting
internal/
  app/                 # generator CLI, config, Harlequin rendering, output writes
  catalog/             # encrypted YAML source validation, connection model, URL encoding
  storage/             # TOML serialization and private atomic file writes
```

Dependencies flow from `main.go` → `app` → `catalog` / `storage`.
Neither catalog nor storage depends on app or on each other. Only `app.Run` is
exposed by the application package. App is intentionally grouped into a few files
(`app.go`, `client.go`, `config.go`, `sync.go`) instead of one file per helper.
Catalog and storage have their own public-API tests, while app tests cover
integration, generation, configuration, and native profile completion behavior.

Catalog maps are passed explicitly; no global mutable connection state is used.
The chezmoi build hook recursively hashes every Go file, including new packages.

## Verification

```sh
go test ./...
go vet ./...
go build ./...
```
