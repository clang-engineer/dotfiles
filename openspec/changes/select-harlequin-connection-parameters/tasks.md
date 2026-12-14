# Tasks

## 1. Host-group catalog

- [ ] 1.1 Extend `internal/catalog` to read host groups with shared driver/host/port/params and neutral account aliases containing paired username/password and nonempty database lists, while preserving legacy entries; verify synthetic encrypted fixtures for both formats and invalid/mixed shapes, with no secret-bearing errors or changed output on failure.
- [ ] 1.2 Keep legacy native-profile generation intact while permitting group-only catalogs without generating invalid profiles or retaining removed profile IDs; verify output with mixed, legacy-only, and group-only synthetic catalogs.
- [ ] 1.3 Document the account-owned database format using fictional values in the generator README; verify the example loads from an encrypted fixture.

## 2. Selection and literal command

- [ ] 2.1 Add deterministic, read-only group/account/database candidate operations without password output; verify account-specific database filtering, invalid/stale choices, duplicate databases, and no disk writes using synthetic catalogs.
- [ ] 2.2 Render a complete Harlequin command for a valid group/account/database with the paired password in the final line only; verify arguments with a fake Harlequin executable for whitespace, quotes, URL-reserved characters, and shell metacharacters in Bash, Zsh, and Fish.
- [ ] 2.3 Document the candidate/command interface and verify synthetic decryption/validation failures never echo secret markers; run affected Go test packages.

## 3. Navi and migration handoff

- [ ] 3.1 Add an opt-in navi recipe selecting group → account → database and inserting, not running, the final command; verify `navi --print`, cancellation, and existing profile/SSH/regeneration recipes with fake values.
- [ ] 3.2 Document literal password exposure, unencrypted YAML keys, and private migration/rollback steps without actual values in README/setup guidance; verify examples against synthetic SOPS fixtures and check public artifacts for real credentials.

## Workflow follow-up

- In the private secrets repository, compare actual driver/host/port/options and references to old profile IDs; group only identical contexts and put allowed database values under neutral account aliases. Retain old entries whose profiles are still used. Validate the encrypted catalog without printing secrets and keep a rollback copy; this is outside this change's permitted edit root.
- On the target machine, exercise the interactive recipe against a non-production target and verify old `-P` consumers before removing any old catalog entries.
