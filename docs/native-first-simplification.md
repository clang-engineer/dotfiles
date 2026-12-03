# Native-first simplification in dotfiles

The general concepts, decision order, review checklist and migration examples
are maintained in the blog article [Accidental Complexity — Native-first
Simplification](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/_posts/reference/code-quality/2026-12-04-native-first-accidental-complexity.md).
Project-wide design rules remain in [README](../README.md).

## Repository-specific constraints

- Preserve upstream configuration structure (especially Oh My Tmux) when it
  keeps upstream diffs small and makes updates easier. Do not delete default
  declarations or explanatory comments merely to reduce line count.
- Prefer chezmoi's native deployment and external-source features to custom
  installers. Keep generated files and runtime caches outside the source tree.
- Use Tinty native file deployment or terminal palette inheritance where they
  satisfy the application's requirements.
- Preserve native tmux statusbar layouts, exact scheme matching, and fallback
  behavior. Installation belongs to chezmoi; selection and application belong
  to the tmux hook.
- Retain the Harlequin hook while native theme matching is required and no
  equivalent supported mechanism exists.
- Check actual platform paths, migration behavior and real-tool tests before
  removing compatibility code. Do not claim that pending or failed tests pass.

Current implementation and operational instructions: [Tool integrations](tooling.md).
