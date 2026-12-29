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
  shell --> apps["LazyVim · Yazi · lazygit · Harlequin · usql<br/>Edit, browse, review, query"]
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
| Editing and inspection | LazyVim/Neovim, Yazi, lazygit, Harlequin, usql | Work with code, files, Git, and databases in the terminal. |
| System monitoring | btop, fastfetch | Watch live system resources or see a quick system summary. |
| Disk space and cleanup | duf, dust, Mole (macOS) | Find space usage, then preview and manually run macOS cleanup when needed. |
| Consistent appearance | Tinty | Apply shared schemes to supported terminal and application configurations. |

## What dotfiles manages

This map shows what the repository installs or configures, not what's installed
or running on a particular machine. It shows representative tools; see the
source links below for the full package lists and configuration files.

```mermaid
flowchart LR
  dotfiles["chezmoi dotfiles"] --> both["Install + configure"]
  dotfiles --> install["Install only"]
  dotfiles --> config["Configure only"]
  both --> terminal["Terminal · Ghostty, Fish, tmux, Herdr"]
  both --> dev["Development · Neovim, Yazi, lazygit, mise"]
  both --> desktop["macOS · AeroSpace, Hammerspoon"]
  both --> agents["Agents · Pi and OMP integrations"]
  install --> packages["Examples · btop, hyperfine, OrbStack"]
  config --> editors["Examples · Vim, IdeaVim, OpenCode"]
```

| Tool or group | Installation source | Configuration source |
| --- | --- | --- |
| Ghostty, AeroSpace, Hammerspoon | [Homebrew casks](packages/Brewfile.cask) | [Ghostty](chezmoi/dot_config/ghostty), [AeroSpace](chezmoi/dot_aerospace.toml), [Hammerspoon](chezmoi/dot_hammerspoon) |
| Fish, tmux, Herdr, Zellij | [Homebrew formulas](packages/Brewfile) | [Fish](chezmoi/dot_config/fish), [tmux](chezmoi/dot_tmux.conf.local), [Herdr](chezmoi/dot_config/herdr), [Zellij](chezmoi/dot_config/zellij/config.kdl) |
| Neovim, Yazi, lazygit, mise | [Homebrew formulas](packages/Brewfile), [Windows Scoop packages](packages/scoop-packages.txt) | [Neovim](chezmoi/dot_config/nvim), [Yazi](chezmoi/dot_config/yazi), [lazygit](chezmoi/dot_config/lazygit), [mise](chezmoi/dot_config/mise) |
| SQLit (trial) | [uv install hook](chezmoi/run_onchange_after_11-install-sqlit.sh) | [DB catalog sync](tools/db-tools/README.md#sqlit), [keymap](chezmoi/dot_config/private_sqlit/keymap.json) |
| Chrome extensions (macOS) | [Chrome Web Store manifest](chezmoi/.chezmoidata/chrome.yaml) | Chrome-managed settings; see [setup](docs/setup.md#chrome-extensions-macos) |
| Pi, OMP | [npm globals (Pi)](packages/npm-global.txt), [Homebrew formulas (OMP)](packages/Brewfile) | [Agent integration hook](chezmoi/run_onchange_after_14-register-agent-integrations.sh.tmpl) |
| btop, hyperfine, OrbStack | [Homebrew formulas](packages/Brewfile), [Homebrew casks](packages/Brewfile.cask) | — |
| Vim, IdeaVim, OpenCode | — | [Vim](chezmoi/dot_vim), [IdeaVim](chezmoi/dot_ideavimrc), [OpenCode](chezmoi/dot_config/opencode) |

Update this map when the repository starts or stops managing installation or
configuration for a tool shown here.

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

- [Setup and security](docs/setup.md) — installation, platform notes, and recovery.
- [Migration guide](docs/migrate-managed-configs.md) — required for existing symlink installations.
- [Native-first constraints](docs/native-first-simplification.md) — repository-specific review rules.
- [Yazi plugin checklist](docs/yazi-plugins.md) — current choices, rejected behavior, and candidates.

The previous symlink-based bootstrap is preserved at the `pre-chezmoi` tag.
