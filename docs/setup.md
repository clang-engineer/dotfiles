# Setup Guide

## Prerequisites

- macOS or Linux: install Homebrew, then chezmoi:

  ```sh
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  fi
  ```

- `brew install chezmoi`
- Windows: enable Developer Mode for symlink creation, then run
  `winget install Git.Git twpayne.chezmoi`


## 1. Initialize chezmoi (machine-local, once)

For a fresh machine, clone, initialize and apply in one command:

```sh
chezmoi init --apply https://github.com/clang-engineer/dotfiles.git
```

To preview before applying, omit `--apply` and continue to step 2. The default checkout is under `~/.local/share/chezmoi` on Unix.

For a custom checkout location, use the manual alternative:

```sh
git clone https://github.com/clang-engineer/dotfiles.git ~/dotfiles
chezmoi init --source ~/dotfiles
```

> This runs `.chezmoi.toml.tmpl`, which **prompts once for your git name/email**
> (stored as `.gitName` / `.gitEmail`, used by `create_dot_gitconfig.local.tmpl`)
> and derives `sourceDir` from where you cloned via `{{ .chezmoi.sourceDir | dir }}`
> — so there's nothing to hardcode per machine.
>
> `.chezmoiroot` scopes the source root under `chezmoi/` (so `.chezmoi.sourceDir`
> is `<repo>/chezmoi` and `dir` strips it back to the repo root); docs, packages,
> and scripts are automatically excluded from chezmoi's targets.

## 2. Apply

Skip this step if you already used `init --apply` successfully.

```sh
chezmoi diff     # preview what will change
chezmoi apply    # link, copy, install, and generate in one pass
```

> **Skipping the slow parts.** `chezmoi apply` also installs packages and mise
> runtimes automatically. Oh My Tmux installs TPM plugins when tmux launches.
> To place configs only and defer scripts, run `chezmoi apply --exclude=scripts`,
> then a plain `chezmoi apply` later. Package and runtime installation is the
> slowest part. Steps 7–8 are optional; run them anytime.

What `chezmoi apply` runs, in order — file placement (source→target, managed vs
symlink) is documented in the [managed files](#how-it-works) table as the source
of truth. This section lists only the scripts that run:

### Scripts (run\_)

| Script | Action |
|---|---|
| `run_once_before_00-migrate-claude-home.sh` | migrate the legacy Claude symlink (macOS/Linux) |
| `run_onchange_after_05-brew-bundle.sh` | install Homebrew formulae and macOS-only casks |
| `run_onchange_after_06-install-yazi-plugins.sh` | restore locked Yazi plugins from `package.toml` (macOS/Linux) |
| `run_after_07-chrome-extensions.sh.tmpl` | generate missing Chrome Web Store extension descriptors (macOS) |
| `run_onchange_after_10-install-shell-tools.sh` | install mise runtimes (macOS/Linux) |
| `run_onchange_after_11-build-db-tools.sh` | build db-catalog, db-password, and sqlit-sync directly into ~/.local/bin; retire owned legacy binaries/wrappers (macOS/Linux) |
| `run_onchange_after_11-install-sqlit.sh` | install the pinned Vertica-enabled SQLit trial using uv (macOS/Linux); no connection sync or tunnel startup |
| `run_onchange_after_12-install-npm-global.sh` | install global npm CLIs (macOS/Linux) |
| `run_onchange_after_13-install-agent-tools.sh` | install Graphify CLI and shared skills (macOS/Linux) |
| `run_onchange_after_14-register-agent-integrations.sh.tmpl` | register Graphify, RTK, Context7, and Ponytail for Pi and OMP (macOS/Linux) |
| `run_onchange_after_15-windows-install.ps1` | install Scoop packages and mise runtimes (Windows) |

> Required dependency or install failures stop the apply instead of being recorded
> as successful. Fix the reported problem and retry `chezmoi apply`; successful
> unchanged `run_onchange` scripts do not rerun. Removing an integration command stops future
> installs but does not uninstall an existing Pi package or OMP plugin; use the
> respective native removal command when retiring one.

### Chrome extensions (macOS)

Chrome itself is installed by the existing Homebrew cask. Manage desired Chrome
Web Store extensions in [chrome.yaml](../chezmoi/.chezmoidata/chrome.yaml).
Use the extension ID shown in its Web Store URL or in `chrome://extensions`.
Each apply creates any missing `<id>.json` descriptor in
`~/Library/Application Support/Google/Chrome/External Extensions/`.
Chrome fetches the extension from its official update service and may require
the user to confirm activation; the hook does not launch Chrome, force-install
extensions or modify browser profiles. See the
[official installation documentation](https://developer.chrome.com/docs/extensions/how-to/distribute/install-extensions).

Descriptors that already exist are left untouched. To retire an extension,
remove it from the manifest, inspect and manually remove its corresponding
descriptor if present, and uninstall it in Chrome if still installed.
The hook deliberately does not delete descriptors or manage extension settings
and credentials. The reference candidates in `plans/tool-evaluation.md` are
not an installation list.

### Agent tool connections

| Layer | Where it lives | How the agent uses it | Examples |
|---|---|---|---|
| Instructions and skills | `AGENTS.md` or a discovered `SKILL.md` directory, often `~/.agents/skills/` | Reads guidance when relevant; a skill may also include scripts and references | unslop-anything, OpenSpec skills |
| Shared CLI | Installed once on `PATH` | Runs a shell command; instructions or a skill tell the agent when to use it | `agent-browser`, `graphify`, `rtk`, `openspec` |
| Agent integration | Pi package/extension or OMP plugin/extension, registered per agent | Adds internal tools or automatic behavior | Context7 lookup, RTK command rewrite, Graphify guard, Ponytail rules |

A hook is **event-triggered behavior**, configured by an integration or an
agent's native hook settings, not a fourth installation layer. MCP is another
way to expose an internal tool. A product can
span layers: Graphify has a CLI, a skill, and a guard; RTK has a CLI and
agent-specific command rewriting. `pi list` shows Pi packages, not shared CLIs
or every discovered skill. The installer scripts own registration; Pi and OMP
own the resulting machine-specific settings and caches.

OMP comes from the `can1357/tap/omp` Homebrew formula; no separate npm OMP
installation is needed. RTK comes from the Brewfile. The agent-tools step
installs `graphifyy` in an isolated `uv tool` environment and installs shared
skills (preserving an existing Graphify skill). Both Pi and OMP discover
Graphify and Impeccable in `~/.agents/skills/`; the customized Graphify source
lives in the private `secrets/agents/skills/` repository and is linked there
by its setup. The next script groups each tool's Pi and OMP registration
together; it includes the tool installer's checksum, so changing the installer
reruns registration. If OMP is absent, its integrations are skipped.
Because these are `run_onchange` scripts, installing OMP later does not rerun
registration automatically; rerun the registration script from this repository
after installing it. Pi keeps its default preferences and shared
instructions/skills. Registration uses `pi install` for Context7 and Ponytail;
Pi owns its settings and package cache.
It does not restore the old Pi-only package bundle, prompts, or UI settings.
The installer places [unslop-anything](https://github.com/erkamyaman/unslop-anything)
4.0.0 in `~/.agents/skills/` for both Pi and OMP. It is a shared skill, not
a Pi-only `git:` package or an OMP plugin; its detector hook is not enabled.
On macOS/Linux, chezmoi also deploys a pinned [Hallmark](https://github.com/Nutlope/hallmark)
skill for Pi only. Use `/skill:hallmark <brief>` for a new landing page;
Impeccable remains the default for UI work. Hallmark is not selected automatically,
and its hooks and browser dependencies are not installed by chezmoi.
`agent-browser` is a shared CLI, not
a Pi extension; the shared instructions select it when no built-in browser is
available. Use an isolated session and standalone headless shell, not the user's Chrome.
The integrations become active in a new Pi or OMP session. OMP exposes the skill
as `/skill:graphify`; it appears in `omp skill list`, while the guard appears
in `omp plugin list`. RTK is an OMP extension, not a Graphify plugin. RTK filters
CLI output, not OMP's dedicated file/search tools; use
`rtk bypass <command>` for the full output. Graphify is **local CLI**, not the
hosted Graphify account/MCP service. In sensitive repositories use
`graphify extract . --code-only` and `graphify cluster-only . --no-label` rather
than asking `/skill:graphify` to run the full pipeline, which may send document
content through the configured model. `graphify-out/` can contain source content;
this repository ignores it; other repositories need their own ignore or storage
policy.
Do not register the optional Graphify git hook or send private graphs to a host.

Registration installs the official
[Context7 Pi extension](https://github.com/upstash/context7/tree/master/packages/pi)
(`@upstash/context7-pi`, pinned to 0.2.0) through Pi. Ponytail uses its
[official Pi package](https://github.com/DietrichGebert/ponytail/blob/main/INSTALL.md#pi-agent-harness)
and [OMP marketplace integration](https://github.com/DietrichGebert/ponytail/blob/main/INSTALL.md#oh-my-pi-omp).
Pi installs the current Git revision; OMP installs the marketplace release on
first setup, preserving existing registrations and installations on repeat runs.
OMP owns the generated plugin manifests and caches under `~/.omp/`; chezmoi
owns the provisioning script, not copies of those machine-specific files.
The verified combination is OMP 18.16.0, Context7 0.2.0 and Ponytail 5.3.3;
new Ponytail installations use the release currently offered by its marketplace.
Start a new Pi or OMP session after installation: Context7 supplies documentation
lookup tools and the `context7-docs` skill; Ponytail injects its default `full`
ruleset and supplies review/audit skills. Do not also register Context7 MCP,
which would duplicate the documentation tools. Context7 recommends an optional
`CONTEXT7_API_KEY` for higher limits; keep it in private secrets, never here.
Documentation queries go to Context7's hosted API.

OpenSpec comes from the Brewfile. The same installer uses a disposable project
to install its seven core workflow skills globally, without initializing this
dotfiles repository. It also installs Impeccable's official shared skill using
its Codex provider into `~/.agents/skills/`, with hooks disabled and telemetry
off. The installer version is pinned; its downloaded skill release is not fully
pinned. Pi and OMP discover these shared skills directly. Both read
`secrets/agents/AGENTS.md` through their own `~/.pi/agent/AGENTS.md` and
`~/.omp/agent/AGENTS.md` links; that one file selects Impeccable and OpenSpec
workflows for both agents. Chezmoi does not manage OMP's `config.yml`: deleting
its former modifier leaves existing values in place and stops overwriting
future OMP changes.

Matt Pocock's `grill-me`, `grilling`, `retro`, and `writing-for-agents` skills
are installed globally for Pi and discovered by OMP. Their upstream entrypoints
may refer to a Skill tool that OMP does not expose; the shared instructions
read the companion skills directly. Start a new Pi or OMP session to load the
shared instructions. This is agent-guided selection, not an automatic edit
hook; neither tool replaces runtime verification.

Mole is a macOS-only CLI installed through the Brewfile. Run `mo analyze` to
inspect disk usage and `mo clean --dry-run` to review candidates before
manually choosing any cleanup. `mo clean`, `mo purge`, and `mo installer`
permanently delete files; `chezmoi apply` never invokes them. Mole does not
replace Docker volume cleanup or the manual review of Outlook profiles; handle
those separately. See the
[Mole cheatsheet](https://clang-engineer.github.io/reference/tools/mole/)
for command patterns and safety boundaries.

> Edit managed configs with `chezmoi edit --apply <target>` (edit source + apply
> immediately). Neovim, Hammerspoon, Vim and Claude configuration are managed
> as real files. Existing symlink installations must follow the
> [migration guide](migrate-managed-configs.md) before switching.

### Shell initialization

Edit each shell's own source file for aliases, environment variables, editor
selection, connection-config paths, and compiler flags:

| Shell | Source |
| --- | --- |
| Fish | `chezmoi/dot_config/fish/config.fish.tmpl` |
| Bash | `chezmoi/dot_bashrc.tmpl` |
| Zsh | `chezmoi/dot_zshrc.tmpl` |
| PowerShell | `chezmoi/Documents/PowerShell/profile.ps1` |

These small values are deliberately explicit in each profile rather than
generated from shared data. Update the relevant profiles together when a
change should apply across shells. Bash, Zsh, and Fish retain templates for
platform branches and shared fzf initialization; PowerShell is a static file.

Zsh reuses `HOMEBREW_PREFIX` when it matches the selected Homebrew executable;
custom paths, function overrides, and aliases retain prefix discovery.
PowerShell imports PSReadLine 2.2+ without forcing a reload of an already
loaded module, then applies the configured history predictions.

### Local fzf configuration

Edit `chezmoi/dot_config/fzf/` for the local Bash, Zsh, and Fish search behavior:

| Source | Purpose |
| --- | --- |
| `options` | Global fzf appearance, including completion and history pickers |
| `file-command` | File search command shared by initial search and toggle reloads |
| `ctrl-t-options.tmpl` | Ctrl+T layout, preview, key bindings, hidden/ignored toggles, and macOS clipboard action |

Chezmoi renders `ctrl-t-options` as native fzf option text. The shared shell
bridge reads these files from `~/.config/fzf/` at startup and connects them to
the native widgets; it does not own the picker options. After changing the
source, apply the whole fzf directory and start a new shell. Ctrl+T options
remain separate from global options so other pickers keep their own behavior.

### Local Yazi keymaps

Plugin selection and rejected candidates are tracked in the
[Yazi plugin checklist](yazi-plugins.md); the locked installed set remains in
`chezmoi/dot_config/yazi/package.toml`.

In `chezmoi/dot_config/yazi/keymap.toml`, `m` saves a bookmark and the backtick
key opens bookmark jumps. The default `v` selects a range and `V` deselects a
range.

`f` retains Yazi's default list filter without automatically entering a directory.
`p` runs `smart-paste`: paste into the hovered directory, or into the current
directory when hovering a file or when the directory is empty. `P` retains the
upstream overwrite-paste behavior.

`T` maximizes/restores the preview pane. Large images can be opened in an
external image viewer when the built-in preview is too small.

`mime-ext` detects MIME types from names/extensions. Unknown local names and
extensions fall back to `file(1)`; known but misleading extensions can still
produce inaccurate MIME types. Plugin versions and hashes are locked in
`package.toml`; the existing installation hook restores them and applies the
bookmarks/DuckDB compatibility patches.

MIME providers are registered declaratively in `yazi.toml` (with directory MIME
handling preserved), rather than using the upstream setup helper that does not
activate them on the installed stable Yazi 26.9.1 API.

### Local Lazygit configuration

Lazygit's base `config.yml` is managed as static YAML: under
`~/.config/lazygit/` on Linux and `~/Library/Application Support/lazygit/` on
macOS. Edit the corresponding source file in `chezmoi/`; `chezmoi apply`
replaces the whole file rather than merging individual settings.

The base configuration includes Delta, side-by-side Delta, and raw Git
rendering, but no color overrides. Tinty owns custom colors: when its generated
`lazygit.yml` exists, the shell loads it after the base configuration through
`LG_CONFIG_FILE`. Without that file, Lazygit uses its built-in theme defaults;
theme fields not supplied by Tinty also retain Lazygit's defaults.

### Network profile switching (optional)

On macOS, chezmoi installs `~/.local/bin/net`. Network profiles are **not**
included in this repository: the private setup links
`${XDG_CONFIG_HOME:-$HOME/.config}/network/profiles` to its own profile
directory. Each runnable profile needs `config.env` and `routes.conf`;
`hosts.conf` is optional. Profile names are directory names, not built-in
choices, and the command works from any current directory.

```sh
net my-profile private  # default: configured Wi-Fi, static IP, DNS, routes, hosts
net my-profile public   # configured Wi-Fi, DHCP, DNS, remove routes and hosts block
```

Search `network` in Navi to choose either transition. Profile completion reads
only runnable profiles from `${XDG_CONFIG_HOME:-$HOME/.config}/network/profiles`.

The macOS command asks for the **macOS login account's** sudo password before
changing network settings. It reports a verified private connection only when
the first non-comment entry in `hosts.conf` is reachable on TCP port 443;
otherwise it reports configuration applied without claiming connectivity.
Public mode reports settings applied, not verified internet access.

On Windows, chezmoi installs `~/.local/bin/net.ps1` (not the macOS `net` shell
command). Use Windows PowerShell or PowerShell 7:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$HOME/.local/bin/net.ps1" my-profile public
```

The Windows command uses the same profile directory convention: `$env:XDG_CONFIG_HOME`
if set, otherwise `$HOME/.config`. Windows Wi-Fi requires an existing saved
Windows WLAN profile for the configured SSID: `netsh wlan connect` cannot take
a Wi-Fi password, and this script does not install credentials. The command
requests UAC elevation when required. Windows reports settings applied without
claiming that a private host or internet connection is reachable.

## 3. Packages and runtimes

`chezmoi apply` installs package manifests and the Node/Java versions declared in
`~/.config/mise/config.toml`. mise also installs Ruby on macOS/Linux; Windows uses
Scoop Ruby because mise's Ruby backend is Unix-only. Linux skips the macOS cask
manifest and JankyBorders. The DB launcher is currently macOS/Linux-only; Windows
skips its build hook and wrapper. The Windows PowerShell installer is only the
bootstrap mechanism; installed CLI tools are available from PowerShell, Git Bash,
cmd, and IDE terminals through PATH.

Windows installs `bat` and `eza` for the shared `cat`/`ls` aliases. The PowerShell
profile initializes the already-installed Starship prompt after local secrets,
only when input and output are attached to a terminal.

The Scoop manifest keeps only `mingw` for C/C++: its
[package definition](https://github.com/ScoopInstaller/Main/blob/master/bucket/mingw.json)
provides GCC/G++, GDB, and make, while the separate
[`gcc` package](https://github.com/ScoopInstaller/Main/blob/master/bucket/gcc.json)
overlaps the compiler and adds another toolchain `bin` directory to PATH.
The installer does not uninstall packages removed from the manifest; existing
Windows machines with both toolchains still need manual cleanup after checking
which compiler their projects use.

On macOS/Linux, the `tldr` command comes from Homebrew's `tlrc` formula (the old
`tldr` formula is unavailable). If an older checkout fails with “No available
formula with the name tldr”, update the checkout and rerun `chezmoi apply`.

The Brewfile declares `tldr` as a conflict, so Homebrew Bundle unlinks the legacy
formula before installing `tlrc`; it does not uninstall it or overwrite files.
If a previous attempt already installed `tlrc` but failed to link it, the
`--no-upgrade` run skips that install-time conflict handling. Repair the links
once, then retry the apply:

```sh
brew unlink tldr
brew link tlrc
tldr --version
chezmoi apply
```

### Nushell (optional)

The Brewfile installs `nushell` for occasional structured-data exploration;
Fish remains the everyday and login shell. From Fish, run `nu` (not `exec nu`),
inspect data in Nu, then run `exit` to return to the same Fish session:

```nu
nu
ls | where type == file | sort-by size -r | select name size
exit
```

Nushell does not read Fish startup files. Fish aliases, prompt, secrets imports,
and shell integrations do not automatically load in Nu; commands already on
`PATH` remain available. Keep shell-specific configuration separate rather than
copying the whole Fish setup for occasional use. For Nu's table/record syntax
and aliases, see the [Nushell cheatsheet](https://clang-engineer.github.io/reference/tools/nushell/).

### Bash interactive shell (Oh My Bash)

The Bash configuration uses [Oh My Bash](https://github.com/ohmybash/oh-my-bash)
wholesale for its core defaults, with the `bash-preexec`, `git`, `sudo`,
`colored-man-pages`, `fzf`, and `zoxide` plugins, `general` aliases, and system
completion. Chezmoi
owns the commit-pinned archive at `~/.oh-my-bash`; OMB self-update
is disabled and its theme is empty so Starship remains the prompt.

Use **Bash 4.3+**. The Brewfile installs modern Bash and
`bash-completion@2`, as well as the external CLI dependencies; the configuration
does not install them at shell startup. macOS `/bin/bash` 3.2 is not supported
by this complete setup: it prints a diagnostic and returns before OMB/plugins
load. Launch the Homebrew `bash` from PATH instead. On Linux, upgrade Bash if
needed. With Linuxbrew, `.bashrc` loads Homebrew's native
`$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh` when available before OMB.
Without Homebrew, install the distribution's `bash-completion` package so
OMB's `system` provider can load `/etc/bash_completion` or
`/etc/profile.d/bash_completion.sh`.

For an existing configured machine, preview and apply only Bash's framework,
ordinary Tab plugin, and startup file without running installers or touching
Fish/Zsh startup files:

```sh
chezmoi diff --recursive --exclude=scripts \
  ~/.oh-my-bash ~/.config/bash ~/.bashrc
chezmoi apply --recursive --exclude=scripts \
  ~/.oh-my-bash ~/.config/bash ~/.bashrc
bash
```

These commands do not install missing packages, change the login shell, or
update existing tmux panes. The shared `~/.local/bin/rg-fzf` helper and rendered
`env_unset` shell function come from the normal full setup. Back up
any previous local `~/.oh-my-bash` customizations first: the archive is an exact
managed tree, so apply can remove files not present upstream. Do not run OMB's
`install.sh` or updater; change the archive revision in
`.chezmoiexternal.toml`. Missing OMB produces a visible startup error,
not a partial fallback.

Ctrl+T stays with OMB's fzf integration; Ctrl+F stays with the managed `rg-fzf`
widget, ordinary Tab stays with the pinned lincheney plugin, and Atuin loads
after OMB/fzf to own Ctrl+R. OMB's first plugin, `bash-preexec`, loads its bundled
backend so Atuin also records commands; there is no separate hook installer.
The backend removes Bash's leading-space history exclusion, so do not rely on
a leading space to hide secrets from history. Shared aliases override OMB's
aliases, mise and
Windows shims remain, and the existing tmux/JetBrains guard is retained.
OMB itself does not provide autosuggestions or syntax highlighting (it is not
ble.sh), nor does it install the external CLI tools.

Oh My Bash changes interactive Bash behavior: `noclobber` requires `>|` for deliberate overwrites, and its directory/glob options, `cd` wrapper, aliases, and history policy use upstream defaults.

### Local Vim trial

The Vim profile is shared by local Vim and optional xxh sessions;
`vim` and `nvim` remain separate commands.

**Before switching from the previous whole-directory Vim symlink:** close Vim.
If `~/.vim` is a symlink to this repository's `vim/`, verify its destination
with `readlink ~/.vim`, then unlink only the symlink with `unlink ~/.vim`.
Do not delete the repository or its runtime data. After applying, copy any
desired old `plugged/`, `undo/` and generated colors from the repository into
the new real `~/.vim/` directory, without overwriting newer data.

If `~/.vim` is already a real directory, keep it. Back up any existing
`vimrc` and `config/` before replacing legacy links with managed files; leave the remaining
runtime directories in place. See the [migration guide](migrate-managed-configs.md).

Preview and apply only the managed Vim targets:

```sh
chezmoi diff --recursive ~/.vim ~/.local/share/dotfiles/assets
chezmoi apply --recursive ~/.vim ~/.local/share/dotfiles/assets
```

In Vim, run `:PlugInstall` once. Plugins live under `~/.vim/plugged` and
require Git and access to GitHub. `:PlugUpdate` updates them later. Vim reads
`~/.vim/vimrc` when there is no `~/.vimrc`; if you already have a `~/.vimrc`,
review it before opting into this profile. The mappings are listed in
[Vim in xxh](#vim-in-xxh). Edit the shared [`chezmoi/dot_vim/vimrc`](../chezmoi/dot_vim/vimrc)
entry point and its [`chezmoi/dot_vim/config/`](../chezmoi/dot_vim/config/) files by responsibility:
- `config/`: Vim-native options and mappings, editing, window management and
  blog workflow. `plugins.vim` declares installed plugins and options that
  must be set before `plug#end()`, including simple mappings where appropriate.
- `config/plugins/`: integration settings and mappings grouped by plugin or
  workflow (NERDTree, Airline, Startify, fzf, WhichKey, buffers, Git, Markdown and LSP).
- `autoload/`: substantial callable implementations, using direct feature
  namespaces (`nerdtree_ext/`, `buffers.vim`, `windows.vim`, `fzf_ext.vim`).
  Keep small private helpers with their configuration.

The entry point loads `options.vim`, then `plugins.vim` inside the
`plug#begin()`/`plug#end()` interval. After theme setup, the same loader
sources remaining root config files followed by `config/plugins/*.vim`, in
filename order within each group. NERDTree initialization remains guarded in
`config/plugins/nerdtree.vim`; its options are configured before plugin loading.
Other extension functions
load when invoked by NERDTree; no custom module loader or separate package is
needed. Chezmoi and xxh deploy the managed `autoload/` files recursively. Vim's own `plugin/`, `ftplugin/`, `syntax/` and `after/` loading
remains separate; do not source all plugin scripts manually. The project Vimrc
contains no chezmoi template syntax or xxh detection. Local `~/.vim/` is a real
directory: `vimrc`, `config/` and `autoload/` are managed files. Local artwork is read from
`~/.local/share/dotfiles/assets/dashboard/`; no separate Vim dashboard link is needed.
The pinned vim-plug manager is downloaded into `~/.vim/autoload/plug.vim` using a native chezmoi external
with a SHA256 checksum. Downloaded plugins, undo history, and Tinty output
remain in the local directory, outside Git. The Vim entry point uses its
runtime root and `after/` directory in `runtimepath`. The actual profile remains
first, and plugin installations keep their
existing location. To update the manager, change its
external manifest rather than using `:PlugUpgrade`; `:PlugUpdate` remains
available for plugins. xxh's local build copies the managed Vim `vimrc`, `config/`, `autoload/` and the
same pinned vim-plug manager into its package, selecting its artwork during
packaging rather than through Vim configuration. Local Vim discovers `~/.vim/vimrc`;
xxh points Vim at the packaged profile through `VIMINIT`. Both use the same artwork loader. Native runtime
directories follow Vim's own loading rules. No rsync or custom install script is
required. Local Vim
needs its own `fzf`, `rg`, `fd`, and `bat` binaries for the corresponding
features.
`$EDITOR` remains Neovim locally.

Vim highlights the cursor line like LazyVim. In xterm-compatible terminals
(including Ghostty and tmux), Normal/Visual use a block cursor, Insert a bar,
and Replace an underline; other terminals retain their native cursor shape.

On local Vim builds with `+clipboard`, yanks and pastes use the system clipboard
(`unnamedplus`), as in LazyVim. SSH sessions retain Vim's default registers;
unlike Neovim, this profile does not provide remote OSC 52 clipboard support.

After installing Vim, reapply the active scheme with
`tinty apply "$(tinty current)"` to create Vim's theme file for supported
Base16/Base24 schemes. Tinted8 does not render a Vim theme file; Vim retains
its previously applied theme (or default colors on a fresh installation).
Restart Vim to load an applied Base16/Base24 theme.

### Optional remote access (Tailscale and Mosh)

The package manifests include Mosh (macOS/Linux) and the Tailscale GUI app
(macOS). Installation does not enroll a device, enable SSH, or change network
access policies.

On a Mac that will accept remote connections:

1. Apply dotfiles, launch Tailscale, sign in, and approve the VPN configuration.
2. Enable System Settings → General → Sharing → Remote Login, limiting access
   to the intended users.
3. Check power and sleep settings if unattended access is required.
4. Optionally select Fish as the login shell using the instructions below.

On the connecting device, install Tailscale and an SSH client, join the
authorized tailnet, and connect to the host's Tailscale IP or MagicDNS name.
Verify SSH before enabling Mosh. Check remote executable discovery with
`ssh user@host 'command -v mosh-server'` (replace the example user and host).
The managed shell initialization provides Homebrew paths; no additional
server startup script is required.

For mobile client setup, connection diagnostics and the observed Termius
Mosh scrolling limitation, see [Remote development](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/_posts/terminal/2026-12-12-remote-development.md).
Linux Tailscale enrollment and Windows remote access are not automated here.
Obtain authorization before enabling remote access on organization-owned devices.

### LocalSend CLI receiving on macOS

Run `localsend-cli` without a subcommand. Once it prints `Ready to accept
requests.`, leave it running, select the Mac in the sending device's LocalSend
app, and press `Y` on the Mac to accept. Files go to `~/Downloads` by default.

If the Mac appears in the app but sending fails with `connection reset by peer`
before an acceptance prompt, check **System Settings → Network → Firewall →
Options → Block all incoming connections**. Receiving worked after turning off
that option while leaving the firewall enabled. Make sure `localsend-cli` is
allowed to receive connections. This option is system-wide, not LocalSend-only;
if you normally keep it on, turn it off only on a trusted network for the
transfer, then restore it. Tailscale showing `Connected` does not prove that
an inbound service such as SSH is reachable; test that service separately.

If the other device is missing from the CLI's device list, keep its LocalSend
app open and check that both devices are on the same LAN. To test sending from
the Mac without automatic discovery, replace the example IP with the other
device's LAN IP:

```sh
localsend-cli send --to 192.168.0.42 --text "test"
```

### Optional portable remote shells (xxh)

Use [xxh](https://github.com/xxh/xxh) to bring portable Fish, selected settings,
and search tools to a remote server without changing its login configuration.
Ordinary `ssh` remains unchanged. Fish is the default for xxh connections.

With this repository already cloned and initialized as the chezmoi source,
install the local prerequisites (also declared in the Brewfile), then preview
and apply **only** xxh's configuration and plugin staging tree. This also downloads
the pinned server binaries; no home-wide apply or run scripts are needed:

```sh
brew install xxh sshpass
chezmoi diff --recursive --exclude=scripts ~/.config/xxh ~/.xxh
chezmoi apply --exclude=scripts ~/.config/xxh ~/.xxh
```

Keep ordinary SSH connection settings, keys, and aliases in your personal
`~/.ssh/config`; never commit them here. Connect using an existing SSH alias
(replace `my-server` below with yours):

```sh
xxh my-server +i
```

The managed xxh configuration applies to all **xxh** destinations and selects
Fish by default. The common `+I` list installs these packages:

- Upstream [xxh-shell-fish](https://github.com/xxh/xxh-shell-fish) and [xxh-plugin-fish-userconfig](https://github.com/xxh/xxh-plugin-fish-userconfig).
- Local `xxh-plugin-prerun-tools` via a `+path+~/.xxh/.xxh/config/xxh-plugin-prerun-tools` source; xxh expands `~` to the local home directory.

Bash is optional and is not in the default list. Its upstream shell package and
local Bash userconfig plugin can be added for a specific host or connection.
xxh installs missing packages locally when connecting; `+I` is not a forced
re-upload. Shell settings are separate; Prerun packages the common tools and Vim
profile once for reuse with either shell. Vim uses the server's executable.

chezmoi's native externals download **fzf, rg, fd, bat, jq, zoxide, Starship,
Atuin, navi, Yazi, Nushell, and Tailspin (`tspin`)** into the Prerun staging
tree's `bin/`. Versions and SHA256 checksums live in
[the Prerun staging root's `.chezmoiexternal.toml`](../chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools/.chezmoiexternal.toml).
The vim-plug manager uses the pinned external manifest
[`chezmoi/dot_vim/autoload/.chezmoiexternal.toml`](../chezmoi/dot_vim/autoload/.chezmoiexternal.toml),
included by xxh's manifest. These manifests use native chezmoi external fields,
including relative target paths, `type`, and checksums.
Prerun packages the tools and Vim profile; Fish userconfig packages only Fish settings.

The common Prerun package also carries a pinned Linux x86_64 Nushell binary.
After `chezmoi apply --exclude=scripts ~/.config/xxh ~/.xxh` and a fresh
`xxh planit-home +s fish +i` connection, run `nu` inside Fish; `exit` returns
to Fish. Nushell does not load the Fish configuration. Direct `+s nu` is not
configured: it requires a separate xxh shell entrypoint, not just a `nu` binary.

`sshpass` is declared in the Brewfile for xxh password authentication. SSH keys
are preferred and do not require it. Never put a password in the xxh config.

The server still needs SSH, **Bash 4.3+**, GNU `find`, `readlink`, `base64`, basic
coreutils, `tar`, and `scp` or `rsync` according to the xxh transport. Bash is
needed by xxh's bootstrap scripts even though the interactive shell is Fish.
The remote `~/.xxh` must be writable and permit execution.

#### Target and bundled tools

The upstream Fish build bundles **Fish 3.4.1 for Linux x86_64**. This
configuration deliberately downloads Linux x86_64 tool binaries even from a
macOS/ARM client; it does **not** select a target from the client's OS or CPU.
ARM servers and non-Linux servers are not supported by this Fish setup.
If the server type is unknown, check it first; the expected output is `Linux`
and `x86_64`:

```sh
ssh my-server 'uname -s; uname -m'
```

fzf is a static Linux build; rg, fd, bat, zoxide, Starship,
Atuin, navi, Yazi, Nushell, and Tailspin use upstream musl builds, and jq uses the
upstream Linux amd64 binary. No server-side package installation is needed
to run these bundled tools.
Yazi runs with its defaults in the isolated xxh HOME; local Yazi themes and
preview helpers are not packaged. Previews that need external programs may
be unavailable unless those programs exist on the server. Lazygit is not
bundled; install it separately on the server if needed.

xxh defaults `HOME` to the remote account's `~/.xxh`. Tool history and
configuration normally stay under that HOME, persist per remote server, and
are not copied from the local machine. HOME
separation also changes where programs look for `~/.ssh` and `~/.gitconfig`;
credentials and Git identity are not copied. This is **not a security sandbox**:
the account retains its normal filesystem permissions, and initial SSH startup
may source existing remote startup files before xxh takes over.

To update bundled tools on an existing xxh destination, stage the binaries,
rebuild and re-upload Prerun, then reconnect:

```sh
chezmoi apply --exclude=scripts ~/.xxh
xxh +RI 'xxh-plugin-prerun-tools+path+~/.xxh/.xxh/config/xxh-plugin-prerun-tools'
xxh my-server +if
tspin --version
atuin --version
```

#### Common Prerun plugin

The local source at `~/.xxh/.xxh/config/xxh-plugin-prerun-tools/` uses standard
xxh `build.sh` and `prerun.sh` hooks. Chezmoi prepares the pinned binaries and
vim-plug; the local build copies these and the repository's original Vim profile
into the package. The remote hook establishes common PATH and Vim settings
without downloading anything. The package is reusable with other shell
entrypoints that support Prerun. xxh's upstream local-path copy command is not
quoted; a `+path+` staging path containing spaces is not supported by this setup.

#### Switching between Fish and Bash

Fish remains the default. To use Bash, enable the example host rule in
[`config.xxhc`](../chezmoi/dot_config/xxh/config.xxhc) and adjust its matching
pattern, or explicitly add the Bash packages for a connection. Matching host
rules accumulate packages, so the common Fish packages remain registered.
The common Prerun tools and Vim profile work with either shell.

The Bash plugin stages only Bash initialization: Emacs editing, `vi`, and
available fzf, Atuin, zoxide, and Starship integrations. It uses the native
fzf Bash integration; the custom Fish Ctrl+T options and Ctrl+F binding are not
installed by the Bash plugin. The shared `rg-fzf` command remains available
through Prerun. Neither shell plugin ships the local Bash Tab completion picker.
The plugin does not source the local `.bashrc`, load Oh My Bash, copy secrets,
or auto-attach tmux. The remote host must provide Bash 4.3+ for xxh bootstrap;
unlike Fish's bundled binary, upstream Bash uses the host's `/bin/bash`.
The bundled CLI tools remain Linux x86_64 builds.

After applying chezmoi, refresh the optional Bash packages and connect to the chosen
host (replace `my-server`):

```sh
chezmoi apply --exclude=scripts ~/.config/xxh ~/.xxh
xxh +RI xxh-shell-bash
xxh +RI "xxh-plugin-bash-userconfig+path+$HOME/.xxh/.xxh/config/xxh-plugin-bash-userconfig"
xxh my-server +s bash +I xxh-shell-bash +I "xxh-plugin-bash-userconfig+path+$HOME/.xxh/.xxh/config/xxh-plugin-bash-userconfig" +if
```

Exit and reconnect after the first upload to load the updated startup config.
`+if` preserves the remote xxh HOME and its history; avoid `+iff` or deleting
that HOME for routine updates.

#### Fish configuration and updates

chezmoi manages the local userconfig staging tree at
`~/.xxh/.xxh/config/xxh-plugin-fish-userconfig/fish/`.
The Fish userconfig plugin packages that directory and copies its contents to
the remote xxh environment's `$XDG_CONFIG_HOME/fish` (normally
`~/.xxh/.config/fish` under the real remote account).

The remote `functions/fish_greeting.fish` reads the staged
`fish/greeting/remote.txt` (from `assets/greeting/remote.txt`) and displays
the hostname and Fish/xxh label. Non-interactive sessions do not print it.
Local Fish uses its built-in greeting; Zsh and Bash use the local artwork.

Before Fish starts, Prerun adds its deployed `build/bin/` and `$HOME/.local/bin`
to PATH. Navi searches bundled Linux cheats and the remote xxh HOME's personal
cheats. Fish config initializes fzf, navi (Ctrl+G), Atuin, zoxide, and
Starship when available.
Ctrl+T shares the local fd-based search, hidden/ignored toggles, and bat preview;
its options are rendered for **Linux**, without macOS clipboard bindings.
The Fish upload tree includes `fish/fzf/` wrappers of the same three source
files; the remote bridge reads them under `$XDG_CONFIG_HOME/fish/fzf`.
Ctrl+F uses the same `rg-fzf` script and Fish path-insertion widget as the local
shell. chezmoi renders both from their existing sources rather than maintaining
separate copies.

The search bindings use the bundled fzf, fd, ripgrep, and bat from Prerun `build/bin/`;
Bash remains a server prerequisite for `rg-fzf`. Zoxide and Starship initialize
in interactive Fish sessions; Starship uses its default prompt unless the remote
environment provides its own configuration. Zoxide's directory history stays
under the remote xxh HOME, not on the client. Atuin uses the bundled binary
for history search, and Prerun sets `ATUIN_AUTO_SYNC=false` to disable automatic
sync. Keep history per server; no local Atuin configuration, history or session
credentials are packaged. Do not log in or manually sync on restricted servers.

This staging tree does not copy the full local Fish config, load secrets,
attach tmux, or transfer history or universal variables. The Tinty Shift+Tab
picker and personal navi cheatsheets are not included. Other functions and
completions must be selected separately and checked against the bundled Fish version.

#### navi in xxh

Prerun bundles the Linux x86_64 navi binary, links `ripgrep` to its bundled
`rg` executable, and packages only the managed cheats in
`chezmoi/dot_config/navi/exact_cheats/linux/`. Local navi reads that subdirectory
through its existing cheats path. On connection, Prerun links the packaged folder
as `~/.local/share/navi/cheats/dotfiles-linux` under the remote xxh HOME. If that
path already exists, it is left alone; other server-specific cheats remain
available. The local navi configuration is unaffected. The link persists in
the remote xxh HOME; remove it manually if these cheats are no longer wanted.

To refresh the Fish binding, bundled tools, and Linux cheats:

```sh
chezmoi apply --exclude=scripts ~/.xxh
xxh +RI xxh-plugin-fish-userconfig
xxh +RI 'xxh-plugin-prerun-tools+path+~/.xxh/.xxh/config/xxh-plugin-prerun-tools'
xxh my-server +if
```

The Linux x86_64 navi binary works without server-side installation.

#### Vim in xxh

The local [build hook](../chezmoi/dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools/executable_build.sh.tmpl)
copies only `vimrc`, `config/` and `autoload/` from [`chezmoi/dot_vim/`](../chezmoi/dot_vim/) into
`build/vim/`, then adds the pinned vim-plug manager and
[`assets/dashboard/remote/`](../assets/dashboard/remote/) artwork.
Chezmoi templates only the repository path in `build.sh`; there is no intermediate
Vim configuration staging tree, generated file manifest, or rewritten vimrc.
The repository must remain available when xxh builds or rebuilds the plugin.
Generated files and chezmoi metadata are not copied with the profile.

The build also snapshots the client's `~/.vim/colors/tinted-theming.vim`
into the package when present. This carries the current Tinty colorscheme
without installing Tinty on the server. If the file is missing, reapply the
local scheme with `tinty apply "$(tinty current)"` before building; otherwise
the package has no Tinty theme. Theme changes require another local rebuild
and remote upload, not just a reconnect:

```sh
chezmoi diff --exclude=scripts ~/.xxh/.xxh/config/xxh-plugin-prerun-tools/build.sh
chezmoi apply --exclude=scripts ~/.xxh/.xxh/config/xxh-plugin-prerun-tools/build.sh
xxh +RI 'xxh-plugin-prerun-tools+path+~/.xxh/.xxh/config/xxh-plugin-prerun-tools'
xxh my-server +if
```

`+if` replaces the remote xxh package while retaining its isolated HOME;
do not use `+iff`, which deletes that HOME and its persistent data.
The isolated regression `bash tests/xxh-vim-theme.sh` checks that `vi` and `vim`
both run Vim in interactive Fish with the client theme, including updated colors
after redeployment and builds without local Tinty output.

`options.vim` supplies missing RGB terminal codes for older Vim builds, preserving existing codes.

On apply, `.chezmoiremove.tmpl` removes the former local Prerun `vim/` staging
directory. It does not remove the repository's original files or remote data.

Prerun sets PATH, EDITOR and VISUAL, and uses VIMINIT to read the packaged
`build/vim/vimrc` directly in an isolated xxh HOME. It does not delete, create,
or copy profile files on connection. HOME overrides and symlinked `~/.vim`
profiles still receive common tools but do not get a forced Vim profile.
Vim's installed plugins and undo data remain under `~/.vim/plugged` and
`~/.vim/undo`, outside the replaceable package. The runtime path excludes
the old copied `~/.vim` configuration and artwork when loading the packaged
profile, so stale settings are not used or deleted. The remote Fish alias
`vi` still invokes Vim. Local Vim and ordinary SSH are unchanged.

The regressions [`tests/xxh-prerun.sh`](../tests/xxh-prerun.sh) and
`tests/xxh-vim-theme.sh` cover the environment-only hook and direct startup.
Live SSH upload and full real-plugin validation are separate checks.

If migrating from the original Fish-only bin path, remove the obsolete
`$XDG_CONFIG_HOME/fish/bin` entry from Fish's universal `fish_user_paths`
once on affected hosts; startup no longer contains a migration loop.
In an isolated xxh Fish session only:

```fish
set -l old_bin "$XDG_CONFIG_HOME/fish/bin"
while contains -- "$old_bin" $fish_user_paths
    set -l index (contains -i -- "$old_bin" $fish_user_paths)
    set -e fish_user_paths[$index]
end
```

Preview local changes with
`chezmoi diff --recursive --exclude=scripts ~/.config/xxh ~/.xxh`
before applying. Existing plugins in older nonstandard profiles are not
migrated or deleted; run `:PlugInstall` if the current persistent plugin
directory is not populated.

The profile uses vim-plug for a Startify welcome screen, file tree, fzf search,
Git signs/commands, editing helpers, status line, and Vim LSP/completion.
[lexima.vim](https://github.com/cohama/lexima.vim) closes brackets and quotes
without adding language-specific `end`/`fi` blocks;
[Undotree](https://github.com/mbbill/undotree) loads on demand for undo-history browsing.
[vim-sensible](https://github.com/tpope/vim-sensible) supplies common editing
defaults, [vim-unimpaired](https://github.com/tpope/vim-unimpaired) owns bracket
navigation, and [Bbye](https://github.com/moll/vim-bbye) handles buffer deletion.
[vim-smoothie](https://github.com/psliwka/vim-smoothie) animates page/window
scrolling (`Ctrl+D/U`, `Ctrl+F/B`, `zz`, `zt`, `zb`) on Vim 8.2.1978+ with
`+timers` and `+float`; older builds keep native scrolling. Its 10ms refresh
interval and internal speed factors shorten the animation to roughly 100ms for
typical page movements, approximating the current LazyVim Snacks configuration.
Smoothie still decelerates: it does not expose Snacks' linear easing or exact
100ms duration cap. Ordinary `j/k` movement is unchanged. Mouse mode and the
vertical/horizontal context margins match LazyVim; wheel/trackpad scrolling
remains native, without Smoothie's keyboard animation. Builds with
`smoothscroll` also scroll wrapped lines by screen row. On slow SSH connections,
disable animation for the session with `:let g:smoothie_enabled = 0`.
In Normal mode, `Ctrl`+arrow moves a split boundary two cells in the arrow's
direction, including beside NERDTree. The resize direction accounts for whether
the current window is on the left/right or top/bottom of that boundary. Without
a split on that axis, the shortcut does nothing.
The vim-airline tabline shows file buffers even with multiple tab pages, aligned
above the editor beside a 30-column left explorer. The offset follows explorer
resizing, toggling, and tab-page changes; duplicate filenames retain distinguishing
paths. LazyVim-like tabs use filetype icons, a bold editor-colored active buffer,
muted inactive buffers, and a `●` marker for unsaved changes. Colors follow the
active Vim colorscheme, including Tinty reloads. Icons in both the tabs and
NERDTree use [vim-devicons](https://github.com/ryanoasis/vim-devicons) and
require a Nerd Font in the local terminal, including for xxh; run `:PlugInstall`
after updating an existing installation. Folder icons indicate open/closed state
without separate NERDTree arrows. NERDTree indents descendants but does not
draw LazyVim's connector lines. NERDTree loads once at Vim startup so its
navigation hooks can be configured from the shared vimrc; the explorer window
still opens only on demand. Airline's Base16 theme derives its status-line
colors from the active Vim highlight groups rather than fixed
palette values. The status line shows mode, file, Git and position above Vim's
command row; unlike Neovim's global status line, Vim uses a line per split.
Spaced separators keep the tabline compact. Tabs do not add Neovim
bufferline's clickable close buttons.

The NERDTree Git plugin marks modified, staged, deleted, and untracked paths
inside Git repositories; unchanged paths have no marker. Its status glyphs
match Snacks Explorer (`○` modified, `●` staged, `?` untracked). Both the
marker and filename use the corresponding theme highlight (warning for modified,
hint for staged, muted for untracked); colors follow theme changes. NERDTree
right-aligns the marker with a trailing space, like Snacks. Long labels are
visually concealed at the edge without changing the full path used for opening,
copying, or directory navigation. The position follows explorer resizing.
On older Vim themes, native warning/directory colors replace missing Neovim
diagnostic groups. Git status classification and write/idle refreshes remain
owned by the NERDTree Git plugin. Install it with `:PlugInstall` locally and in
xxh's Vim; rebuild/upload the Prerun package and reconnect for remote changes.

The explorer `/` filter matches literal, space-separated terms in the path
relative to the tree root (all terms required); lowercase terms ignore case,
uppercase terms match case. `H` and `I` independently control hidden and
Git-ignored search results. Only directories containing matches are expanded,
instead of recursively opening the entire tree for every query. Unlike Snacks'
asynchronous finder, a broad NERDTree query still renders synchronously.
In the `/` input, the first `Esc` leaves Insert mode but keeps the query
window focused; `/` in Normal mode returns to the file list. A second `Esc`
or `Enter` also returns to the tree.
Explorer actions: `a` adds, `r` renames, `m` moves by entering a destination,
`c` copies, `d` confirms file/directory deletion, and `u` refreshes. These
use NERDTree's filesystem operations; unlike Snacks, Vim's tree does not
support multi-selected move/copy/delete. The native NERDTree menu is on `M`.
Pressing `o` on a file opens it in an editor window (not the system app); if
the tree is the only window, Vim creates an editor split instead.

The terminal regression covers right alignment, long ASCII/Hangul names, theme
reloads, resize handling, and opening the original file:

```sh
vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-explorer-git.vim
```

Buffer selection continues to use fzf.vim. Small adapters select cleanup targets
and protect splits in other tabs rather than reimplementing buffer deletion.
Cross-tab buffer operations require Vim's `win_execute()`.
[vim-signature](https://github.com/kshenoy/vim-signature) displays local and global
letter marks (`ma` / `mA`) beside line numbers.
The sign column stays reserved for marks, Git, and diagnostics without a separate
background; this override is reapplied after colorscheme changes.
Launching Vim without a file shows dashboard ASCII artwork (shared locally,
remote-themed in xxh),
actions for file/text search, the explorer, a new file, and quit, plus recent
files. Opening a file skips the welcome screen. The Vim artwork is uncolored
and centered when it fits; narrow windows show `Vim` or `Remote Vim` instead of wrapping art.
It is **not** LazyVim: Neovim-only Lua plugins and Treesitter do not run in Vim.

Syntax highlighting uses [java-syntax.vim](https://github.com/uiiaoo/java-syntax.vim)
for Java and [vim-polyglot](https://github.com/sheerun/vim-polyglot) for language
packs including Kotlin, JavaScript/TypeScript, Python, Go, and Rust. These grammars
work without a language server and use the active colorscheme's standard groups.
Polyglot's autoindent and sensible defaults are disabled so vim-sleuth and
vim-sensible retain ownership of those settings. Run `:PlugInstall` after updating
an existing local or xxh Vim installation.
On Vim builds with `+textprop`, vim-lsp also enables semantic highlighting when the
configured language server supports semantic tokens. Without such a server,
grammar-based highlighting remains available; this does not add Treesitter to Vim.

Vim uses the same CP949/EUC-KR detection order as Neovim and recognizes chezmoi
source names such as `dot_zshrc` and `dot_tmux.conf.local`. Its vim-lsp disables
diagnostics for Markdown buffers and prioritizes errors in the sign column, but
vim-lsp cannot restrict signs, underlines, virtual text, and popups
to errors only; warnings may still appear. `Ctrl+N` starts vim-visual-multi
selection. Normal/Visual delete and change operators (`x`, `d`, `c`, `s`, and
their uppercase variants where applicable) preserve the previous yank unless
a non-default register is selected. Visual paste also preserves the yank while
replacing the selection. This holds with `clipboard=unnamedplus`; an explicit
`"+d` still targets the clipboard. Vim cannot distinguish an explicit unnamed
register (`""d`) from the implicit default, so that explicit form also
preserves the yank. New
`*posts/*.md` files receive the Jekyll frontmatter template, and saving a
modified post refreshes its `updated:` field when present in the first ten lines.
Run `:PlugInstall` to enable vim-visual-multi in existing local or xxh profiles.

On Vim 8.1+ with `+job` and `+channel`, Markdown buffers offer
`<leader>mp` to toggle browser preview. It uses the same rendering and sync
options as Neovim and keeps the preview open when changing buffers. Run
`:PlugInstall` to install the plugin and its prebuilt server; supported binary
targets are macOS (Intel/Apple Silicon) and Linux x86. The server listens on
localhost by default: xxh/SSH Vim does not automatically open a local browser
or forward the preview port. On hosts without a supported binary or browser,
ordinary Markdown editing remains available without preview.

Local Vim and Neovim share five plain-text artworks in
[`assets/dashboard/`](../assets/dashboard/). Both read the shared
`~/.local/share/dotfiles/assets/dashboard/` directory (or a configured
`$XDG_DATA_HOME` equivalent).
xxh's build instead copies only the two remote-themed artworks from
`assets/dashboard/remote/` into the package's `vim/dashboard/`; Prerun points
Vim at the packaged runtime without rewriting the isolated HOME. The Vim loader
prefers artwork in the active profile's real dashboard directory, otherwise
uses the shared data path, and retains a legacy-link fallback if necessary.
It preserves internal blank rows and chooses a fitting artwork based on the current
time. It uses `Vim` when no artwork fits or is available.
Neovim's artwork and color renderers are unchanged. Each editor retains
independent rendering and layout logic.
Neovim renderers depend on exact line/column positions, so preserve whitespace
when editing the text. Original attributions are recorded alongside the assets.

The server must already have Vim 8.1+ and Git. After the first upload, exit and
reconnect so Fish loads the copied config, then in the xxh session run:

```vim
:PlugInstall
```

Fresh profiles defer which-key registration until its autoload file is installed,
so an empty plugin directory does not interrupt Vim startup before `:PlugInstall`.
Restart Vim after installation to load the newly installed plugins and their setup.

The profile's Airline `base16` palette comes from `vim-airline-themes` and
derives its colors from the active Vim colorscheme. Existing profiles need
`:PlugInstall vim-airline-themes` and a restart when adding that dependency.
In xxh, source changes also require rebuilding and uploading the Prerun package;
reconnect afterward so the shell and Vim use the new deployment.

The installed-plugin appearance regression checks rendered buffer tabs,
active-tab colors, colorscheme reloads, and Airline toggles in a terminal:

```sh
vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-appearance.vim
```

The isolated bootstrap regression uses the real vim-plug and a local Git fixture
to verify startup and `:PlugInstall` without network access:

```sh
VIM_PLUG="$HOME/.vim/autoload/plug.vim" vim -N -u NONE -i NONE -n -es -S tests/vim-bootstrap.vim
```

This clones the plugins into the remote xxh HOME under
`~/.xxh/.vim/plugged`; it needs network access from the server to
GitHub. Plugin updates are explicit (`:PlugUpdate`) and remain on that server;
the xxh upload does not reinstall them. For LSP, use Vim 8+ with `+job` and
`+channel`; install a language server separately with `:LspInstallServer` if
needed. Java no longer has a bundled JDT LS launcher or downloaded server.
Editing, search, and Git plugins still work without language servers.

Inside xxh, Ctrl+H/J/K/L navigates remote Vim splits. With NERDTree on the
left, Ctrl+H focuses the tree and Ctrl+L returns to the editor. Local tmux
forwards these keys through SSH/sshpass for the entire connection, even at
the remote shell prompt; use `prefix + arrow` to move between local tmux panes.
After applying the updated tmux config locally, reload it with `prefix + r`;
the xxh package does not need rebuilding for this change.

Press `<Space>` and pause 500 ms to show the which-key guide. It labels buffer,
code, find/search, Git/hunk, window, quickfix, and quit mappings; LSP action
labels appear only in LSP-enabled buffers. The guide and undefined-key messages
display the space key as `<space>` instead of `SPC`. `<Space>qq` quits Vim.
LazyVim-style mappings: `<Space>e` / `<Space>fe` toggle the file tree;
`<Space><Space>` / `<Space>ff` find files, `<Space>fg` finds Git-tracked
files, `<Space>,` / `<Space>fb` pick buffers, and `<Space>fr` picks recent
files; `<Space>fR` limits them to the current directory and its subdirectories.
`<Space>/` / `<Space>sg` search contents; `<Space>gs` opens Git
status, `<Space>gb` blames the current file, and `<Space>gg` opens Lazygit
in a floating Vim terminal via vim-floaterm. It requires Vim with `+terminal`
and `+popupwin`; on older Vim the shortcut reports the missing features
instead of opening a split. Lazygit must be installed in the environment
where Vim runs; xxh does not bundle it. `<S-h>` / `<S-l>` switch buffers. fzf.vim operates
from Vim's current directory, not LazyVim's auto-detected project root.
File, buffer, and text-search shortcuts invoked from NERDTree reuse the previous
editing window, falling back to another normal window in the same tab. If none
remains, they create a right-hand editor split while keeping the tree intact.

`<Space>fp` opens a centered fzf popup of projects tracked by
[vim-project](https://github.com/leafOfTree/vim-project), including the current
project. It needs Vim 8.2.3591+ with `+terminal` and `+popupwin`.
Opening a file inside a Git or SVN project automatically registers its root
without changing the file or working directory. The list persists across Vim
sessions; existing projects are added as their files are reopened. For folders
without a `.git` or `.svn` marker, register once with `:Project /path/to/repo`.
Type to filter, press Enter to choose a project, or Esc to cancel. Choosing a
project changes the working directory without closing buffers, updates an open
Explorer's left-hand tree, and shows Startify in the editor without requiring a
file selection. Project metadata stays in `~/.vim/vim-project-config`;
session/viminfo replacement remains disabled.

Additional LazyVim-style bindings in this profile:

- `<Space>sw` searches the cursor word literally; `<Space>sb` searches current-buffer lines.
- `<Space>sk` searches mappings; `<Space>sh` searches help tags (requires Perl).
- `<Space>sm` lists current-buffer lowercase and global uppercase letter marks.
  Like LazyVim's Snacks picker, `Ctrl+A` selects all filtered matches and `Ctrl+X`
  deletes the selection (or the current mark if nothing is selected). Enter jumps
  to a mark; Esc cancels. Deletion refreshes the list without clearing the search.
  Numbered/special marks, the changelist, and other buffers' lowercase marks stay intact.
- `<Space>su` toggles the undo-history panel; its diff panel uses `diff`.
- `<C-/>` (normally encoded as `<C-_>`) toggles a dedicated floating shell,
  separate from Lazygit, in normal and terminal mode. It needs `+terminal` and `+popupwin`.
- `<Space>-` / `<Space>|` split below/right; `<Space>wd` closes the current window.
- `<Space>bb` switches to the previously used buffer; `<Space>bj` picks one with fzf.
- `<Space>bd` deletes the current buffer while preserving every tab and split;
  `<Space>bD` uses native buffer deletion, which can also close its windows.
  Neither shortcut force-discards unsaved changes.
- `<Space>bo` deletes other clean file buffers; `<Space>bi` deletes only clean file
  buffers invisible in every tab. Both preserve unsaved buffers, terminal jobs,
  and other special buffers, and keep the current buffer and window layout.
  From an unlisted sidebar such as NERDTree, `<Space>bo` closes clean file buffers
  and leaves an empty editable buffer in their windows without duplicating the sidebar.
- `[b` / `]b` and `<S-h>` / `<S-l>` switch buffers through vim-unimpaired.
- `[q` / `]q` navigate quickfix entries; `<Space>xq` toggles the quickfix window.
- `<Space>fn` opens a new buffer; Space + backtick switches to the alternate
  buffer, and `<Space>xl` toggles the location list. `<Space><Tab><Tab>` opens a
  tab; `<Space><Tab>[` / `]` move between tabs, `f` / `l` go to first / last,
  `d` closes one, and `o` closes the others.
- `<C-s>` saves from normal, insert, or visual mode (returning to normal mode).
  `<A-j>` / `<A-k>` move the current line or visual selection; counts work in
  normal and visual mode. Up/down arrows follow wrapped rows without a count,
  like `j` / `k`. `<Space>ur` clears search highlighting and redraws.
- `[h` / `]h` navigate Git hunks (count and diff mode follow GitGutter).
  `<Space>ghs` stages a hunk, `<Space>ghr` **discards its working-tree changes**,
  and `<Space>ghp` previews it. GitGutter's native `<Space>hs` / `hu` / `hp`
  remain available; `hu` also discards working-tree changes, **not** Neovim
  Gitsigns' “undo stage” operation. `[e` / `]e` and `[w` / `]w` navigate LSP
  errors and warnings when Vim has `+job` and `+channel`.
- Vim's `<Space>gb` opens Fugitive's **file-wide** blame, whereas LazyVim's
  key picks line history. Vim's find/grep bindings search cwd, not LazyVim's
  project root; no duplicate root/cwd shortcut is advertised. In NERDTree,
  `I` toggles Git-ignored paths and `f` toggles NERDTree's general filters;
  uppercase `F` keeps its native file-visibility toggle.
  Neovim's local `<Space>ft` is Cmd TreeMap, not LazyVim's default terminal.
- `zc` / `zo` close/open a fold; `za` toggles it; `zM` / `zR` close/open all folds.
  A folding-capable language server supplies syntax-aware ranges through vim-lsp;
  otherwise Vim uses indentation. Folds start open in both cases. This does not
  use Neovim's Treesitter engine, so fold boundaries may differ from LazyVim.
- Uncounted `j` / `k` follow wrapped display lines; explicit counts retain normal
  line movement. Visual `<` / `>` keep the selection for repeated indentation.

`hidden` is enabled so switching buffers does not require saving first. Buffer
pinning and manual tabline ordering from LazyVim's Neovim bufferline are not emulated.

With an active LSP server: `gd` definition,
`gr` references, `K` hover, `<Space>cr` rename, `<Space>ca` code action,
`<Space>cf` document formatting, and `[d` / `]d` diagnostics. Language-server
capabilities determine which actions are available.

The Explorer shows an `Explorer  ` search field above the root folder name
on Vim builds with popup and prompt support. Pressing `/` opens a one-line
input window there so the real cursor moves into the query; `<CR>` or `<Esc>`
closes it and returns the cursor to the tree. The saved query stays visible
above the tree, and its colors follow the current Vim theme.
Vim's syntax conceal hides the root's parent path and trailing slash without
changing NERDTree's internal path or navigation; builds without `+conceal`
retain the native path display.

Inside NERDTree, `l` opens a file or toggles a directory; `h` closes the
selected open directory (or a file's parent) and leaves the cursor on that
closed directory. Press `h` again to close its parent, one level at a time.
Opening a file with `<CR>`, `o`, or `l` reuses a file-backed archive browser
(such as a JAR/ZIP listing) in the previous editor window instead of adding a
horizontal split. Explicit `i` / `s` still request horizontal / vertical splits.
`<BS>` moves the tree root up one directory;
`.` focuses the selected directory (or a file's parent) as the tree root.
`y` immediately copies the selected file or directory's absolute path, as in
Snacks Explorer. `Y` opens a menu for the absolute path, path relative to the
tree root, or filename; choose with `j` / `k` and `<CR>`, or cancel with `<Esc>`.
On local Vim the default register also copies to the system clipboard; in SSH
it stays in Vim's register. Successful copies show two-second toasts that stack
downward from the upper-right corner; when space runs out, the oldest is
removed. Vim builds without popup timers use a command-line message instead.
`d` opens a confirmation popup showing the selected directory's path and
warning that all its contents will be removed.
Press `y` to delete or `n` / `<Esc>` to cancel; the explorer root cannot be deleted.
`/` focuses the search input immediately. It filters filenames after a brief
typing pause instead of redrawing the whole tree for every key; `<CR>` and
`<Esc>` apply any pending query immediately. The cursor stays on the same
matching node across redraws, or moves to the first visible match if that
node disappears. Matches inside nested directories are shown and matching
text is highlighted. The file list is read with `fd` when filtering starts,
not when `/` opens. `<CR>` or `<Esc>` returns to the filtered tree while keeping
the query visible; `/` resumes that query, `<BS>` deletes a character, and
`<C-u>` clears it. Older Vim builds without popup or prompt support use a
command-line prompt and filter after `<CR>`. Search matches filename
substrings (case-insensitive), not Snacks' fuzzy ranking.
`H` toggles dotfiles; `I` toggles files excluded
by Git's ignore rules (including nested `.gitignore` files), even while
filtering. The ignored-path list is cached per Git repository; toggle `I` off
and on after editing ignore rules to refresh it. These bindings come from
[`chezmoi/dot_vim/config/plugins/nerdtree.vim`](../chezmoi/dot_vim/config/plugins/nerdtree.vim);
`?` shows the tree's full key help. `<C-h/j/k/l>` move between Vim splits and,
when Vim is running **inside a remote tmux session**, forward at the edge to a
tmux pane.
For navigation from a remote shell pane back into Vim, tmux also needs the
vim-tmux-navigator bindings on that server. An SSH session inside a *local*
tmux pane cannot directly select a local pane using the remote `$TMUX` socket.

The plugin copies files after Fish has read its startup configuration.
After the first upload or a config update, exit and reconnect to load the new
startup config. Applying chezmoi updates the local staging files and binaries,
not an already-built plugin or any remote host. After changing settings or
tool version pins, rebuild and upload explicitly:

```sh
chezmoi apply --exclude=scripts ~/.config/xxh ~/.xxh
xxh +RI "xxh-plugin-prerun-tools+path+$HOME/.xxh/.xxh/config/xxh-plugin-prerun-tools"
xxh +RI xxh-plugin-fish-userconfig
xxh my-server +s fish +if
```

Then exit and reconnect with `xxh my-server +s fish`.

`+if` replaces package files but preserves the remote HOME, including manually
placed `~/.xxh/.local/bin` executables and history. Do not use `+iff`, `+hhr`,
or delete the remote `~/.xxh` for routine updates: that HOME contains your data.

An old `xxh-plugin-bash-ohmybash` package is not used by this Bash profile;
remove it with `xxh +R xxh-plugin-bash-ohmybash` if previously installed, since
xxh-shell-bash loads every installed Bash plugin. Keep `xxh-shell-bash` for the
new profile. The normal local Bash/Oh My Bash configuration is unchanged.

### Fish interactive shell

The Brewfile installs fish. Apply the managed configuration, then run `fish` to
try it before changing the account login shell. `exit` returns to the previous
shell. Existing zsh configuration is retained as a fallback.

```sh
chezmoi diff --recursive --exclude=scripts ~/.config/fish
chezmoi apply --recursive --exclude=scripts ~/.config/fish
fish
```

The configuration initializes mise, fzf, Atuin (Ctrl+R), zoxide, and Starship,
and provides native Harlequin profile completion on Tab. The standard `fzf --fish`
integration provides fzf completion on Shift+Tab for all commands.
Fish has built-in suggestions and syntax highlighting; it does not load zsh
plugins. Shell histories are separate; Atuin retains its own shared history.

Navi's Harlequin entry selects a server group, account, and database and inserts
the resulting shell-quoted command. The former SSH-plus-profile recipe is
unavailable after migrating catalog entries away from native profiles.
The usql entry uses the same catalog for direct PostgreSQL, Oracle and Vertica
sessions; see [DB tools](../tools/db-tools/README.md#usql). Use
[`sqlit-sync`](../tools/db-tools/README.md#sqlit) to populate the native sqlit
connection manager from that same catalog.

Harlequin's mapped SSH Navi recipe lists only `ssh_host` aliases in the catalog;
selecting a host restricts driver and DB group candidates to exact matches. Its
separate manual SSH recipe keeps all non-H2 groups and the existing OpenSSH host
picker for connections without a mapping or alternate routes. Direct connections
are unchanged. Manual and other SSH host pickers in navi use `ssh-config-hosts`
to list literal `Host` aliases from `~/.ssh/config` and recursively included files.
Wildcard and negated patterns are excluded; `known_hosts` and shell history are
not candidate sources. Navi filters out `github.com` and `github.com-*` aliases
from those pickers; the helper itself still lists them. The helper lists
declarations without evaluating `Match` conditions.
Manual destinations such as `user@host` remain supported. The `ssh-copy-id` entry selects the
host before the local public key. The xxh reinstall entry uses `+if`, which
removes and reinstalls the remote xxh package; use the ordinary Fish-shell
entry when no reinstall is needed.

Within each navi cheat block, commands follow the usual workflow: inspect and
connect first, maintenance next, destructive cleanup or stopping last. Without a
query, entries retain their source order; searches still rank by relevance,
with `--tiebreak=index` preserving source order when scores tie.

In Fish, type `ghostty-font ` and press Tab for native completions or Shift+Tab
for the existing fzf completion picker. Installed font families are ordered by
cumulative GitHub Stars from Radar's coding-font category, with ranks shown as
completion descriptions. Selecting a candidate only inserts its escaped name;
press Enter to apply it. Rankings are cached for one day under
`${XDG_CACHE_HOME:-~/.cache}/ghostty/font-ranks.json`; offline completion uses cached
rankings, or lists every family as unranked without a cache.
Unique repository-name matches ignore case, spaces, punctuation and Nerd Font
suffixes. Known renamed families (such as SauceCodePro and Meslo) map to their
upstream projects; unmatched or ambiguous names remain at the bottom as `순위 미확인`.
Stars measure repository popularity, not readability.

In navi (Ctrl+G), search `Ghostty font` to list installed fonts or select a family.
`ghostty-font "IBM Plex Mono"` sets a family directly; quote names containing
spaces. The command only saves the selected font and does not open a picker.
D2Coding's Korean mapping and the other fallback fonts are preserved.
Escape cancels fzf without applying a font.
Reload Ghostty's configuration (Cmd+Shift+, on macOS), then open a new tab/window.
The selection lives in `~/.config/ghostty/font.conf` (or under `XDG_CONFIG_HOME`);
this local override is not managed or overwritten by chezmoi.
The picker lists names and Stars, not previews rendered in each font.

On macOS, the Brewfile installs fastfetch for manual use (`fastfetch`).
Zsh and Bash share the local ASCII greeting in
[`assets/greeting/local.txt`](../assets/greeting/local.txt), linked at
`~/.local/share/dotfiles/assets/greeting/`. Local Fish uses Fish's built-in welcome
message; Zsh and Bash print the artwork and their current host and shell.
The xxh Fish profile stages `remote.txt` instead and prints a distinct session
banner with its hostname. Fastfetch remains manual. No additional package is required.

Run `tinty sync` once to download schemes. In Fish, type `tinty apply ` and press
Tab to complete a scheme ID. With `tinty`, `fzf`, and `jq` installed, Shift+Tab
opens a ranked family → variant picker for `tinty apply` and `tinty info`;
elsewhere it retains standard fzf completion. At `Family>`, Ctrl+T toggles
All / Light only using scheme metadata, including light themes such as Latte
whose names do not contain "light". Light-only mode hides dark-only families
and dark variants; family previews use a light scheme. Family variant counts
still describe the full family. Backspace from an empty `Variant>` query returns
to families and keeps the filter; Ctrl+T there restores All. Each new picker
starts with All. Enter applies the selected command. After `chezmoi apply`,
start a new Fish session to load updated completion and bindings.

Herdr's `terminal` theme inherits Ghostty's Tinty-managed ANSI palette without
an extra hook. If a running Herdr client still shows the old colors after a
Tinty switch, resize its terminal window to refresh the palette.

Use Harlequin's native Ctrl+Enter to run queries inside Herdr; Ctrl+j remains
bound to pane navigation. No custom query-execution binding is needed.

`~/.secrets` remains a zsh-compatible file. Fish loads it in a clean zsh subprocess
and imports exported environment variables, including those from the private
companion. It never evaluates that file as fish code. Functions and aliases in
that file are not imported.

To select fish as the login shell (macOS/Linux), run these commands from zsh/bash:

```sh
fish_path="$(command -v fish)"
grep -qxF "$fish_path" /etc/shells ||
  printf '%s\n' "$fish_path" | sudo tee -a /etc/shells
chsh -s "$fish_path"
```

Open a new terminal afterward. A terminal app with an explicit shell command
needs that setting changed too. Existing tmux servers can retain their old shell;
update new panes without terminating sessions:

```sh
tmux set-option -g default-shell "$(command -v fish)"
```

Existing panes keep running their current shell. On macOS, restore the login shell
with `chsh -s /bin/zsh` if needed.


## 4. Machine-local secrets (`~/.secrets`)

Bootstrap tokens live in `~/.secrets` (never committed). `chezmoi apply` creates it
once from a scaffold (`create_private_` → mode 0600, written only if missing and never
overwritten), so anything you fill in survives later applies:

```sh
$EDITOR ~/.secrets   # add GITHUB_TOKEN, API keys, etc. as you need them
```

The shells (`config.fish` / `.zshrc` / `.bashrc`) load it automatically — open a new
shell to load edits. On Windows, the PowerShell 7 all-hosts profile sources `~/.secrets.ps1`, which
you create by hand (chezmoi scaffolds only the Unix `~/.secrets`). The same profile is
loaded whenever `pwsh` runs in Windows Terminal, VS Code, JetBrains, or another host;
terminal appearance remains configured by each host.

Machine paths (`WORKSPACE_DIR`, `VAULT_DIR`, …) and any synced credentials are **not**
in the public scaffold — they live in the private `secrets` repo. If you have access,
clone it and run its `./setup.sh`: it appends a managed block to `~/.secrets` that
sources its `env`, overlays real SSH hosts, regenerates Harlequin configuration, and
generates `~/.claude/settings.json` (its own claude overlay owns the settings template
and private agent rules/skills). That repo's README documents the exact clone command.

The private repo stores project-scoped DB catalogs as SOPS-encrypted YAML. Its
`setup.sh` requires `sops` and the corresponding age private key to read
the catalogs. Only legacy individual connections generate native profiles in
`~/.config/db/harlequin.toml` (mode 0600); migrated groups do not persist their
credentials there. The private repo intentionally tracks the age key, so its
readers can decrypt the source; encryption does not provide an access boundary
for that repository or any local generated file.

Account groups in the encrypted catalog keep connection settings once and place
permitted database values under each account's username/password pair. H2
database values are full JDBC URLs; H2 passwords may be empty. Navi's Harlequin
recipe inserts a command after selecting server, account, and database; a
nonempty literal password in that command is exposed to terminal scrollback,
shell history after execution, and process arguments. Migrating a legacy entry
removes its generated `-P` profile ID; update its callers. Keep actual values
and any migration rollback copy in the private repository.

## 5. Git identity

`dot_gitconfig` contains shared settings and includes the machine-local
`~/.gitconfig.local`. `~/.gitconfig.local` is created
by `create_dot_gitconfig.local.tmpl` from the name/email you entered at
`chezmoi init` (step 1), and chezmoi never overwrites it afterwards. Change them
later by editing `~/.gitconfig.local` directly. If you skipped the prompts, the
`[user]` fields are left empty and git asks on your first commit.

To add a workspace-scoped identity (a different name/email for repos under a
given directory), run `scripts/add-workspace-user.sh` — it appends an
`[includeIf "gitdir:..."]` block to the same file.

Keep GitHub authentication and commit identity separate:

```text
SSH Host alias + IdentityFile
→ remote fetch/push account

Git includeIf + workspace config
→ commit author name/email
```

Verify both after restoring a machine:

```sh
ssh -G github.com | grep -E '^(hostname|user|identityfile|identitiesonly) '
ssh -T git@github.com
git var GIT_AUTHOR_IDENT
```

## 6. Verify the restored environment

Run these checks after `chezmoi apply` and the private secrets bootstrap:

```sh
chezmoi status
brew bundle check --file packages/Brewfile
brew bundle check --file packages/Brewfile.cask
mise doctor
nvim --version
ssh -T git@github.com
git var GIT_AUTHOR_IDENT
```

If `chezmoi status` shows Pi settings drift, review it before applying blindly:
`~/.pi/agent/settings.json` may contain machine-local state such as device ID,
default provider, or default model.

## 7. Sync Neovim plugins

```sh
nvim --headless "+Lazy sync" +qa
```

## 8. Optional (scripts/)

Run only what you need.

### SSH key generation & multiple GitHub accounts

```sh
./scripts/generate-key.sh [LABEL] [EMAIL]
```

Generates a key at `~/.ssh/id_rsa_{LABEL}` and registers it with ssh-agent. LABEL is
a free-form identifier (`github_myuser`, `gcp_myuser`, …). For GitHub, add the public
key at https://github.com/settings/keys.

Add host aliases under `~/.ssh/config.d/` (`~/.ssh/config` does `Include config.d/*`).
The public repo tracks only `00-global`; real private hosts are overlaid by the
`secrets` repo:

```ssh
Host github.com-myuser
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_rsa_github_myuser
```

Then clone/set remotes via the alias:

```sh
git clone git@github.com-myuser:username/repo.git
git remote set-url origin git@github.com-myuser:username/repo.git
ssh -T git@github.com-myuser   # verify the connection
```

### Git includeIf (per-workspace account separation)

```sh
./scripts/add-workspace-user.sh [WORKSPACE_PATH] [GIT_NAME] [GIT_EMAIL]
```

Makes Git repos under a given directory use a different name/email. Use it to
separate work and personal accounts.

### Java version management

```sh
mise ls java
mise install
```

mise installs the Temurin versions declared in `~/.config/mise/config.toml` and makes
Java 21 the default. Use `mise use java@temurin-17` in a project to create a
project-local override.

### Neovim Java LSP

Generate `.nvim.lua` from a Neovim command at the project root:

```vim
:JvmEnvInit 21 17
```

## 9. Security

Only public config is version-controlled; keys, tokens, and private hosts exist
machine-locally only.

- **SSH** (`private_dot_ssh/` → `~/.ssh/`): chezmoi manages only `config` +
  `config.d/00-global` and `template.example`. Real keys, known_hosts, and private
  hosts (`config.d/[1-9]*`) are never committed (`.gitignore` + `secrets` overlay).
  `private_` guarantees `~/.ssh` is 0700, and chezmoi never generates keys.
- **Git** (`dot_gitconfig` → `~/.gitconfig`): only shared settings are managed;
  identity lives in `~/.gitconfig.local` (outside the repo) in your home directory.
- **`~/.secrets` / `~/.secrets.ps1`**: sensitive env vars like `GITHUB_TOKEN` and
  `ANTHROPIC_API_KEY` go here only (gitignored).
- **hammerspoon**: never hardcode tokens in Lua — use `hs.settings.get("token_name")`
  or `os.getenv()`.
- **Paths**: prefer `$HOME` / `$(brew --prefix ...)` over absolute paths to reduce
  exposure when moving between machines.

### Pre-release checklist

1. `git status --ignored` — confirm nothing that must stay private is staged.
2. `ls -l ~/.ssh` — confirm permissions are `drwx------` / `-rw-------`. If not:

   ```bash
   chmod 700 ~/.ssh
   chmod 600 ~/.ssh/id_* ~/.ssh/known_hosts* 2>/dev/null || true
   chmod 644 ~/.ssh/*.pub 2>/dev/null || true
   ```

3. Review that newly added scripts don't `echo` or log secret data.
4. When adding a file under a sensitive path, check whether `.gitignore` needs updating.

## Managed files and repository layout

### How it works

The chezmoi source lives in `chezmoi/` (a home-mirror tree). `chezmoi apply`
turns it into your home directory:

| chezmoi source | becomes | kind |
|---|---|---|
| `dot_zshrc.tmpl`, `dot_bashrc.tmpl`, `dot_gitconfig`, … | `~/.zshrc`, `~/.bashrc`, `~/.gitconfig`, … | **managed file** (copy/render) |
| `symlink_dot_tmux.conf` | `~/.tmux.conf` → `~/.tmux/.tmux.conf` | standard Oh My Tmux entrypoint |
| `dot_config/fish/` | `~/.config/fish/` | managed fish startup, functions, and completions |
| `dot_config/xxh/` | `~/.config/xxh/` | managed xxh package declarations |
| `dot_xxh/dot_xxh/config/xxh-plugin-fish-userconfig/fish/` | `~/.xxh/.xxh/config/xxh-plugin-fish-userconfig/fish/` | managed Fish upload staging |
| `dot_xxh/dot_xxh/config/xxh-plugin-bash-userconfig/` | `~/.xxh/.xxh/config/xxh-plugin-bash-userconfig/` | managed Bash upload staging |
| `dot_xxh/dot_xxh/config/xxh-plugin-prerun-tools/` | `~/.xxh/.xxh/config/xxh-plugin-prerun-tools/` | common tools and Vim source |
| `.chezmoiexternal.toml` OMB entry | `~/.oh-my-bash` | exact upstream archive; pinned revision, no self-update |
| `.chezmoiexternal.toml` Bash Tab entry | `~/.config/bash/fzf-bash-completion.sh` | external file; pinned revision |
| `private_dot_ssh/` | `~/.ssh/` (0700) | managed files; keys stay per-machine |
| `dot_vim/vimrc`, `dot_vim/config/` | `~/.vim/vimrc`, `~/.vim/config/` | **managed files**; xxh reuses the original profile |
| `dot_local/share/dotfiles/symlink_assets.tmpl` | `~/.local/share/dotfiles/assets/` → repository `assets/` | **symlink**; all shared resources |
| `dot_config/nvim/` | `~/.config/nvim/` | managed files, including lockfiles |
| `AppData/Local/symlink_nvim` | Windows AppData `nvim` → `~/.config/nvim` | relative platform path alias |
| `dot_hammerspoon/` | `~/.hammerspoon/` | managed files |
| `dot_sops.yaml` | `~/.sops.yaml` | managed file; public age recipient rules, private identity stays outside Git |
| `dot_claude/` | selected files in `~/.claude/` | managed files |
| `run_once_*` / `run_onchange_*` | packages and mise runtimes | scripts |

**Managed vs symlink:** ordinary settings are managed files; use links for shared
assets or a platform path alias. Runtime and private data stay local. Edit with
`chezmoi edit --apply ~/.zshrc`; for app-written managed files review `chezmoi status`
and `chezmoi diff`, then `chezmoi re-add` only the intended files.

### Shared assets

Chezmoi links the entire repository `assets/` directory at
`~/.local/share/dotfiles/assets/`. Add resources under `assets/` without adding
more deployment templates. Vim, Neovim, Bash and Zsh look under a configured
`$XDG_DATA_HOME/dotfiles/assets/` first if the requested file is readable,
then fall back to the managed home-relative path. Chezmoi creates the link
at the latter path only; it does not manage arbitrary XDG locations.
Local Vim needs no additional link, and xxh still packages selected resources.

For existing installations, preview and apply the new link and updated configs:

```sh
chezmoi diff
chezmoi apply
ls -ld ~/.local/share/dotfiles/assets
````

The old `~/.local/share/dotfiles/dashboard`, `greeting`, and `~/.vim/dashboard`
links are no longer managed. Inspect them with `ls -ld` and `readlink`; only
if they are the old links to the repository assets, remove the links with
`unlink` (never recursively remove an assets directory). No automatic cleanup is performed to avoid deleting
unrelated user data.

### Layout

| Folder | What |
|---|---|
| `chezmoi/` | chezmoi source — managed dotfiles, OS-branched via `.chezmoiignore.tmpl` |
| `chezmoi/dot_local/bin/executable_repos` | `~/.local/bin/repos` — sync configured Git repositories or repositories directly under a chosen directory |
| `assets/` | shared artwork and other resources; linked locally and selectively packaged by xxh |
| `chezmoi/dot_config/nvim/` | Neovim — managed LazyVim config |
| `chezmoi/dot_hammerspoon/` | macOS automation — managed config |
| `packages/` | package manifests — Brewfile (macOS/Linux), casks (macOS), Scoop (Windows) |
| `scripts/` | tooling: key generation, workspace identity, and Windows installers |
| `tools/db-tools/` | [Go database catalog and password tools](../tools/db-tools/README.md) — select account groups through navi |

### SOPS public recipient

`chezmoi/dot_sops.yaml` contains the public age recipient used for new SOPS files.
`chezmoi apply ~/.sops.yaml` deploys it into the home directory; SOPS discovers
it automatically from projects under `$HOME`. Keep age private keys outside Git.

### Cross-platform

`chezmoi/.chezmoiignore.tmpl` branches by OS. Linux skips macOS-only AeroSpace,
Hammerspoon, and casks. Windows aliases AppData Neovim to the managed `.config/nvim`, installs shared CLI tools
with Scoop, and manages Git Bash startup files alongside a PowerShell 7 all-hosts
profile. The Harlequin config generator is macOS/Linux-only; its build hook and wrapper are
excluded on Windows. Terminal appearance remains host-specific. **Windows is
scaffolded and must still be verified on a real machine after the migration.**

### Git identity and GitHub accounts

GitHub authentication and commit identity are separate concerns:

```text
SSH Host alias + IdentityFile
→ which GitHub account is used for fetch/push

Git includeIf + workspace config
→ which user.name / user.email is written into commits
```

The shared `~/.gitconfig` is copied from `dot_gitconfig` and includes the
machine-local `~/.gitconfig.local`. Default identity is created once during
`chezmoi init`; workspace-specific identity can be added with
`scripts/add-workspace-user.sh`. SSH host aliases live under `~/.ssh/config.d/`,
while private keys and real host entries stay outside this public repo.

### Secrets

Nothing private lives in this repo. `chezmoi apply` installs only the public config.
Personal agent instructions and skills belong to the private companion; its
`setup.sh` links shared instructions and supplemental docs into Pi's agent directory.
Pi settings and package declarations remain managed here.

The private `secrets` companion (real SSH hosts and Harlequin connection sources) owns
its own bootstrap — clone it and run its `./setup.sh`; see that repo's README for the
command. Public clones simply skip it. See [setup.md](setup.md#9-security).

> Comments inside the config files are in Korean, but the configs themselves are
> language-agnostic — the setup works the same regardless.
