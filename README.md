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

## Stack

| Layer | Tools |
|---|---|
| Terminal | Ghostty, Oh My Tmux, sesh |
| Shell | Fish, Nushell (optional), Zsh, Bash (Oh My Bash), PowerShell |
| Editor | LazyVim / Neovim; optional managed Vim profile for servers |
| Navigation | fzf, ripgrep, fd, Atuin, zoxide, Yazi |
| Git | lazygit, Delta |
| Database | Harlequin |
| Desktop (macOS) | AeroSpace, Hammerspoon, JankyBorders |
| Setup | chezmoi, Homebrew, Scoop, mise |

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
