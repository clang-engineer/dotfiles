# Design

## Context

See proposal.md. The current Go generator decrypts project `*.sops.yaml` files, decodes top-level connection IDs, and writes private native profiles. `harlequin.cheat` selects saved profiles or SSH host/forward. SOPS encrypts YAML values, not keys. A privacy-preserving equality comparison of the named private catalog found three distinct driver/host/port/options contexts: one has four distinct account pairs and one database, and two have one account and one database each. No plaintext values need to appear in this plan.

## Goals / Non-Goals

**Goals:** Record shared host settings once, bind permitted database values to each credential pair, and insert an unexecuted Harlequin command with the literal selected password. Keep existing catalog entries and native profiles until explicitly migrated.

**Non-Goals:** Picking passwords separately, duplicating host settings per account, creating native profiles for every combination, a new dependency, or supporting H2 in the new group chooser.

## Decisions

1. **Account-owned database lists.** A top-level group ID has `driver`, `host`, `port`, optional shared `params`, and `accounts` mapping neutral alias → `{username, password, databases: [actual database values]}`. The aliases are unencrypted YAML keys, so actual usernames remain values. This repeats a database name across accounts if necessary, but avoids extra `_defaults`/registry/allowed-pair references and makes each account's permitted databases explicit. The private catalog currently has one group with one database and four accounts; that database would appear four times.
2. **Dual catalog formats.** Detect the group form by `accounts`, reject partially specified or mixed group/legacy fields, and retain old `database`/`username`/`password` entries and their existing profile generation. Groups feed read-only candidate/command operations only. Generation of a group-only catalog must succeed without creating invalid profiles or retaining stale profile IDs from removed legacy entries.
3. **Three read-only selections and final literal command.** Generator candidate operations list sorted group IDs, account aliases for a chosen group, and database values for that account. Navi dependent variables use these lists with `--prevent-extra`. A final generator operation validates the selected triplet, decrypts the account's paired credentials, uses the existing PostgreSQL/Vertica URL formatter with that database and shared options, and emits one shell-quoted `harlequin --adapter ... CONN_STR` command for navi to insert, not execute. Candidate lists and intermediate command arguments never include passwords; the final editable line does. Verify navi `--print` substitution and Bash/Zsh/Fish quoting with synthetic credentials.
4. **Migration keeps ownership clear.** The private file can combine records only where driver, host, port, and params match. Keep any old entry whose native profile ID is still used, or migrate all callers before removing it. Grouping with account-owned DB lists is opt-in; no real usernames, passwords, hosts, or DB names enter public artifacts.

## Risks / Trade-offs

- [One database can repeat under several accounts] → Accepted in exchange for readable per-account access rules; add a shared database registry only if actual maintenance pain warrants it.
- [Final command exposes a literal password in the editable line, scrollback, shell history after execution, and process arguments] → The new recipe is opt-in and never auto-executes; document the lower-exposure legacy `-P` path.
- [Command rendering can mishandle quotes or inject shell syntax] → Resolve only known group/account/database values and test fake credentials containing shell and URL metacharacters in Bash, Zsh, and Fish. Fail closed if navi rewrites command output unsafely.
- [Migration removes old profile IDs and might change options] → Confirm private group equality and references before removing any individual entries; preserve legacy entries where the old profile is still needed, or migrate every caller deliberately.
- [Private SOPS file belongs to another repository] → Keep public implementation in dotfiles; edit and verify the real catalog in its owner repository separately, without disclosing values.

## Migration Plan

1. Implement and test dual-format parsing and read-only group candidate/command operations using synthetic encrypted fixtures. Preserve existing inline catalog and native-profile behavior.
2. Add the opt-in navi recipe and document the account-owned DB list and CLI password exposure, checking inserted shell commands with fake credentials.
3. In the private repository, group only identical driver/host/port/options records; place each permitted database under its corresponding neutral account alias, retain old entries whose profile IDs remain in use, and validate without printing secrets. Test the new command against a non-production target; restore the previous encrypted file to roll back.
