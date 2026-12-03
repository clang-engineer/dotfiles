# Native-first simplification

A review guide for removing unnecessary complexity from developer tooling and
configuration. **Native-first simplification** is our descriptive name for
this practice, not a standardized software-engineering term. The repository's
design and placement rules remain in [README](../README.md).

## Vocabulary

| Term | Meaning | Review signal |
| --- | --- | --- |
| Accidental complexity | Complexity introduced by the implementation rather than inherent in the required problem | Multiple layers are needed to accomplish a simple task |
| Essential complexity | Complexity inherent in the behavior we actually require | Different native tmux themes genuinely have different entrypoints and layouts |
| Overengineering | Designing beyond present requirements | Generalized helpers or compatibility branches without a concrete consumer |
| Reinventing the wheel | Reimplementing a capability already available in the platform or ecosystem | A shell script duplicates a native file deployment feature |
| Dead code | Code that cannot execute or has no remaining use | An obsolete hook or unreachable implementation; distinguish retained examples |
| Redundant configuration | Settings that repeat, override, or unnecessarily duplicate existing behavior | Two independent owners of the same setting |
| Configuration bloat | Excess configuration that makes intent and maintenance harder to understand | Large generated or copied configuration whose extra parts provide no needed value |
| Technical debt | Design or implementation choices that create future maintenance costs | Custom compatibility code whose benefits no longer justify its maintenance |

These terms overlap but are not interchangeable. A custom integration is not
automatically overengineering. A large file is not automatically configuration
bloat. Unused sample code may be deliberately preserved as documentation.

## Principles

- **KISS (Keep It Simple)**: prefer the simplest implementation that satisfies the real requirement.
- **YAGNI (You Aren't Gonna Need It)**: avoid speculative features, abstractions and fallback branches.
- **Native-first**: prefer built-in behavior, native settings, and official integrations before custom glue.
- **Single source of truth**: declare each piece of information once; derive other representations when useful.
- **Separation of responsibilities**: let package managers install packages, configuration managers deploy files, and applications consume their own settings.
- **Preserve upstream comparability**: retain upstream structure and explanatory defaults when this makes future diffs and upgrades easier.

## Decision order

```text
Required behavior
  |
  +-- Already the native default? --> No additional configuration
  |
  +-- Native option or command? ----> Use it directly
  |
  +-- Official integration? --------> Use its documented interface
  |
  +-- Configuration manager? -------> Delegate installation / deployment
  |
  +-- Existing suitable tool? ------> Reuse if it reduces total complexity
  |
  +-- Genuine unmet requirement? ---> Minimal custom integration
```

Prefer fewer ownership boundaries, not merely fewer lines. An extra dependency
or a new generic wrapper can make a short configuration more complex overall.

## Review procedure

1. Identify the actual consumer, entrypoint, and observable behavior of a file
   or setting. Search references, generated targets, shell initialization,
   templates, hooks, and documentation. Absence of a static reference alone
   does not prove a dynamically loaded file is unused.
2. State the requirement without referring to the current implementation.
   Separate required behavior from optional convenience, historical workarounds,
   and speculative compatibility.
3. Check the current upstream docs and source for supported native alternatives.
   Verify version requirements and platform differences rather than assuming
   old constraints still apply.
4. Classify the candidate: remove, replace with native behavior, simplify,
   retain, or investigate further. Record why and who owns the responsibility.
5. Compare trade-offs before changing behavior: portability, security, secrets,
   atomicity, offline operation, updates, theme fidelity, and user workflows.
   Do not silently remove a feature that the user values.
6. Make the smallest cohesive change. Remove obsolete callers, references,
   generated-file dependencies, and tests for abandoned behavior; update
   documentation and use targeted migration rules where needed.
7. Verify the result with representative tests and, where possible, the actual
   tool. Distinguish static inspection, fixture tests, upstream integration
   tests and real-machine verification. Report failures and pending checks.

## Review checklist

- [ ] Does this code or setting have a current consumer and concrete purpose?
- [ ] Does the tool already do this by default or offer a native option?
- [ ] Does an official integration or chezmoi already own this responsibility?
- [ ] Are there multiple sources of truth or redundant overrides?
- [ ] Is a workaround still necessary with the installed version?
- [ ] Does a helper provide a real reusable abstraction, or just indirection?
- [ ] Can a convenience feature be manual without losing required behavior?
- [ ] Are security, migration, platform behavior and valued functionality preserved?
- [ ] Are the old references, tests, and documentation reconciled?

## Examples from this repository

These examples describe the design changes, not a guarantee that every
application, platform or CI run has been verified.

| Case | Before | After | Trade-off / rationale |
| --- | --- | --- | --- |
| Tinty file deployment | Shell copy hooks for editor and application themes | Native `write-to-file` | Default chezmoi paths; direct writes rather than atomic rename |
| Ghostty | Automatic process detection and signal | Write theme; manually reload | User controls the timing |
| fzf | Generate and repair per-scheme color options | Native `--color=base16` | Inherits terminal colors rather than exact per-role hex colors |
| Delta | Global hook writes syntax theme and brightness settings | Native `syntax-theme = ansi` | Automatic brightness detection may differ in embedded terminals |
| Vim | Prepend `set background` to upstream theme | Deploy unmodified theme | Vim/plugins retain their own brightness behavior |
| Native tmux themes | Custom Git installer and updater | Chezmoi externals derived from one registry | All registered themes are installed upfront; selection remains custom |
| Harlequin | Native theme matching hook | Retain | ANSI passthrough is not supported by the inspected Harlequin implementation |
| OMT configuration | Upstream defaults and explanatory comments retained | Retain | Small upstream diff matters more than minimizing lines |

See [Tool integrations](tooling.md) for implementation details and current
configuration. Do not treat the review checklist as permission to discard
upstream examples, compatibility logic with a proven consumer, or genuinely
required features such as native tmux statusbar layouts.

## Future review record

Record each finding in terms of **path → consumer → requirement → native
alternative → trade-off → decision → verification**. A smaller diff that
preserves the required behavior is preferable to a broad cleanup with unclear
benefits.
