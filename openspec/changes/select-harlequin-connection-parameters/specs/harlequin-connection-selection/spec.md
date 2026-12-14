# Spec Delta

## Purpose

Lets users define connection settings once per encrypted host group while each named connection owns its paired credentials and permitted databases, then select a valid combination for an editable Harlequin command.

## ADDED Requirements

### Requirement: Connection-owned databases in host groups
The migrated encrypted catalogs SHALL contain only groups with a `connections` mapping. PostgreSQL and Vertica groups SHALL share driver, host, port and optional connection options. Each named connection SHALL pair a username and possibly empty password with a nonempty list of its permitted databases. The reader MAY accept individual entries for rollback, but active catalogs SHALL not contain any.

#### Scenario: Shared host with distinct connection permissions
- **WHEN** two named connections use the same host but list different databases
- **THEN** the host settings appear only once and each connection retains only its own credentials and permitted database choices

#### Scenario: Whole-catalog conversion
- **WHEN** every encrypted project catalog is migrated
- **THEN** every original connection remains selectable through a group/connection/database combination without duplicating shared network settings or leaking credentials in candidate lists

#### Scenario: Invalid host group
- **WHEN** a network group has a missing host, any group has no connections, a named connection lacks a username or has an empty or duplicate database list, an H2 database is not a valid JDBC H2 URL, or the group has an unsupported driver
- **THEN** validation fails without replacing a previously generated profile file or revealing credential values in the error

### Requirement: H2 groups without network fields
An H2 group SHALL have no host, port or params. Its named connection's databases SHALL be full JDBC H2 URLs; its password MAY be empty.

#### Scenario: H2 without a network host or password
- **WHEN** an H2 connection has a username, an empty password, and one or more full JDBC URLs
- **THEN** its JDBC URLs are selectable as databases and the inserted Harlequin command passes the intended username and empty password without inventing a host or port

#### Scenario: Invalid H2 URL
- **WHEN** an H2 database value is not a full `jdbc:h2:` URL
- **THEN** validation fails without exposing credential values or replacing generated output

### Requirement: Connection-scoped candidates
The generator SHALL offer read-only host group, connection alias, and connection-specific database choices. The password SHALL be resolved from the selected connection only when rendering the final command, not offered as a separate candidate.

#### Scenario: Connection determines databases
- **WHEN** the user selects a group and a named connection
- **THEN** the only database candidates are those listed under that connection in that group

#### Scenario: Invalid or stale selection
- **WHEN** the selected connection is absent from the group or the selected database is absent from that connection
- **THEN** no connection command is offered

#### Scenario: Unavailable catalog
- **WHEN** decryption or validation fails while listing candidates
- **THEN** selection fails without writing profiles or printing decrypted values in the error

### Requirement: Interactive command insertion
The navi recipe SHALL select group, connection, and database through fzf for every migrated catalog entry, then insert but not execute a Harlequin command containing the selected credentials. The obsolete profile and SSH-profile recipes SHALL be removed after migrating repository callers; regeneration SHALL remain available.

#### Scenario: Selected network group
- **WHEN** the user finishes selecting a PostgreSQL or Vertica host group, named connection, and that connection's database
- **THEN** the shell receives an unexecuted Harlequin command targeting that host and database with the selected username and password

#### Scenario: Quoting and encoding
- **WHEN** a selected value contains whitespace, quotes, shell metacharacters, or URL-reserved characters
- **THEN** executing the inserted command passes the intended literal values to Harlequin without running injected syntax

#### Scenario: Cancellation
- **WHEN** the user cancels any selection
- **THEN** no new connection command is inserted or run

#### Scenario: One candidate at a selection step
- **WHEN** a server, connection, or database step has exactly one valid candidate
- **THEN** that step selects it without another Enter, while multiple candidates still require a choice and the final command remains unexecuted

#### Scenario: Removed native profile
- **WHEN** all individual entries are replaced by groups
- **THEN** no stale native profile ID is offered, and documentation warns that previous `-P` and SSH-profile commands must use the new selection path

### Requirement: Single connection-mapping convention
After migration the encrypted catalog SHALL use `connections`, not `accounts`; the generator and navi SHALL use `--list-connections` and a connection variable, without retaining a second public name for the same choice.

#### Scenario: Existing encrypted group
- **WHEN** a group with named credentials and allowed databases is migrated from `accounts` to `connections`
- **THEN** the same group, alias, username, password and database choices produce the same final Harlequin command

#### Scenario: Stale group field
- **WHEN** a catalog still has `accounts` instead of `connections`
- **THEN** candidate selection fails without replacing generated output or disclosing credential values

### Requirement: Explicit credential exposure and migration
The workflow SHALL document that an inserted literal password is visible in the terminal, may enter shell history, and appears in process arguments. Connection aliases SHALL not require actual usernames or passwords in unencrypted YAML keys.

#### Scenario: Private catalog values
- **WHEN** a host-group catalog is encrypted with SOPS
- **THEN** real usernames and passwords remain YAML values, not key names in the public plan or secret catalog

#### Scenario: Replacing every legacy connection
- **WHEN** all legacy entries are removed from the encrypted project files
- **THEN** previous native profile IDs are no longer generated, repository callers and guidance no longer depend on them, and encrypted rollback copies remain available until local selection is verified
