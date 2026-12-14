# Spec Delta

## Purpose

Lets users define connection settings once per encrypted host group while each account owns its paired credentials and permitted databases, then select a valid combination for an editable Harlequin command.

## ADDED Requirements

### Requirement: Account-owned databases in host groups
An encrypted catalog SHALL accept a host group with one driver, host, port, optional shared connection options, and one or more account aliases. Each account SHALL pair a username and password with a nonempty list of database values. Existing individual connection entries SHALL remain valid and generate the same native profiles.

#### Scenario: Shared host with distinct account permissions
- **WHEN** two accounts use the same host but list different databases
- **THEN** the host settings appear only once and each account retains only its own credentials and permitted database choices

#### Scenario: Existing catalog
- **WHEN** the catalog contains only existing individual connection entries
- **THEN** generation produces the same native profiles as before

#### Scenario: Invalid host group
- **WHEN** a group has a missing host, no accounts, an account missing a username or password, an empty or duplicate database list for an account, or an unsupported driver
- **THEN** validation fails without replacing a previously generated profile file or revealing credential values in the error

### Requirement: Account-scoped candidates
The generator SHALL offer read-only host group, account alias, and account-specific database choices. The password SHALL be resolved from the selected account only when rendering the final command, not offered as a separate candidate.

#### Scenario: Account determines databases
- **WHEN** the user selects a group and an account
- **THEN** the only database candidates are those listed under that account in that group

#### Scenario: Invalid or stale selection
- **WHEN** the selected account is absent from the group or the selected database is absent from that account
- **THEN** no connection command is offered

#### Scenario: Unavailable catalog
- **WHEN** decryption or validation fails while listing candidates
- **THEN** selection fails without writing profiles or printing decrypted values in the error

### Requirement: Interactive command insertion
The navi recipe SHALL select group, account, and database through fzf, then insert but not execute a Harlequin command containing the account's literal password. Existing profile, SSH, and regeneration recipes SHALL remain available.

#### Scenario: Selected network group
- **WHEN** the user finishes selecting a PostgreSQL or Vertica host group, account, and that account's database
- **THEN** the shell receives an unexecuted Harlequin command targeting that host and database with the selected username and password

#### Scenario: Quoting and encoding
- **WHEN** a selected value contains whitespace, quotes, shell metacharacters, or URL-reserved characters
- **THEN** executing the inserted command passes the intended literal values to Harlequin without running injected syntax

#### Scenario: Cancellation
- **WHEN** the user cancels any selection
- **THEN** no new connection command is inserted or run

#### Scenario: Legacy profile behavior
- **WHEN** an individual connection remains in the catalog
- **THEN** its native profile ID and existing profile/SSH recipes keep working without interactive credential selection

### Requirement: Explicit credential exposure and migration
The workflow SHALL document that an inserted literal password is visible in the terminal, may enter shell history, and appears in process arguments. Account aliases SHALL not require actual usernames or passwords in unencrypted YAML keys.

#### Scenario: Private catalog values
- **WHEN** a host-group catalog is encrypted with SOPS
- **THEN** real usernames and passwords remain YAML values, not key names in the public plan or secret catalog

#### Scenario: Replacing legacy connections
- **WHEN** a legacy entry is removed during migration to a host group
- **THEN** its native profile ID is no longer generated, and migration guidance identifies this compatibility change before removal
