# Yazi and navi improvement plan

Status: Yazi deferred; navi local command catalog trials committed, runtime parity validation pending.

## Yazi
- Review existing configuration and plugins against Radar rankings, maintenance and version compatibility.
- Evaluate official plugins first: Git status, diff, permissions, archive browsing and navigation. Avoid duplicating built-in features.
- Preserve Vim-style keymaps and check conflicts.
- Evaluate native themes with Tinty fallback.
- Evaluate XXH deployment of matching yazi/ya Linux binaries and shared configuration, with lightweight remote previews and existing dependencies.

## navi
- Local Homebrew manifest and official Fish widget configured; install/apply and verify on the target machine.
- Use official Fish widget (Ctrl+G); verify keybinding and command insertion before execution.
- Start with reviewed upstream cheats via `navi repo add denisidoro/cheats` and on-demand `navi --tldr git`. Do not automate tldr conversion yet.
- Trial simple process/service/branch templates first. Preserve port-aware kill completion, Ctrl+T, rg.fzf and ranked Tinty picker until equivalent behavior is verified. No existing custom functions removed.
- Reuse fzf and its theme. Review community cheatsheets and tldr integration; keep personal cheatsheets minimal and managed by chezmoi.
- Evaluate XXH deployment through existing prerun-tools, including offline cheatsheets and compatible Linux binaries.
- Note upstream maintenance mode: https://github.com/denisidoro/navi

## Principles and validation
- Reuse existing chezmoi and XXH structures; avoid unnecessary scripts and duplicate configuration.
- Review third-party command templates before use; never include credentials.
- Before implementation, verify package availability, plugin compatibility, keybindings, remote transfer size and smoke tests.
- Local navi bootstrap and command catalog trials are implemented; legacy picker removal, XXH and Yazi remain deferred.

## Yazi priorities
- Preserve upstream Vim-style keymaps; audit current defaults and local overrides before adding plugins.
- Compare count motions, marks, character motions and jump history with Vim. Add only missing capabilities; avoid overriding established keys without a clear benefit.
- Prioritize [duckdb.yazi](https://github.com/AnirudhG07/duckdb.yazi) for structured data previews (CSV, Parquet and other supported formats). Verify supported formats, DuckDB CLI dependencies and compatibility before installation.
- Prefer plugins that extend supported file types and file operations over cosmetic additions. Evaluate Git, archives, diff and permissions against built-in functionality.
- Keep remote deployment optional and lightweight. Implementation remains deferred.

## navi consolidation and naming

- Keep Ctrl+T (native fzf file widget), Ctrl+F (rg.fzf), Ctrl+R (Atuin), and Ctrl+G (navi command catalog). Do not introduce another search dependency.
- Keep domain-named cheats under `chezmoi/dot_config/navi/cheats/`: system-inspect, tinty, environment, harlequin, repos. Prefer process/network/service domain names if system-inspect grows; do not split small files prematurely.
- Keep shared executable candidate providers in `chezmoi/dot_local/bin/`, named by purpose (process-candidates; consider tinty-scheme-candidates only after checking its Fish dependencies and callers).
- Keep shell-state mutation in native shell functions (env_unset); do not move it to a subprocess.
- Keep Fish autoload function filenames aligned with function names. Do not rename public commands or move managed files until references, tests and XXH templates are checked.
- After target-machine parity checks, remove the kill completion override, Tinty widget and its binding branch, and env_unset no-argument picker only if the explicit-file interface is accepted. Retain ranking data generation and native completion.
- Audit baseline after trial commits: kill override 10 lines, Tinty widget 75, ranking provider 132, Fish env_unset 38, shared env_unset 42, keybindings 12, process provider 26 (335 total, including comments and blanks). Measure net reduction against the pre-trial baseline, including new cheats and shared helpers.
