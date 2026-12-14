# Proposal

## Why

The project SOPS catalog repeats host and connection fields for targets on the same server. The desired workflow records a host's driver, address, and port once; each named connection then owns its username, password, and permitted databases. Navi selects a host group, connection, and one of that connection's databases before inserting an editable Harlequin command with literal credentials.

## What Changes

- Make groups with `connections` the sole catalog format across all private `databases/*.sops.yaml` files. Network groups share driver/host/port/options; H2 groups carry JDBC URL choices and allow an empty password.
- Expose read-only group → connection → permitted database candidates from the generator; do not offer a separate password choice or invalid connection/database combinations.
- Make the navi group → connection → database recipe cover every catalog entry without executing the inserted command. Remove obsolete native-profile and SSH-profile recipes after checking their callers; keep regeneration available.
- Disclose that the final command exposes its literal password in the editable line, shell history after execution, and process arguments. Keep real values out of the public repository.

## Capabilities

### New Capabilities

- `harlequin-connection-selection`: Account-scoped database choices and interactive Harlequin command insertion from encrypted host groups.

### Modified Capabilities

None.

## Impact

- Public dotfiles: `tools/harlequin-profile-generator/internal/catalog/`, `internal/app/`, tests and README; `chezmoi/dot_config/navi/exact_cheats/harlequin.cheat`; relevant setup guidance.
- Private SOPS catalog migration spans all nine encrypted project files in another repository. Preserve connection fields and encrypted metadata, combine only truly identical network settings, and validate encrypted replacements without printing values.
- Generated native `-P` profile IDs disappear as their individual entries are removed. Migrate repository callers and document the break for manually used profile IDs; keep encrypted rollback copies until verification.
