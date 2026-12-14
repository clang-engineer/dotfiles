# Proposal

## Why

The project SOPS catalog repeats host and connection fields for targets on the same server. The desired workflow records a host's driver, address, and port once; each account then owns its username, password, and permitted databases. Navi selects a host group, account, and one of that account's databases before inserting an editable Harlequin command with literal credentials.

## What Changes

- Add opt-in host groups to the encrypted catalog: common host settings and account aliases, each with paired username/password and a list of permitted database values. Keep existing per-connection entries valid.
- Expose read-only group → account → permitted database candidates from the generator; do not offer a separate password choice or invalid account/database combinations.
- Add a navi recipe that inserts, but does not execute, the complete Harlequin command. Preserve the existing profile, SSH tunnel, and regeneration recipes for legacy entries.
- Disclose that the final command exposes its literal password in the editable line, shell history after execution, and process arguments. Keep real values out of the public repository.

## Capabilities

### New Capabilities

- `harlequin-connection-selection`: Account-scoped database choices and interactive Harlequin command insertion from encrypted host groups.

### Modified Capabilities

None.

## Impact

- Public dotfiles: `tools/harlequin-profile-generator/internal/catalog/`, `internal/app/`, tests and README; `chezmoi/dot_config/navi/exact_cheats/harlequin.cheat`; relevant setup guidance.
- Private SOPS catalog migration is separate because that file belongs to another repository. Confirm which host settings and database permissions actually match without publishing values.
- Existing individual entries retain their native `harlequin -P` profiles. Host-group choices are interactive, not fixed native profiles; replacing an old entry removes its profile ID unless it is retained or its callers are migrated.
