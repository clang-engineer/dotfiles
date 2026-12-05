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
- Prefer each application's original behavior and documented configuration.
  Avoid recreating another application's UX or extensively overriding upstream
  behavior solely for uniformity. Review large custom layers feature by feature;
  preserve explicit user requirements and prefer native keymaps and options.
  Do not mistake preserving upstream defaults for unnecessary customization.
- Encapsulate substantial local Vim features by responsibility, keeping keymaps
  and private implementation together. Use script-local functions before
  introducing a public API; use Vim's native autoload mechanism when a genuine
  shared interface or namespaced callback is needed. Prefer native `autoload/`
  for large plugin-specific implementations over a custom module loader.
  Keep Vim-native settings and mappings in `config/`; group plugin-specific
  integrations under `config/plugins/`.
  Keep required pre-load options next to vim-plug declarations; use direct
  feature namespaces in `autoload/` for substantial callable implementations.
  Do not introduce a package or additional namespace solely for possible
  future distribution. Evaluate standalone plugin extraction separately.
- Keep deliberate features, UX, and bindings intact during structural refactors.
  Group plugin-specific extensions under the plugin's ownership; do not remove
  behavior merely because upstream differs. Use a narrow shared entrypoint
  only when existing consumers actually need it.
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

## Environment variable management

Retain the existing `env_unset FILE` helper for explicit, manual cleanup of
variables listed as `export NAME=value` in an arbitrary file. It removes the
current values; it does not restore previous values. This is distinct from
project-scoped environment management. In Fish, use navi (Ctrl+G) to select an env file; the helper itself no longer opens a picker.

For new projects that need directory-scoped dotenv loading, mise already
provides a native alternative in the project's `mise.toml`:

```toml
[env]
_.file = ".env"
```

With mise activated in the shell, project environment values are updated when
changing directories. `mise exec -- <command>` can also apply the environment
for one command. Keep sensitive `.env` files out of Git and review/trust the
project configuration before activation. See the [official environment
reference](https://mise.jdx.dev/environments/). This is an optional workflow,
not a replacement for `env_unset`; no global dotenv loading is enabled here.
