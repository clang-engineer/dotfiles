# Neovim Configuration Guide

A single LazyVim-based configuration. Plugins and settings are modularized under `chezmoi/dot_config/nvim/lua/`.


## Installation and updates

- macOS/Linux: `chezmoi apply ~/.config/nvim` deploys ordinary files.
- Windows: apply the managed `~/.config/nvim` and the AppData path alias
  (`%LOCALAPPDATA%\nvim` for the default AppData location).
  Developer Mode or administrator privileges may still be required; not yet verified.
- Existing installations: see the [migration guide](migrate-managed-configs.md) first.

Edit the source with `chezmoi edit --apply ~/.config/nvim/init.lua`. Run
`nvim --headless "+Lazy sync" +qa` to synchronize plugins and inspect `:checkhealth`.
After intentional Lazy updates, review `chezmoi status` and
`chezmoi diff ~/.config/nvim/lazy-lock.json`, then
`chezmoi re-add ~/.config/nvim/lazy-lock.json` and review the Git diff.
The same applies to an intentionally changed `lazyvim.json`.
Private connection files and generated colors stay local; do not add them.

## Troubleshooting

- If `:checkhealth` output shows missing dependencies such as LuaRocks, node, or python3, install them via Brew/Scoop and run it again.
- If an error occurs during plugin installation, remove only the plugin directory (`rm -rf ~/.local/share/nvim/lazy` or Windows `%LOCALAPPDATA%\nvim-data\lazy`) and re-run `nvim --headless "+Lazy sync" +qa`. The parent data directory also contains undo history, swap recovery files, and local state.
- CopilotChat's default `<C-l>` resets the conversation in both normal and insert
  mode; this config disables that mapping to avoid accidental clearing. In normal
  mode, `<C-l>` keeps the existing right-window/tmux-pane navigation. Insert mode
  falls back to Neovim's native behavior (inserting a form-feed character), not
  navigation; press `<Esc>` first to move right. Use `<leader>ax` in normal mode
  when you intentionally want to clear the chat. Restart Neovim after changing
  `chezmoi/dot_config/nvim/lua/plugins/copilotchat.lua`.

## SOPS files

`trixnz/sops.nvim` opens SOPS files decrypted in Neovim, including files selected
with Enter in Snacks Explorer. Edit normally and use `:w` to re-encrypt.
The plugin's default behavior does not disable Neovim swap or persistent undo
for decrypted buffers. SOPS saves through temporary plaintext files; do not
treat this workflow as disk-free. Keep the age identity outside Git.

## Database UI (vim-dadbod)

`lang.sql` installs `vim-dadbod`, `vim-dadbod-ui`, and completion helpers automatically.

1. Edit `vim.g.dbs` in `chezmoi/dot_config/nvim/lua/config/options/dbui.lua`.
2. Open the UI with `:DBUIToggle`.
3. Use `<CR>` to expand schema/table entries; `:DBUIFindBuffer` opens SQL buffers by connection.

Common setup patterns:

- Use `postgres://` or `postgresql://` URLs (drop `jdbc:`).
- Keep credentials in `~/.pgpass` (never hardcode in URLs).
- Add `?connect_timeout=5` for unstable VPN/network links.

Useful commands: `:DBUI`, `:DBUIAddConnection`, `:DBUIToggle`.

## Debugging (DAP)

`lang.java` and `lang.kotlin` expose debug support. `:Dap*` commands activate once a Java/Kotlin buffer is open.

- Java/Kotlin launch debug flow: set a breakpoint (`<leader>db`), then `:lua require("dap").continue()` or `<leader>dc`.
- For attach workflows: run JVM with `--debug-jvm` (for example `./gradlew test --debug-jvm`), then attach from nvim.
- Java DAP output uses `integratedTerminal`, so results remain in nvim after the debug session ends.

## Neovim 0.11 compatibility

`nvim-treesitter` tracks `main`, which requires newer Neovim APIs. On older 0.11.x setups, a newer lockfile commit can cause query errors; verify the pinned commit in `lazy-lock.json` before forcing updates.

---

# Java Environment Setup

JDK environment variable injection is handled by the external plugin [clang-engineer/jvm-env.nvim](https://github.com/clang-engineer/jvm-env.nvim). Within dotfiles there is only the lazy spec (`chezmoi/dot_config/nvim/lua/plugins/jvm-env.lua`); the plugin itself is fetched from GitHub.

## Structure

```
dotfiles/chezmoi/dot_config/nvim/
└── lua/plugins/
    ├── jvm-env.lua                   # external plugin spec (options: jdtls/gradle major version)
    └── java.lua                      # wires nvim-jdtls to jvm-env env vars
```

## How It Works

1. lazy.nvim automatically calls `jvm-env.nvim`'s `setup(opts)` at startup (`lazy = false, priority = 100`)
2. Automatic OS detection (Windows/macOS/Linux)
3. Auto-discovers the JDK path and sets environment variables:
   - `JDTLS_JAVA_HOME` — for running jdtls (default: Java 21)
   - `GRADLE_JAVA_HOME` — for Gradle builds (default: Java 11)

## Usage

### Basic

No per-project setup required. Configured automatically when nvim starts.

### Per-Project Custom Versions

Create a `.nvim.lua` file:

```lua
require("jvm-env").setup({ jdtls = "21", gradle = "17" })
```

Auto-generate `.nvim.lua` with a Neovim command from the project root:

```vim
:JvmEnvInit 21 17    " omit args to use the active config
```

`.nvim.lua` is loaded per-directory via the Neovim 0.9+ `exrc` rule. Since `vim.o.exrc = true` is already enabled in `chezmoi/dot_config/nvim/lua/config/options/default.lua`, you only need to run `:trust` the first time you open nvim in that directory.

## Java Troubleshooting

### jdtls does not start

1. Check the Java paths:
```vim
:lua print(vim.env.JDTLS_JAVA_HOME)
:lua print(vim.env.GRADLE_JAVA_HOME)
```

2. Check jdtls status:
```vim
:LspInfo
```

### Project recognition errors such as "psd-RidEx does not exist"

**Delete the jdtls cache:**

```powershell
# Windows
rm -r -Force "$env:APPDATA\jdtls"
```

```bash
# macOS
rm -rf ~/Library/Caches/jdtls

# Linux
rm -rf ~/.cache/jdtls
```

Then restart nvim.

### Python-related errors

The jdtls wrapper requires Python:

```powershell
scoop install python
```

### QueryDSL Q-classes not recognized

The Q-classes were not generated, or jdtls cannot find the generated source path.

**1. Generate Q-classes:**

```powershell
# Windows
cd <project-root>
.\gradlew compileQuerydsl
# or
.\gradlew compileJava
```

```bash
# macOS/Linux
./gradlew compileQuerydsl
```

**2. Restart the LSP in nvim:**

```vim
:LspRestart
```

**3. If it still doesn't work:**

```powershell
# 1. delete the build folder and rebuild
.\gradlew clean build

# 2. clear the jdtls cache
rm -r -Force "$env:APPDATA\jdtls"

# 3. delete .classpath, .project (jdtls regenerates them)
rm .classpath, .project -ErrorAction SilentlyContinue
```

```bash
# macOS/Linux
./gradlew clean build
rm -rf ~/Library/Caches/jdtls  # macOS
rm -rf ~/.cache/jdtls          # Linux
rm -f .classpath .project
```

Then restart nvim.

**4. Check the generated source path (build.gradle):**

```groovy
sourceSets {
    main {
        java {
            srcDirs = ['src/main/java', 'build/generated/querydsl']
        }
    }
}
```

## Related Files

- [`clang-engineer/jvm-env.nvim`](https://github.com/clang-engineer/jvm-env.nvim) — external plugin for JDK detection/environment variable injection (source · README · vimdoc)
- `chezmoi/dot_config/nvim/lua/plugins/jvm-env.lua` — lazy spec for the external plugin
- `chezmoi/dot_config/nvim/lua/plugins/java.lua` — connects nvim-jdtls with jvm-env environment variables
- `:JvmEnvInit [jdtls] [gradle]` — command to generate `.nvim.lua` in the project root (provided by jvm-env.nvim)
