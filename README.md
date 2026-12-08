# Dotfiles

One command to set up a reproducible, keyboard-driven development environment with [chezmoi](https://chezmoi.io).

`chezmoi apply` installs packages and runtimes, deploys configuration, and sets up integrations.

**Native tools first. Minimal customization. One coherent terminal workflow.**

## Highlights

- **Declarative setup** — Homebrew/Scoop packages, mise runtimes, and managed configuration.
- **Unified themes** — Tinty coordinates Ghostty, Herdr, Neovim, tmux, fzf, Yazi, Delta, and lazygit.
- **Ranked theme picker** — Fish family → variant selection (Base16/24) with GitHub Stars from [Radar](https://clang-engineer.github.io/radar/), color previews, and native tmux theme indicators.
- **Consistent navigation** — fzf file and content search, Atuin history, zoxide, and sesh.
- **Native-first configuration** — LazyVim, Oh My Tmux, and Oh My Bash, with upstream configuration preserved for comparison.
- **Public/private separation** — public configuration here; credentials and machine-specific secrets stay outside Git.

## How the tools fit together

```mermaid
flowchart LR
  setup["chezmoi + Homebrew/Scoop + mise<br/>Provision packages, runtimes, and config"] --> terminal["Ghostty<br/>Local terminal"]
  terminal --> session["tmux + sesh<br/>Persistent sessions and project switching"]
  terminal --> trial["Herdr<br/>Separate multiplexer trial"]
  session --> shell["Fish + fzf + Atuin + zoxide + navi<br/>Find files, recall history, choose commands"]
  shell --> apps["LazyVim · Yazi · lazygit · Harlequin<br/>Edit, browse, review, query"]
  session --> remote["SSH + xxh<br/>Opt-in isolated remote shell"]
  theme["Tinty<br/>Shared color schemes"] -.-> terminal
  theme -.-> apps
```

The diagram shows the local workflow, not a required install order. Herdr is
being evaluated alongside tmux, not replacing it; xxh is optional and does not
change the remote login setup. Other shells and Windows paths are documented in
[setup](docs/setup.md).

| Purpose | Tools | How they are used |
| --- | --- | --- |
| Repeatable environment | chezmoi, Homebrew/Scoop, mise | Manage configuration, packages, and language runtimes separately; keep secrets outside Git. |
| Sessions and remote work | tmux + Oh My Tmux, sesh, Herdr (trial), SSH + xxh | Keep local sessions, pick projects, trial alternative panes, or carry an isolated shell to a remote host. |
| Finding and recalling | fzf, fd, ripgrep, zoxide, Atuin, navi | Search files/content, jump to directories, recall history, and insert reviewable command templates. |
| Editing and inspection | LazyVim/Neovim, Yazi, lazygit, Harlequin | Work with code, files, Git, and databases in the terminal. |
| System inspection | duf, dust, btop, fastfetch | Check filesystem capacity, directory size, live resources, or a quick system summary. |
| Consistent appearance | Tinty | Apply shared schemes to supported terminal and application configurations. |

See the [tool inventory](docs/tool-inventory.md) for platform/status distinctions
and [integration notes](docs/tooling.md) for the actual bindings and setup.

## One-command setup

With Git, Homebrew and chezmoi installed on macOS/Linux:

```sh
chezmoi init --apply https://github.com/clang-engineer/dotfiles.git
```

To preview before applying, omit `--apply`, run `chezmoi diff`, then `chezmoi apply`.

Optional theme setup (macOS/Linux):

```sh
tinty sync
tinty apply base16-dracula
```

Windows support is scaffolded but not yet verified on a real machine. See [docs/setup.md](docs/setup.md) for prerequisites and platform-specific instructions.

## Design

Prefer built-in behavior, then official or widely adopted integrations, then minimal configuration. Write custom code only for a concrete need. Preserve upstream structure.

Use `.tmpl` only for chezmoi files that contain template actions; keep static configuration files untemplated.

Manage ordinary configuration as real files through chezmoi's home-mirror source.
Neovim, Vim, Hammerspoon and SOPS live under `chezmoi/`; use `chezmoi edit --apply`
to edit and deploy, and `chezmoi re-add` on a reviewed application-written file
(e.g. `lazy-lock.json`) to capture changes. Keep runtime and private data outside Git.
Use links only for shared resources or platform path aliases. Windows Neovim uses
an AppData alias to the managed `~/.config/nvim` directory (still unverified).
The Vim profile uses native Vimscript in `chezmoi/dot_vim/`; xxh packages its
`vimrc` and `config/` with pinned vim-plug and its own dashboard artwork.
Existing installations should follow the [migration guide](docs/migrate-managed-configs.md)
before updating.

Shared resources live in `assets/`, linked as a whole at
`~/.local/share/dotfiles/assets/`. xxh packages only the remote resources it
needs; local Vim and Neovim read the shared dashboard directory directly.

## Documentation

- [Setup and security](docs/setup.md) — installation, layout, identity, secrets, and recovery.
- [Optional portable remote shells](docs/setup.md#optional-portable-remote-shells-xxh) — opt-in xxh environment.
- [Tool integrations](docs/tooling.md) — themes, shell bindings, tmux, and upstream comparison.
- [Native-first simplification](docs/native-first-simplification.md) — project-specific constraints and the general review reference.
- [Neovim configuration](docs/neovim.md)
- [Hammerspoon configuration](docs/hammerspoon.md)
- [Vim local trial and xxh setup](docs/setup.md#local-vim-trial)
- [Terminal fonts](docs/terminal-fonts.md)
- [Tool inventory](docs/tool-inventory.md) — categorized current stack and workflow ownership.
- [Tool recommendations](docs/recommendations.md)
- [Devkit](https://github.com/clang-engineer/devkit) — general tool reference.

The previous symlink-based bootstrap is preserved at the `pre-chezmoi` tag.
