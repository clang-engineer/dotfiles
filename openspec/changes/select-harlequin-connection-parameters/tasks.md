# Tasks

## 1. Host-group catalog

- [x] 1.1 Extend `internal/catalog` to read host groups with shared driver/host/port/params and neutral account aliases containing paired username/password and nonempty database lists, while preserving legacy entries; verify synthetic encrypted fixtures for both formats and invalid/mixed shapes, with no secret-bearing errors or changed output on failure.
- [x] 1.2 Keep legacy native-profile generation intact while permitting group-only catalogs without generating invalid profiles or retaining removed profile IDs; verify output with mixed, legacy-only, and group-only synthetic catalogs.
- [x] 1.3 Document the account-owned database format using fictional values in the generator README; verify the example loads from an encrypted fixture.

## 2. Selection and literal command

- [x] 2.1 Add deterministic, read-only group/account/database candidate operations without password output; verify account-specific database filtering, invalid/stale choices, duplicate databases, and no disk writes using synthetic catalogs.
- [x] 2.2 Render a complete Harlequin command for a valid group/account/database with the paired password in the final line only; verify arguments with a fake Harlequin executable for whitespace, quotes, URL-reserved characters, and shell metacharacters in Bash, Zsh, and Fish.
- [x] 2.3 Document the candidate/command interface and verify synthetic decryption/validation failures never echo secret markers; run affected Go test packages.

## 3. Navi and migration handoff

- [x] 3.1 Add an opt-in navi recipe selecting group → account → database and inserting, not running, the final command; verify `navi --print`, cancellation, and existing profile/SSH/regeneration recipes with fake values.
- [x] 3.2 Document literal password exposure, unencrypted YAML keys, and private migration/rollback steps without actual values in README/setup guidance; verify examples against synthetic SOPS fixtures and check public artifacts for real credentials.

## 4. Complete catalog conversion

- [x] 4.1 Support H2 account groups with JDBC URL choices and empty passwords, preserving the intended Harlequin command and rejecting malformed H2 values; test safe quoting and candidate isolation.
- [x] 4.2 Migrate every legacy entry in all nine private encrypted catalogs to account-owned groups, combine only matching network settings, preserve annotations, and compare old/new connection coverage without printing secrets; retain encrypted rollback copies.
- [x] 4.3 Update navi and public/private usage guidance for a group-only catalog, remove obsolete native-profile/SSH-profile recipe references after migrating repository callers, and warn that old manual `-P` IDs disappear.
- [x] 4.4 Deploy selectively and verify every group/account/database is selectable, regenerated output has no stale profiles, H2 empty-password command insertion works, SOPS remains encrypted, and no real production connection is attempted.

## 5. Connection naming cutover

- [x] 5.1 Change the encrypted group field and generator candidate CLI from `accounts`/`--list-accounts` to `connections`/`--list-connections`, including missing/stale-field validation and synthetic tests; preserve connection behavior and credential secrecy.
- [x] 5.2 Re-encrypt all nine private catalogs with only the mapping key renamed, proving original and migrated connection values are identical without printing secrets; retain encrypted rollback copies.
- [x] 5.3 Update the navi variable and public/private guidance to server → connection → database, and deploy the generator and navi cheat selectively.
- [x] 5.4 Verify every migrated candidate, H2 and PostgreSQL command insertion, no stale account-named API, generated profile behavior, and strict OpenSpec validation without connecting to production.

## 6. Single-candidate navigation

- [x] 6.1 Auto-select a sole server, connection, or database candidate in the navi recipe without running the final command; verify one and multiple candidates plus cancellation in a PTY.

## Workflow follow-up

- The private secrets repository owns encrypted migration; change only its encrypted catalog files and usage guidance there. Do not publish real values in the dotfiles repository.
- Preserve encrypted originals for rollback until all local candidates and a non-production command are verified; do not attempt production connections during rollout.
