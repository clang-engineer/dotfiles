# Yazi and navi improvement plan

Status: Retain navi as the local command palette; catalog trials committed, runtime parity validation pending. Yazi deferred.

## Yazi
- Review existing configuration and plugins against Radar rankings, maintenance and version compatibility.
- Evaluate official plugins first: Git status, diff, permissions, archive browsing and navigation. Avoid duplicating built-in features.
- Preserve Vim-style keymaps and check conflicts.
- Evaluate native themes with Tinty fallback.
- Evaluate XXH deployment of matching yazi/ya Linux binaries and shared configuration, with lightweight remote previews and existing dependencies.

## navi
- Local Homebrew manifest and official Fish widget configured; install/apply and verify on the target machine.
- Use official Fish widget (Ctrl+G); verify keybinding and command insertion before execution.
- Personal cheats and the pinned tldr `common`/`osx` subset are managed locally by chezmoi native externals; `navi repo add` downloads remain outside the active search path. The managed tlrc client does not support navi's `--tldr` option.
- Process, service, environment, Tinty, Harlequin and repos templates are available. The legacy port-aware kill override and no-argument env_unset pickers are removed by user decision; target-machine validation remains pending. Preserve Ctrl+T, rg.fzf and ranked Tinty picker.
- Reuse fzf and its theme. Review community cheatsheets and tldr integration; keep personal cheatsheets minimal and managed by chezmoi.
- XXH bundles the Linux x86_64 navi binary and pinned `common`/`linux` tldr pages offline via Prerun; personal navi templates remain local-only.
- Note upstream maintenance mode: https://github.com/denisidoro/navi

## Principles and validation
- Reuse existing chezmoi and XXH structures; avoid unnecessary scripts and duplicate configuration.
- Review third-party command templates before use; never include credentials.
- Before implementation, verify package availability, plugin compatibility, keybindings, remote transfer size and smoke tests.
- Local navi bootstrap and command catalog trials are implemented; Tinty picker removal, XXH and Yazi remain deferred.

## Yazi priorities
- Preserve upstream Vim-style keymaps; audit current defaults and local overrides before adding plugins.
- Compare count motions, marks, character motions and jump history with Vim. Add only missing capabilities; avoid overriding established keys without a clear benefit.
- Prioritize [duckdb.yazi](https://github.com/AnirudhG07/duckdb.yazi) for structured data previews (CSV, Parquet and other supported formats). Verify supported formats, DuckDB CLI dependencies and compatibility before installation.
- Prefer plugins that extend supported file types and file operations over cosmetic additions. Evaluate Git, archives, diff and permissions against built-in functionality.
- Keep remote deployment optional and lightweight. Implementation remains deferred.

## navi consolidation and naming

- Keep Ctrl+T (native fzf file widget), Ctrl+F (rg.fzf), Ctrl+R (Atuin), and Ctrl+G (navi command catalog). Do not introduce another search dependency.
- Keep domain-named cheats under `chezmoi/dot_config/navi/cheats/`: system, environment, harlequin, repos. Prefer process/network/service domain names if system grows; do not split small files prematurely.
- Keep shared executable candidate providers in `chezmoi/dot_local/bin/`, named by purpose (process-candidates; consider tinty-schemes with --families/--family interfaces only after checking Fish dependencies and callers).
- Keep shell-state mutation in native shell functions (env_unset); do not move it to a subprocess.
- Keep Fish autoload function filenames aligned with function names. Do not rename public commands or move managed files until references, tests and XXH templates are checked.
- The kill completion override and env_unset no-argument picker have been removed in a reversible commit at the user's request. Use navi Ctrl+G or env_unset FILE explicitly. Keep Tinty Family → Variant selection, ranked order, current indicator, palette previews, tmux-native indicator, Backspace return and query/cursor restoration. Remove the Tinty widget and binding branch only if all these behaviors are preserved; otherwise keep them. Retain ranking data generation and native completion.
- Audit baseline after trial commits: kill override 10 lines, Tinty widget 75, ranking provider 132, Fish env_unset 38, shared env_unset 42, keybindings 12, process provider 26 (335 total, including comments and blanks). Measure net reduction against the pre-trial baseline, including new cheats and shared helpers.

- Decision: navi is a command palette, not a replacement for general-purpose fzf navigation. Register parameter-heavy, recurring tasks; avoid duplicating native commands or adding wrappers just for the catalog. No Television or other search dependency.
- Validation: check process selection by PID/port/name and exact PID insertion; environment filename quoting and current-shell behavior; Harlequin profile selection without exposing credentials; Tinty two-step navigation and preview; existing Ctrl+T/Ctrl+F and completion regressions. Never execute kill, unset or push solely to test picker insertion.

## navi cheat catalog structure

The personal catalog is an executable workflow index, not a mirror of Devkit, official manuals, shell history, or tldr. Keep chezmoi-managed personal cheats separate from the pinned platform-filtered tldr external. Previously imported community cheats remain user data outside navi's configured search path.

| Cheat file | Scope | Status |
| --- | --- | --- |
| system.cheat | Process, listening ports, service logs | Trial implemented |
| environment.cheat | Current-shell environment cleanup | Trial implemented |
| Tinty native picker | Ranked Family → Variant selection | Retained outside navi; trial cheat removed |
| personal.cheat | Personal commands (currently Harlequin profile selection) | Trial implemented |
| repos.cheat | Configured/workspace repository synchronization | Trial implemented |
| git.cheat | Frequently forgotten Git workflows | Add only when needed |
| ssh.cheat | Host selection and recurring connection diagnostics | Add only when needed |
| docker.cheat | Container/image inspection and recurring operations | Add only when needed |
| chezmoi.cheat | Managed configuration inspection and synchronization | Add only when needed |
| xxh.cheat | Remote shell/package inspection and recurring operations | Add only when needed |
| tmux.cheat | Session operations not covered by existing bindings | Add only when needed |

### Authoring convention

- One file per cohesive domain or tool, lowercase kebab-case filenames. Use navi tags for cross-domain discovery rather than duplicating snippets. Split files only when navigation or ownership warrants it.
- Use concise English action-first descriptions, such as "Inspect process by PID or TCP port"; use searchable tags for the tool/domain, and descriptive variable names such as pid, profile, family, scheme, unit.
- Within a tag group, organize read-only inspection before state-changing tasks, and keep the relevant variable definitions near the commands. Use the upstream cheat syntax (% tags, # description, ; comments, <variable>, $ generator).
- Prefer fixed commands for fixed workflows, inline generators for short read-only selection lists, and an existing shared provider for complex or reusable data processing. Do not add a wrapper simply to expose a command in navi.
- Use dynamic candidates when users need to discover valid values; allow manual input when appropriate. Validate field selection, dependencies, quoting, cancellation, and preview behavior before removing legacy pickers.
- Register recurring, parameter-heavy or environment-specific operations. Do not mirror every alias, simple command, native completion, or editor picker. Avoid duplicate descriptions and command templates.
- Make state-changing actions explicit in descriptions (terminate, unset, push, apply). Use Ctrl+G to insert and review such commands before execution. Never store credentials, connection secrets, or secret-bearing previews.
- Preserve portability: label OS-specific commands, check available binaries and avoid absolute personal paths. Fish-only commands must be invoked in the current Fish shell when they mutate shell state; do not assume local cheats are ready for XXH. Use existing XDG configuration and chezmoi deployment.
- Keep Devkit documentation conceptual and instructional; keep executable personal definitions only in dotfiles. Do not synchronize the same examples into both repositories automatically.

Example (syntax illustration, not a new dependency or a new committed cheat):

```
% chezmoi, dotfiles

# Inspect pending configuration changes
chezmoi diff

# List managed files
chezmoi managed

# Apply managed configuration changes
chezmoi apply
```

Next steps: validate the four current cheats and the XXH deployment on a Linux x86_64 target, retain the legacy Tinty picker until parity checks, and add new entries from real repeated tasks rather than generating a comprehensive personal catalog.

## Migration decision

Keep explicit env_unset FILE in all shells; remove the experimental tinty.cheat because upstream navi does not implement backward navigation or query/cursor restoration. Retain the existing Tinty picker, ranking provider and bindings. Target-machine validation remains pending.
