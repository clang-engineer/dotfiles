# Design

## Context

See proposal.md. The current Go generator decrypts project `*.sops.yaml` files, decodes top-level connection IDs, and writes private native profiles. `harlequin.cheat` selects saved profiles or SSH host/forward. SOPS encrypts YAML values, not keys. A privacy-preserving equality comparison of the named private catalog found three distinct driver/host/port/options contexts: one has four distinct account pairs and one database, and two have one account and one database each. No plaintext values need to appear in this plan.

## Goals / Non-Goals

**Goals:** Record shared network settings once where they genuinely match, bind database/JDBC URL choices to each named connection, and insert an unexecuted Harlequin command for every encrypted catalog entry. Convert all private catalog files to groups with a `connections` mapping.

**Non-Goals:** Picking passwords separately, duplicating host settings per connection, creating native profiles for every combination, or adding a dependency.

## Decisions

1. **Named connection choices.** A network group has `driver`, `host`, `port`, optional shared `params`, and `connections` mapping neutral alias → `{username, password, databases: [actual database values]}`. An H2 group has `driver: h2` and the same choices, but its database values are full JDBC URLs and it has no network fields. Aliases remain nonsecret YAML keys; real usernames are values.
2. **All-group source, with H2 support.** Convert every private legacy entry. Network groups retain shared host, port, params; an H2 group has no host/port, and its named connection's database list contains full `jdbc:h2:` URLs. Connections may retain an empty password where the legacy entry used passwordless authentication, including H2 and network entries. Keep the legacy reader temporarily as a safe rollback path, but generation from the migrated source has no stale native profiles.
3. **Three read-only selections and final literal command.** Generator candidate operations list sorted group IDs, connection aliases for a chosen group, and database/JDBC URL values for that connection. Navi dependent variables use these lists with `--prevent-extra`. A final generator operation validates the selected triplet, decrypts paired credentials, uses the existing network URL formatter or the H2 JDBC URL with an explicit username and optional password, and emits one shell-quoted Harlequin command for navi to insert, not execute. Candidate lists and intermediate command arguments never include passwords; the final editable line does. Verify navi `--print` substitution and Bash/Zsh/Fish quoting with synthetic credentials.
4. **Migration keeps ownership clear.** Across all nine private files, combine network entries only where driver, host, port and params match; merge DB lists only for identical credential pairs, and keep distinct values otherwise. Preserve descriptions and other encrypted annotations alongside migrated connections. For H2, keep each JDBC URL intact as a database choice. Inspect and migrate repository callers of old `-P` names and SSH-profile commands before removal; warn about manually typed profile names. Keep encrypted backups and never emit decrypted data in logs or public artifacts.

## Risks / Trade-offs

- [One database can repeat under several accounts] → Accepted in exchange for readable per-account access rules; add a shared database registry only if actual maintenance pain warrants it.
- [Final command exposes a literal password in the editable line, scrollback, shell history after execution, and process arguments] → The recipe never auto-executes; warn that the previous lower-exposure `-P` path disappears after full migration.
- [Command rendering can mishandle quotes or inject shell syntax] → Resolve only known group/account/database values and test fake credentials containing shell and URL metacharacters in Bash, Zsh, and Fish. Fail closed if navi rewrites command output unsafely.
- [Migration removes old profile IDs and might change options] → Compare every old connection to a selectable new triplet without printing values; migrate repository callers, document manual `-P` breakage, and preserve encrypted rollback copies until verified.
- [Private SOPS file belongs to another repository] → Keep public implementation in dotfiles; edit and verify the real catalog in its owner repository separately, without disclosing values.

## Migration Plan

1. Extend the existing dual-format parser and read-only group command renderer for H2 JDBC URLs with empty passwords; keep the legacy reader for encrypted rollback.
2. Update the navi recipe and documentation to make group selection the sole path after migration; check inserted commands with fake credentials.
3. In the private repository, migrate all nine encrypted catalogs, including four H2 entries with empty passwords. Compare each original connection to a selectable group/account/database combination without printing values. Back up encrypted originals, atomically replace only after validation, regenerate locally, and verify every candidate plus a non-production command without attempting production connections. Restore encrypted originals and regenerate to roll back.
