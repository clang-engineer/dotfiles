# Dotfiles Recommendations

Status reviewed on 2026-12-01. See [tool inventory](tool-inventory.md) for the categorized current environment. This distinguishes adopted tools from useful
future additions, not an installation plan. Adopt new tools only when the
corresponding workflow is needed. Actual integrations are documented in
[tooling.md](tooling.md).

## Current pattern

The configuration already has a strong, deliberately small foundation:

- chezmoi manages copied files, machine-local generated files, OS branches, and
  package installation; ordinary Neovim and Hammerspoon settings are managed
  files, with links reserved for shared assets and platform path aliases.
- Zsh uses native initialization instead of a framework, with fzf, Atuin, Yazi,
  zoxide, autosuggestions, and syntax highlighting.
- tmux uses Oh My Tmux, sesh, vim-tmux-navigator, resurrect, continuum,
  extrakto, tmux-fingers, tmux-sessionx, tmux-open, and tmux-vim-copy. `prefix + F`
  selects visible text with hints; `prefix + O` opens sessionx session/window search.
  `prefix + Tab` searches output with extrakto (`Tab` inserts, `Enter` copies).
  tmux-open opens/searches selections; tmux-vim-copy adds Vim-style selection
  transitions, text objects, yank policy, and multi-key motions.
- LazyVim already covers LSP, formatting, debugging, Git, SQL, Markdown, JVM and
  web development, Copilot, navigation, and editing helpers.
- Git uses lazygit and Delta; macOS window management uses AeroSpace and
  Hammerspoon; agent workflows use OpenCode, Claude, Codex, and CopilotChat.

The best additions are therefore tools that fill a missing layer. More pickers,
shell frameworks, editor explorers, Git UIs, or AI frontends would mostly create
overlap.

## Terminal navigation and fuzzy selection

The terminal workflow is easier to reason about when each tool has a distinct
role instead of treating fzf as a general-purpose file finder.

- **fzf** is the low-level fuzzy picker. Its shell integration provides `Ctrl-T`
  for inserting a selected path into the command line and `Alt-C` for choosing a
  directory and changing into it. Atuin takes over `Ctrl-R` in Zsh; PowerShell
  still uses PSFzf for history.
- **zoxide** is the preferred fast directory jumper for known or frequently used
  locations. This overlaps with fzf's `Alt-C`, so `Alt-C` is mainly useful when a
  directory must be discovered from a list rather than recalled by name.
- **Neovim/LazyVim pickers** are best when the search is part of an editing task.
  In particular, grep/search actions such as `<leader>sg` find text inside the
  project and lead directly into editing. Opening Neovim only to discover a file
  or path is unnecessary when no editing context is needed.
- **Atuin** owns `Ctrl-R` and structured shell-history search in Zsh. fzf remains
  installed as a generic selection primitive.
- **Yazi** covers visual filesystem exploration, preview, and file operations.
  It complements rather than replaces fzf: Yazi is a file manager, while fzf
  selects an item from a list.

The current Zsh workflow is therefore:

| Need | Preferred tool |
|---|---|
| Shell history | Atuin (`Ctrl-R`) |
| Jump to a familiar directory | zoxide (`z`, `zi`) |
| Browse/manage the filesystem | Yazi |
| Search while editing | LazyVim/Snacks pickers |
| Select from arbitrary CLI output | fzf |

`Ctrl-T` and `Alt-C` can remain available even if they are rarely used. They are
cheap fallback bindings, and keeping them does not require fzf to be a primary
user-facing workflow. The more important distinction is that fzf remains
infrastructure: commands such as `fd | fzf`, `rg ... | fzf`, `git branch | fzf`,
or `ps ... | fzf` can reuse the same picker whenever an ad-hoc selection is
useful.

## Adopted foundation and remaining follow-ups

### 1. ShellCheck, shfmt, and PSScriptAnalyzer

ShellCheck and shfmt are installed and run through the global Git hook.
PSScriptAnalyzer remains a Windows-only follow-up for the PowerShell setup scripts.

- ShellCheck catches quoting, portability, and shell-semantic errors.
- shfmt provides deterministic formatting for shell files.
- PSScriptAnalyzer provides PowerShell analysis and formatting.

These have the highest value because they verify the code that bootstraps a new
machine. They complement Stylua and clang-format rather than duplicate them.

### 2. prek

`prek` is a fast, single-binary runner compatible with pre-commit configuration.
It can run ShellCheck, shfmt, PSScriptAnalyzer, and typo checks without adding a
custom validation script. It also fits the existing uv and mise-based toolchain.

Already installed: the global hook runs ShellCheck, shfmt, and Stylua, then the
repository config adds JSON/YAML and whitespace checks. typos remains manual.
Add further checks incrementally; a slow hook system will be bypassed.

### 3. Atuin

Atuin adds structured shell history search by directory, exit status, duration,
and host, with optional encrypted synchronization. It is a meaningful upgrade
over plain history search for a cross-platform environment.

Already enabled in Zsh after fzf, so it owns `Ctrl-R`. PowerShell still uses
PSFzf. fzf remains for files, directories, and generic fuzzy selection. Review
history filters before enabling sync because command arguments can contain secrets.

### 4. Yazi

Yazi fills the terminal file-management gap and reuses tools already installed:
fd, ripgrep, fzf, zoxide, jq, and Nerd Fonts. It complements the Neovim explorer
by handling bulk filesystem work outside the editor.
Installed through Homebrew and Scoop; launch it directly with `yazi`.

### 5. watchexec

Already declared in the Brewfile. watchexec is a cross-platform primitive for
rerunning tests, formatters, generators, or development servers when files change.
It avoids accumulating language-specific watchers such as separate Node and Rust
watch tools.

## Workflow-dependent

### Neotest

Enable LazyVim's `test.core` extra only if running tests inside Neovim would be
used regularly. The current setup has DAP and Trouble but no integrated test
runner. Install adapters only for languages actively in use.

### LazyVim chezmoi extra

LazyVim's `util.chezmoi` extra adds template highlighting, a source picker, and
`ChezmoiEdit`. Its default assumes `~/.local/share/chezmoi`, while this repository
uses a custom source directory such as `~/dotfiles`; the source path must be
overridden.

### Mergiraf

Mergiraf is a syntax-aware Git merge driver. It complements Delta's diff display
and lazygit's UI by reducing structural merge conflicts. Add it if complex
rebases or conflict resolution are frequent.

### JankyBorders (macOS) — adopted

JankyBorders is installed only on macOS and started by AeroSpace. It adds
focused-window borders and integrates cleanly with AeroSpace.
It does not compete with AeroSpace layout management or Hammerspoon automation.
Prefer it over a full SketchyBar setup unless a desktop status bar is genuinely
needed.

### SketchyBar (macOS) — currently not used

SketchyBar can expose AeroSpace workspaces and other system state persistently in
the macOS menu bar. It appears to have been tried and removed previously, and the
current setup does not need it: the native menu bar remains intact, Hammerspoon
provides workspace feedback, and JankyBorders makes window focus visible.

Do not reintroduce SketchyBar just for aesthetics or workspace labels. It adds a
separate configuration, event/plugin scripts, icons/fonts, and another UI layer
to maintain. Reconsider it only if persistent workspace visibility becomes a
concrete problem that the existing AeroSpace/Hammerspoon feedback does not solve.

### lazydocker — installed

Already declared in the Brewfile. OrbStack provides the container runtime and
GUI. lazydocker is worthwhile only when Docker or Compose is used often enough to
benefit from a keyboard-driven terminal UI similar to lazygit.

### typos and hyperfine — installed

- `typos` is available for manual config and documentation checks; it is not in
  the global hook. Keep a small allow-list for product names and identifiers.
- `hyperfine` is available for reproducible command and build benchmarks, but is
  not a daily necessity.

### Other workflow-dependent candidates

- lazyjournal: server and container log browsing.
- k9s: Kubernetes operations when they become a regular workflow.
- rainfrog: interactive SQL browsing, only if it fills a gap in Harlequin.
- btop: interactive system monitoring.
- gh-dash: GitHub dashboard if the native gh workflow becomes cumbersome.
- Posting or ATAC: choose one if terminal HTTP API testing becomes frequent.

## 나중에 실험해볼 도구

2026-12-01 기록. 도입이 확정된 설치 계획이 아니라, 관심이 생겼을 때 하나씩
시도해볼 목록이다. 현재 chezmoi 기반 구성을 대체한다는 의미는 아니다.

- [ ] **[Nix](https://nixos.org/)** — 재현 가능한 패키지·개발 환경 실험.
- [ ] **[NixOS](https://nixos.org/)** — VM에서 선언적 OS 설정·복구 실험.
- [x] **[xxh](https://github.com/xxh/xxh)** — opt-in 원격 셸 구성을 도입했다. 실제 대상별 호환성은 추가 검증한다.

## Exploration backlog (2026-12-01)

These are research/trial candidates, not automatic installation requests.
Prefer one tool for each recurring workflow; use the existing stack as the
baseline and keep experiments isolated from daily setup.

| Area | Candidate | Priority / reason |
| --- | --- | --- |
| Interactive HTTP API | [Posting](https://github.com/darrenburns/posting), ATAC | High; test keyboard-driven request workflows; choose one |
| HTTP regression tests | [Hurl](https://github.com/Orange-OpenSource/hurl) | High if repeated API checks need versioned assertions; complements interactive clients |
| System monitoring | [btop](https://github.com/aristocratos/btop) | Medium; interactive CPU/memory/process diagnostics |
| Process/port provenance | [witr](https://github.com/pranshuparmar/witr) | Conditional; trace a process or occupied port to its parent, launchd service, tmux session, or container when existing `ps`/`lsof` output is insufficient. macOS permissions and SIP can limit attribution; no installation planned. |
| Log exploration | [lnav](https://github.com/tstack/lnav), lazyjournal | Medium; compare interactive file logs versus journal-oriented workflow; tailspin already highlights log streams |
| JSON browsing | [jless](https://github.com/PaulJuliusMartinez/jless) | Medium; interactive navigation, complementary to jq |
| YAML processing | [yq](https://github.com/mikefarah/yq) | Medium; structured transformations when scripts need them |
| Kubernetes | [k9s](https://github.com/derailed/k9s) | Conditional on regular Kubernetes operations |
| Git merges | [Mergiraf](https://mergiraf.org/) | Conditional on recurring syntax-related merge conflicts |
| GitHub dashboard | gh-dash | Conditional; existing gh is the baseline |
| Database TUI | rainfrog | Low; evaluate only if Harlequin has a concrete gap |
| Reproducible builds | [Nix](https://nixos.org/) | High learning value; try separately from the current setup |
| Declarative OS | [NixOS](https://nixos.org/) | After Nix fundamentals; experiment in a VM |
| Shell toolkit | [X-CMD](https://github.com/x-cmd/x-cmd) | Research only; evaluate its modules/catalog before installing |

Suggested exploration: Posting/Hurl for API work; lnav/btop for operations;
jless/yq for structured data; Nix and then NixOS for a deeper architectural
learning path. Skip any candidate without a recurring need.

### Existing integration and verification follow-ups

- xxh: verify remote Linux architecture, executable dependencies, first deployment,
  redeployment, and isolation; do not assume local Fish version compatibility.
  - Editor policy: use server-installed Vim only; no bundled Neovim/LazyVim
    or editor-selection flag.
- Tinty: reconcile the Harlequin integration description in tooling.md with the
  existing native-theme-selection hook (native theme or Textual light/dark
  fallback, not exact palette generation).
- Windows: verify actual bootstrap, aliases, PSFzf and package installation;
  add PSScriptAnalyzer if maintaining PowerShell scripts.
- Neovim: assess Neotest and the chezmoi extra only when the workflow warrants them.
- AI agents: check managed config versus package provisioning and document manual
  prerequisites where appropriate.
- Keep setup and theme changes out of active work sessions unless needed for
  the task; record non-urgent experiments here instead.

## Rankings-based review (2026-12-06)

Compared the 34 collected categories in [Rankings](https://clang-engineer.github.io/rankings/) ([data](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/data/rankings.json)) against the Brewfile and documented inventory. This is a recommendation snapshot, not a live installation audit or an installation request. Stars are snapshot values, not quality scores.

| Priority | Candidate | Stars | Distinct workflow |
| --- | --- | ---: | --- |
| S | [Posting](https://github.com/darrenburns/posting) | 12,674 | Interactive HTTP API testing |
| S | [lnav](https://github.com/tstack/lnav) | 10,838 | Server and application log exploration |
| S | [btop](https://github.com/aristocratos/btop) | 35,659 | Interactive resource/process monitoring |
| A | [yq](https://github.com/mikefarah/yq) | 16,462 | YAML transformations for configuration automation |
| A | [VisiData](https://github.com/saulpw/visidata) | 9,516 | Interactive tabular data exploration |
| A | [oha](https://github.com/hatoo/oha) | 10,832 | HTTP load testing, complementary to hyperfine |
| A | [dive](https://github.com/wagoodman/dive) | 54,796 | Docker image layer analysis, complementary to lazydocker |

S = first trials when the workflow is needed; A = useful complementary tools; B = conditional experiments. Do not install everything automatically.

| Ranking category | Existing baseline | Recommendation |
| --- | --- | --- |
| Terminal Emulators | Ghostty | Keep |
| Terminal Multiplexers | tmux | Keep |
| Shells | Fish, Zsh, Bash, PowerShell | Keep |
| Shell Prompts | Starship | Keep |
| Command Help | tlrc, Navi | Keep |
| Terminal Editors | Vim, Neovim | Keep |
| Terminal File Managers | Yazi | Keep |
| CLI Search & Navigation | fzf, fd, rg, zoxide | Keep |
| File & Text Utilities | bat, eza, tree, duf, dust | sd (conditional) |
| Data Processing | jq, DuckDB | yq, VisiData |
| Git Tools | lazygit, Delta, gh | forgit (B) |
| CLI Database Clients | Harlequin, psql | SQLit (B; comparison only) |
| CLI HTTP & API Clients | curl | Posting |
| Terminal System Monitors | fastfetch | btop |
| Log Viewers & Analyzers | tailspin (stream highlighting) | lnav (interactive exploration) |
| Container TUI | lazydocker | dive; k9s if Kubernetes is recurring |
| System Package Managers | Brew, Scoop | Nix (learning) |
| Development Environment Managers | mise, uv | Keep |
| Dotfiles Managers | chezmoi | Keep |
| Window Managers | AeroSpace | Keep |
| Developer Color Themes | Tinty-managed themes | Keep |
| Task Runners | mise tasks | Keep |
| Benchmarking | hyperfine | oha |
| Secret Management | SOPS, age | Keep |
| Browser Automation | No primary tool confirmed | Playwright, agent-browser (B) |
| AI Coding Agents | Codex, Claude, OpenCode | Keep |
| AI Agent Ecosystem | Serena, Context7 | Keep |
| Neovim Plugins | LazyVim | Neotest (conditional) |
| Tmux Plugins | TPM, sesh, extrakto | Keep |
| Yazi Plugins | DuckDB/ouch-related setup | rich-preview.yazi (B; check overlap) |
| fzf Ecosystem | fzf, Navi, zoxide | forgit (B; check overlap) |
| Zsh Plugins | fzf-tab and existing extensions | Keep |
| Fish Plugins | Existing Fish setup | done, autopair (conditional) |
| Other Shell Plugins | Bash extensions | Keep |

Prioritize API development, operational diagnostics, and data analysis over additional terminal infrastructure. Check existing configuration and actual usage before adoption. Nix/NixOS remain isolated learning experiments, not replacements for chezmoi.

## AI agent and MCP usage

Keep the MCP set deliberately small. MCP tools add their tool definitions and
results to the model context, so enabling more servers is not free even when a
given tool is never called.

- **Serena** is for repository-aware code exploration: symbols, references, and
  structure. Its MCP overhead can be worthwhile because it can avoid reading
  large numbers of unrelated source files.
- **Context7** is for targeted external library and API documentation. Prefer it
  when implementation depends on current framework or library behavior instead
  of making the model infer APIs from memory.
- Judge MCP efficiency by **total task context**, not by the tool-schema overhead
  alone. A small up-front cost is acceptable when it materially reduces repeated
  grep, file reads, or documentation retrieval.
- Keep high-value tools such as Serena and Context7 available when they are used
  regularly; enable narrower GitHub, database, browser, or other MCP integrations
  only when the task actually needs them.
- Do not collect MCP servers simply because they are available. More tools mean
  more context pressure, more overlapping capabilities, and more choices for the
  agent to navigate.

The practical rule is: **prefer a small set of MCP tools that reduce exploration
work over a large general-purpose tool catalog.**

## Do not add without a concrete need

- Zellij: replaces the established tmux, Oh My Tmux, and sesh workflow.
- broot, nnn, or ranger: choose one terminal file manager; Yazi is the best fit.
- direnv: mise already covers project activation and environment management.
- just or Task: mise tasks can provide shared task entry points if needed.
- More Neovim pickers, explorers, or Git UIs: Snacks, Trouble, grug-far, and
  lazygit already cover these workflows.
- More AI wrappers: OpenCode, Claude, Codex, and CopilotChat already overlap.
- Large Hammerspoon Spoon collections or SketchyBar: higher maintenance than the
  focused automation currently used.

## Existing gaps to fix before adding plugins

- `kotlin-debug-adapter` and `~/bin/vsql` are referenced by LazyVim but are not
  provisioned by the public package manifests.
- OpenCode and Codex have managed configuration or wrappers but are not declared
  in the Brew or Scoop manifests.
- Scoop now declares `bat` and `eza`; verify that PowerShell aliases and actual installation work on Windows.
- Windows support is still documented as scaffolded and has not been verified on
  a real machine after the chezmoi migration.

## Suggested follow-up order

1. Verify the scaffolded Windows setup on a real machine.
2. Add PSScriptAnalyzer when maintaining the Windows scripts actively.
3. Resolve missing tools only for workflows actually in use.
4. Add workflow-dependent tools only after a concrete need appears.
