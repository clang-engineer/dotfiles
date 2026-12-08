# Development Tool Inventory

Snapshot: 2026-12-07. This is a categorized inventory of the repository's
declared packages and documented integrations, not a live inventory of a
machine. Package manifests and managed configuration remain the source of truth
for installation and behavior. General tool references belong in
[Devkit](https://github.com/clang-engineer/devkit); implementation details belong
in [tooling.md](tooling.md); adoption candidates and follow-ups belong in
[recommendations.md](recommendations.md).

## Current environment by category

- **Declared**: present in a package manifest or documented managed setup.
- **Configured**: integration or configuration exists; installation may be separate.
- **Optional**: supported profile or dependency, not required on every machine.
- **Gap**: no dedicated primary workflow confirmed in the reviewed sources.

| Category | Current tools | Status / role |
| --- | --- | --- |
| Configuration / reproducibility | chezmoi | Managed source, templates, external assets, OS branches |
| System package management | Homebrew, Scoop | Declared; macOS/Linux and Windows respectively |
| Runtime management | mise, uv | Configured; mise for Node, Go, Java, Ruby on Unix; uv for Python |
| Runtime / compiler | Node 24, Go 1.25, Temurin 21/17/11, Ruby, Python, MinGW | Declared runtime targets; Windows Ruby/Python via Scoop; versions are manifest values |
| Terminal emulators | Ghostty | Declared macOS cask |
| Terminal multiplexers | tmux, Oh My Tmux, sesh, Herdr | tmux/sesh configured for sessions and project selection; Herdr separately configured as a trial, not a tmux replacement |
| tmux plugins | TPM, vim-tmux-navigator, resurrect, continuum, extrakto, tmux-fingers, tmux-sessionx, tmux-open, tmux-vim-copy | Configured or documented; selection, session restore and navigation |
| Agent sidebar / worktree orchestration | workmux | Declared; tmux sidebar with OMP lifecycle integration, optional worktree workflow |
| Shells | Fish, Nushell, Zsh, Bash, PowerShell | Nushell installed for optional use; other shells configured by platform |
| Shell plugins / completion | Oh My Bash, fzf-tab, zsh-autosuggestions, zsh-syntax-highlighting, bash-completion, PSFzf | Configured or documented; shell-specific |
| Shell prompts | Starship | Declared; native configuration/defaults |
| Remote shell environments | OpenSSH, xxh, sshpass | Configured; xxh opt-in, SSH keys preferred |
| Terminal editors | Neovim, LazyVim, Vim | Configured; optional shared Vim profile for servers |
| Editor tooling | LSP, DAP, Snacks, Trouble, grug-far, jdtls, Tree-sitter | Configured or declared; language-specific dependencies vary |
| Terminal file managers | Yazi, resvg | Declared; visual browsing and preview |
| CLI search and navigation | fzf, fd, ripgrep, zoxide | Configured; fuzzy selection, file/content search and directory jumping |
| Command history | Atuin, PSFzf | Configured; shell-specific history integration |
| Command templates | navi | Configured with Fish Ctrl+G and managed local cheats; inserts commands for review; xxh bundles the binary without local cheats |
| File and text utilities | bat, eza, tree, jq, wget, GNU coreutils/grep/sed/awk, duf, dust | Declared; duf checks filesystem capacity, dust visualizes directory usage; GNU variants scoped where needed on macOS |
| Command help | tlrc (tldr) | Declared Homebrew client |
| Git tools | Git, lazygit, Delta, gh, git-lfs | Declared; Git UI, diff, GitHub workflows |
| CLI database clients | Harlequin, psql, harlequin-profile-generator | Configured; Harlequin installation separate, libpq optional, Go profile generator managed |
| Containers | OrbStack, lazydocker | Declared; runtime/GUI and Docker TUI |
| Kubernetes TUI | — | Gap; only adopt for a recurring Kubernetes workflow |
| HTTP / API clients | curl (system utility) | Gap for dedicated interactive API workflow |
| System monitors | fastfetch, btop | Declared; fastfetch for a quick summary, btop for interactive resource monitoring |
| Log monitoring | tailspin (tspin) | Declared for highlighting and following log files or streams; not an interactive log explorer |
| Structured data exploration | jq | Declared; interactive JSON/YAML navigation is a possible extension |
| Code quality | prek, ShellCheck, shfmt, Stylua, typos | Configured or declared; global/repository checks, typos manual |
| Test / benchmark utilities | watchexec, hyperfine | Declared; editor-integrated test runner is optional |
| AI coding agents | Claude Code, OpenCode, Codex, CopilotChat | Declared or configured depending on tool; provisioning differs |
| AI agent ecosystem | Serena, Context7 | Documented selective MCP workflow; active connections not verified |
| Theme management | Tinty, Tinted Theming | Configured; Ghostty, Neovim, tmux, fzf, Yazi, Delta, lazygit, Harlequin |
| Developer fonts | JetBrains Mono, Maple Mono NF, Hack NF, JuliaMono, IBM Plex, D2Coding, Jetendard, Symbols Only NF | Declared macOS casks; Windows JetBrainsMono-NF |
| Window managers / desktop | AeroSpace, Hammerspoon, JankyBorders, Raycast | Declared macOS applications and integrations |
| Security / identity | SSH config, Git includeIf, sops/age configuration | Configured or optional; private keys and secrets excluded |
| Desktop development applications | JetBrains Toolbox, Chrome | Declared macOS casks |
| Compression / installer utilities | 7zip, dark | Declared Windows packages |

The table groups the major workflows, not every transitive dependency or
individual editor plugin. A tool can appear in multiple roles without implying
that separate installations are needed.

## Workflow ownership

```text
Terminal                 Ghostty; Herdr as a separate multiplexer trial
Session / remote         tmux + sesh / SSH + xxh
Shell                    Fish / Nushell (optional) / Zsh / Bash / PowerShell
Interactive navigation   fzf / Atuin / zoxide / navi / Yazi
Applications             Neovim / lazygit / Harlequin / lazydocker
Cross-cutting theme      Tinty
Cross-cutting setup      chezmoi + package/runtime manifests
```

Prefer native behavior first, then established integrations, then narrowly
scoped custom code. Do not add another shell, editor, picker or file manager
without a distinct workflow that is not served by the existing stack.

## Next areas

See [recommendations.md](recommendations.md) for the adoption backlog and
verification tasks. The principal gaps are interactive HTTP requests and
structured-data browsing; btop covers interactive resource monitoring.
Tailspin highlights logs; interactive log exploration remains a separate
candidate. Nix and NixOS are separate learning experiments rather than
required replacements for chezmoi.

## Updating this inventory

When adopting or removing a tool, update the actual package/configuration
source first, then revise the relevant category and backlog status. Distinguish
declared, configured, optional and experimentally verified states. Do not record
private connection profiles, credentials, machine identities or local paths.

Sources: [Brewfile](../packages/Brewfile),
[macOS casks](../packages/Brewfile.cask),
[Scoop packages](../packages/scoop-packages.txt),
[mise configuration](../chezmoi/dot_config/mise/config.toml.tmpl),
[setup](setup.md), [integrations](tooling.md), and [README](../README.md).
