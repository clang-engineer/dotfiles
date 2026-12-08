# Tooling Integration Notes

이 문서는 `packages/Brewfile`에 패키지를 추가하는 것만으로 끝나지 않고,
**dotfiles에서 별도의 integration/setup을 추가한 도구**를 기록한다.

도구의 일반적인 사용법과 비교는 `clang-engineer/devkit`의 cheatsheet에 두고,
이 문서에는 이 저장소에서 실제로 어떤 설정을 추가했는지만 남긴다.

## Herdr trial

The Herdr TUI binary is managed by `brew "herdr"` in `packages/Brewfile`;
the separate Herdr desktop app is not part of this trial.

`chezmoi/dot_config/herdr/config.toml` keeps Herdr separate from tmux and
matches its native workspace/tab/pane actions to the active tmux prefix map:
`Ctrl+b d` detach, `c` new tab, `,` rename, `&` close tab, `%` / `"` split,
`h/j/k/l` or arrows move between panes, `H/J/K/L` or `Ctrl+arrows` resize
panes, `o` cycle, `;` last pane, `x` close, `z` zoom, `1..9` switch tabs,
`Ctrl+h/l` previous/next tab, `(`/`)` previous/next workspace, `$` rename
workspace, `s` workspace picker, `w/g` go to, and `r` reload config.
Herdr's tab-name prompt is disabled, so `Ctrl+b c` creates a tab immediately
like tmux's new-window binding.
`Ctrl+Shift+L` checks the focused pane's foreground process. Only in an
interactive shell does it send `Ctrl+L` for the shell's clear-screen action;
it leaves OMP and other foreground programs untouched. This uses `jq`,
already required by the Vim/Herdr navigation integration.
`Ctrl+b ?` shows the effective Herdr bindings.
`Ctrl+b &` and `Ctrl+b x` open confirmation popups before closing the focused
tab or pane; Herdr's built-in close actions do not confirm either one.

Herdr has its own plugins for the tmux-style workflows used here. `chezmoi apply`
installs three pinned third-party plugins and links one local plugin after Homebrew:

- [`vim-herdr-navigation`](https://github.com/paulbkim-dev/vim-herdr-navigation)
  provides `Ctrl+h/j/k/l` across Herdr panes and Vim/Neovim splits. chezmoi
  downloads the matching editor adapters at commit
  `7873100eb47212269005c693effb2a844986b30f` into each editor's
  `after/plugin/`. Neovim falls back to `vim-tmux-navigator` at a split edge
  outside Herdr; its original command/key specification stays in place. Vim's
  upstream adapter activates only inside Herdr.
  Harlequin receives `Ctrl+J` for query execution via
  `HERDR_NAV_PASSTHROUGH_RE` in the shared shell environment; use `Ctrl+b j`
  to move to a lower Herdr pane from Harlequin.
- [`herdr-resurrect`](https://github.com/ntindle/herdr-resurrect) saves a
  snapshot with `Ctrl+b Ctrl+s` and restores the last snapshot with
  `Ctrl+b Ctrl+r`; `Ctrl+b r` still reloads Herdr configuration. Herdr already
  restores workspace/tab/pane layout and cwd after a server restart. This
  plugin additionally snapshots running programs and can relaunch allowlisted
  commands in idle panes. Event-driven snapshots are enabled by the plugin;
  automatic *restore* is off by default. Review its allowlist before restoring
  commands. Snapshot files may contain paths, command arguments, and agent
  session references: keep the plugin's state directory private.
- [`herdr-pluck`](https://github.com/rmarganti/herdr-pluck) uses `Ctrl+b f`
  to hint-select and copy a token visible in the focused pane. This is a
  tmux-fingers-style picker, not a replacement for tmux-open's copy-mode `o`.
- `chezmoi/dot_config/herdr/tmux-equalize/` provides `Ctrl+b E` with tmux's
  focused-pane rule: spread the nearest unbalanced sibling group, climbing to
  its parent only if the closer group is already balanced. Herdr's binary
  same-axis splits are grouped into a tmux-style multi-pane row or column.
  Perpendicular subtrees retain their internal ratios. Requires Node.js.
  Herdr enforces its own minimum pane sizes and cell rounding, so exact pixel
  sizes can differ from tmux even when the focused-group selection matches.

Herdr's direct chords take `Ctrl+l` (shell clear screen), `Ctrl+k` (kill line),
and potentially `Ctrl+h` (Backspace); `Ctrl+b h/j/k/l` remain available for
prefix navigation.

`herdr plugin list` shows the registered plugins; `herdr plugin action list`
shows available actions. Their code runs as the local user, not in a sandbox.
The install script pins Git revisions, while Pluck's build step downloads a
versioned upstream release binary. Review upstream code and release assets
before updating a pinned revision. `Ctrl+b [` opens Herdr's native copy mode.
Herdr 0.9.5 cannot bind `o` inside native copy mode to open the current
selection: copy-mode keys are not user-extensible, and plugin keybindings lose
the selection before passing context (upstream issue
[#3380](https://github.com/herdrdev/herdr/issues/3380)). Do not treat Pluck's
separate URL-hint action as equivalent to tmux-open.
The sesh picker (`Ctrl+b T`) and sessionx do not carry over. Herdr's workspace
picker is not tmux's window picker; `Ctrl+b p` cannot paste a tmux buffer.
Use Ghostty's own clipboard paste.

When Herdr runs inside tmux, detach Herdr alone with `Ctrl+b`, `Ctrl+b`, `d`
(pressed in sequence). tmux consumes the first prefix and forwards the second
`Ctrl+b` to Herdr; `d` then follows Herdr's configured `prefix+d`. Plain
`Ctrl+b`, `d` detaches the outer tmux session instead.

## sesh

`chezmoi/dot_tmux.conf.local.tmpl`에서 `prefix + Shift+t`로 내장 선택기를 연다.

```tmux
bind-key T display-popup -h 90% -w 70% -E "sesh picker -i"
```

기존 tmux 세션, zoxide 디렉터리 이력, sesh에 등록한 세션을 검색해 선택한다.
기존 세션은 전환하고, 세션이 없는 디렉터리는 새 세션을 만든다.
별도 시작 명령 없이 새 세션은 해당 디렉터리의 셸 하나로 시작한다.

## workmux sidebar + OMP

`packages/Brewfile` installs [workmux](https://workmux.dev/) via its Homebrew tap.
It is a CLI that uses the existing tmux server, not a TPM plugin or a replacement
for tmux. `chezmoi/dot_tmux.conf.local.tmpl` binds `prefix + b` to
`workmux sidebar`, which toggles across tmux sessions.

`chezmoi/private_dot_omp/private_agent/extensions/.chezmoiexternal.toml`
pins workmux's OMP status extension under `~/.omp/agent/extensions/`. The
extension registers the OMP pane and reports working/waiting/done to workmux.
After `chezmoi apply`, reload tmux (`prefix + r`), restart OMP to load its
extension, then toggle the sidebar with `prefix + b`. From any existing
tmux pane, `workmux sidebar` does the same; `workmux add` and worktrees are optional.
The sidebar tracks agent panes, not the internal OMP subagent roster (`Alt+A`).

Upstream: [sidebar](https://workmux.dev/guide/sidebar/),
[OMP status integration](https://workmux.dev/guide/status-tracking/#oh-my-pi-setup).

## tmux-fingers

`chezmoi/dot_tmux.conf.local.tmpl`에서 OMT의 TPM 연동으로 설치한다.

```tmux
set -g @plugin 'Morantron/tmux-fingers'
```

기존 tmux-fzf를 대체한다. 기본 `prefix + F`로 현재 pane의 경로·SHA·IP 등에
문자 힌트를 표시하고, 힌트를 입력해 tmux 버퍼와 시스템 클립보드로 복사한다.
Shift와 함께 선택하면 붙여넣고, Escape로 취소한다. OMT의 PathPicker
바인딩은 이후 로드되는 fingers가 덮어쓰므로 별도 실행 바인딩은 추가하지 않는다.

점프 모드는 기본 `prefix + J`를 사용한다. 기존 pane 크기 조절 바인딩은
fingers의 점프 모드가 덮어쓴다.

macOS에서는 `packages/Brewfile`의 Homebrew `tmux-fingers` 패키지가
실행 바이너리를 설치하고, TPM은 플러그인을 로드한다. chezmoi 외부 파일이나
`~/.local/bin/tmux-fingers` 설치는 사용하지 않는다. 다른 플랫폼에서는
upstream의 최초 실행 설치 마법사를 사용한다.

`prefix + Tab`의 extrakto는 화면·Scrollback 검색 추출용으로 유지하고,
프로젝트 디렉터리 기반 세션 생성·전환은 기존 sesh를 사용한다.

## tmux-sessionx

`chezmoi/dot_tmux.conf.local.tmpl`에서 OMT의 TPM 연동으로 설치한다.

```tmux
set -g @plugin 'omerxx/tmux-sessionx'
```

추가 옵션 없이 기본 `prefix + O` (`Shift+o`)로 세션·윈도우 검색과
미리보기를 연다. 기존 `prefix + o`의 다음 pane 이동은 유지한다.
필수 의존성인 fzf (`fzf-tmux` 포함)와 bat은 기존 Brewfile 선언을 사용한다.
zoxide 자동 경로 매칭 옵션은 기본값인 off로 두며, 프로젝트 진입용 sesh도
그대로 유지한다.

## tmux-open

`chezmoi/dot_tmux.conf.local.tmpl`에서 OMT의 TPM 연동으로 설치한다.

```tmux
set -g @open-editor-command 'nvim'
set -g @open-S 'https://www.google.com/search?q='
set -g @plugin 'tmux-plugins/tmux-open'
```

Copy Mode에서 선택한 텍스트에 다음 동작을 적용한다.

| 키 | 현재 설정 |
|---|---|
| `o` | macOS `open`으로 파일·URL을 기본 앱에서 열기 |
| `Ctrl+o` | Neovim으로 파일 열기 |
| `Shift+s` | 선택 문구를 Google에서 검색 |

vi Copy Mode의 기본 `o`(`other-end`)는 사용하지 않으므로 의도적으로
덮어쓴다. tmux 서버의 `$EDITOR` 유무와 관계없이 Neovim을 사용하도록
`@open-editor-command`를 지정한다. 검색 바인딩도 `@open-S`로 명시한다.

`Ctrl+o`는 원래 pane에 `nvim -- "선택한 경로"`와 Enter를 보내므로
셸 프롬프트에서 사용한다. 실행 중인 다른 프로그램에 명령을 보내지 않도록
주의한다. 웹 검색 전에 선택 문구에 토큰·개인정보가 없는지도 확인한다.
기존 extrakto의 `prefix + Tab`과 tmux-fingers의 `prefix + F`는 유지한다.

## tmux Copy Mode 커스텀 키

커스텀 바인딩은 독립 플러그인
[`tmux-vim-copy`](https://github.com/clang-engineer/tmux-vim-copy)에서 관리한다.
`chezmoi/dot_tmux.conf.local.tmpl`에서 tmux-open 뒤에 TPM 플러그인으로 선언한다.

```tmux
set -g @plugin 'clang-engineer/tmux-vim-copy'
```

기존 `~/.config/tmux/keybindings.conf` 복사본과 `source-file`은 제거한다.
tmux 3.7+와 Python 3.9+가 필요하며, 별도 뷰어 대신 기존 Copy Mode를 쓴다.
`v`·`V`·`Ctrl+v` 선택 전환, `i`/`a` 텍스트 오브젝트, `y`/`yy`, `gg`·`ge`·`gE`,
`zt`·`zz`·`zb`를 제공한다. 지원 키는
[tmux cheatsheet](https://github.com/clang-engineer/devkit/blob/main/reference/cheatsheets/tmux.md)에 정리한다.

`o`·`Ctrl+o`·`Shift+s`는 tmux-open에 남겨두고, 선택 끝 교환에는 기본 `O`를
쓴다. 기본 복사 정책은 복사 후 Copy Mode 종료이며,
`@vim-copy-yank-exit off`로 선택·Copy Mode를 유지할 수 있다.
숫자 반복은 기존 tmux 이동 키에서 유지되고, 새 helper 동작의 숫자 접두사는
지원하지 않는다. `g`·`z`는 접두사이므로 기존 단일 키 동작은 `gg`·`zz`로 쓴다.

괄호는 중첩·여러 줄·터미널 폭 줄바꿈을 처리한다. 따옴표는 논리적인 한 줄에서
찾는다. 프로그래밍 언어 문법을 해석하지 않으며, 복합 emoji가 있는 줄의
helper 선택은 오류 메시지와 함께 기존 선택을 유지한다.

## Atuin

### fzf 대신 사용하는 이유

fzf의 `Ctrl-R`은 셸 히스토리를 퍼지 검색하는 기능이고, Atuin은 명령 이력을
별도 SQLite DB에 저장하고 검색하는 도구다. 히스토리 검색에는 Atuin을 사용해
디렉터리·세션 등 실행 맥락으로 범위를 좁히고, 실행 시각·소요 시간·종료 코드도
함께 기록한다. 프로젝트별로 이전 명령을 다시 찾는 용도에 적합하다.

단순히 최근 명령을 문자열로 찾는 용도라면 fzf만으로도 충분하다. Atuin은 별도
초기화와 DB 관리가 추가되는 대신 히스토리 관리 기능을 제공한다.
fzf 자체를 대체하는 것은 아니며 파일·디렉터리 선택에는 계속 사용한다.

### 설치

`packages/Brewfile`:

```ruby
brew "atuin"
```

### 추가 셋업

`chezmoi/dot_zshrc.tmpl`에서 fzf를 먼저 초기화한 뒤 Atuin을 초기화한다.

```zsh
if command -v atuin &>/dev/null; then
  eval "$(atuin init zsh)"
fi
```

초기화 순서를 이렇게 둔 이유는 기존 fzf shell integration의 `Ctrl-R` history
binding을 Atuin이 최종적으로 가져가게 하기 위해서다.

현재 역할 분담:

```text
Ctrl-R -> Atuin history
Ctrl-T -> fzf file/path picker
Alt-C  -> fzf directory picker
```

Atuin sync는 현재 필수 설정이 아니다. 동기화를 켜기 전에는 command argument에
secret/token이 기록될 수 있으므로 history filtering 정책을 먼저 검토한다.

## Yazi

### 설치

macOS/Linux의 `packages/Brewfile`:

```ruby
brew "yazi"
brew "ouch"
brew "duckdb"
brew "glow"
```

Windows의 `packages/scoop-packages.txt`:

```text
yazi
```

### 추가 셋업

실행 명령은 `yazi`다. 별도의 `y` 단축 함수나 종료 시 셸 디렉터리 이동은 설정하지 않는다.

macOS/Linux에서는 `chezmoi apply`가 관리하는 `~/.config/yazi/package.toml`의
고정 버전 플러그인을 `ya pkg install`로 복원한다. `bookmarks.yazi`를 포함한
플러그인은 새 환경에서 `ya pkg add`로 각각 재등록할 필요가 없다.
현재 고정된 `bookmarks.yazi`는 Yazi 26에서 제거된 `ya.mgr_emit`를 호출하므로
설치 훅이 `packages/yazi-bookmarks-emit.patch`로 이동 호출을 수정한다.
`m`으로 북마크 저장, `'`으로 이동, `bd`로 삭제, `bD`로 전체 삭제한다.
북마크는 세션 간 유지되지만 DDS 상태 파일(`~/.local/state/yazi/.dds`)은
관리하지 않는다. 저장된 북마크까지 옮기려면 해당 상태를 별도로 이전해야 한다.
`ouch.yazi`는 압축 파일 내용을 미리 보여주며 `C`로 선택 파일을 압축한다.
`duckdb.yazi`는 CSV·TSV·JSON·Parquet·XLSX·DuckDB 파일을 미리 보여준다.
`gH`/`gL`로 미리보기 열을 좌우로 스크롤한다. 일반 텍스트와 범용 `.db`
파일은 다른 미리보기를 유지하기 위해 DuckDB 규칙에서 제외한다.
DuckDB 실행 파일은 Brewfile에서 설치한다.
`T`는 `toggle-pane.yazi`로 미리보기 영역을 최대화하거나 원래 크기로 되돌린다.
`l`은 `smart-enter.yazi`로 디렉터리에 들어가거나 선택한 파일을 연다.
Markdown 미리보기에는 현재 Yazi API와 맞지 않는 `glow.yazi` 대신 공식
`piper.yazi`에서 `glow`를 실행한다. Office 문서는 `office.yazi`가
LibreOffice로 PDF를 만든 뒤 `pdftoppm`으로 미리보기 이미지를 생성한다.
macOS에서는 `packages/Brewfile.cask`의 LibreOffice와
`~/.local/bin/libreoffice` 링크를 사용하고, Linux에서는 배포판의
`libreoffice` 실행 파일이 PATH에 있어야 한다. 설치 훅은 Office 플러그인의
구형 Yazi 이벤트·미리보기 API 호출을 `packages/yazi-office-emit.patch`로 수정한다.
스프레드시트 `.xlsx`는 기존 DuckDB 표 미리보기를 유지한다.
Windows Git Bash에서는 native `mise activate bash`가 세미콜론 구분 `PATH`를
내보내므로 `.bashrc`가 mise shims를 직접 추가한다.

따라서 사용 기준은 다음처럼 나눈다.

```text
목적지를 알고 있음       -> zoxide (`z`)
구조를 보면서 찾아야 함  -> Yazi (`yazi`)
```

## AeroSpace + JankyBorders

### 운영 원칙

AeroSpace는 주력 앱만 workspace에 자동 배치하고, 이 앱들은 AeroSpace 기본 tiling
동작을 그대로 사용한다. 그 외 미지정 앱은 catch-all 규칙으로 floating 처리한다.

```text
1: Browser   -> Chrome / Safari / Claude / ChatGPT : tiling
2: Terminal  -> Ghostty                            : tiling
3: Company   -> Teams / Outlook                    : tiling
4: JetBrains -> IntelliJ / DataGrip                : tiling
그 외 앱                                              : floating
```

`Alt-H/J/K/L`의 `focus`는 tiled 창 안에서만 이동하는 키가 아니라 현재 workspace의
창 포커스를 방향 기준으로 이동하며, tiled와 floating 창 사이도 이동할 수 있다.

Chrome DevTools를 별도 창으로 분리한 경우에는 일반 Chrome과 같은 app-id를 사용하므로
window title에 `DevTools`가 포함된 창만 floating 예외로 둔다. 일반 Chrome 창은 계속
tiling을 유지한다.

### JankyBorders

AeroSpace tiling에서 현재 focus 창을 더 쉽게 식별하기 위해 JankyBorders를 사용한다.
`packages/Brewfile`에서 `FelixKratz/formulae`의 `borders` formula를 설치하고,
Homebrew의 third-party tap trust 정책 때문에 해당 formula만 명시적으로 trust한다.

AeroSpace의 `after-startup-command`에서 GUI PATH 문제를 피하기 위해 Homebrew 절대
경로로 실행한다. 현재 스타일은 JankyBorders 공식 README 예시값을 그대로 사용한다.

```text
active_color   = 0xffe1e3e4
inactive_color = 0xff494d64
width          = 5.0
```

`after-startup-command`는 `aerospace reload-config` 시 다시 실행되지 않고 AeroSpace
프로세스가 실제로 시작될 때만 실행된다. 실행 여부는 다음처럼 확인할 수 있다.

```bash
ps aux | grep -i '[b]orders'
```

## Global Git quality hook + prek

### 설치

`packages/Brewfile`에서 공통 검사 도구를 설치한다.

```ruby
brew "shellcheck"
brew "shfmt"
brew "stylua"
brew "prek"
```

### 전역 hook

`chezmoi/dot_gitconfig.tmpl`에서 Git의 전역 hook 경로를 지정한다.

```ini
[core]
    hooksPath = ~/.config/git/hooks
```

chezmoi가 `~/.config/git/hooks/pre-commit`을 관리한다. 이 hook 자체에는 검사 로직을
넣지 않고, 공통 prek config를 호출하는 얇은 진입점으로 유지한다.

```bash
prek run --config "$HOME/.config/prek/global.yaml"
```

공통 검사 정의는 `chezmoi/dot_config/prek/global.yaml`에 둔다.

```text
Shell -> ShellCheck + shfmt --diff
Lua   -> Stylua --check
```

`typos-cli`는 수동 검사 도구로 설치하지만 전역 hook에는 등록하지 않는다.
Lua 포맷은 Neovim과 Hammerspoon 각각의 `stylua.toml`에서 2칸 들여쓰기를 지정한다.

즉 검사 종류나 옵션을 바꿀 때는 hook shell script가 아니라 global prek config만
수정하면 된다.

### repository별 확장

전역 hook은 공통 최소 검사만 담당한다. repository 루트에
`.pre-commit-config.yaml`이 있으면 같은 hook이 이어서:

```bash
prek run
```

을 실행한다. Java/Node/Python 등 프로젝트별 lint/test는 각 repository의 config에
두고, 전역 검사와 중복되는 hook은 넣지 않는 것을 원칙으로 한다.

```text
git commit
  -> ~/.config/git/hooks/pre-commit
       -> ~/.config/prek/global.yaml
       -> .pre-commit-config.yaml 있음?
            -> repo 전용 prek run
```

별도로 각 repository에서 `prek install`을 할 필요는 없다.

## chezmoi apply와 Homebrew

`chezmoi/run_onchange_after_05-brew-bundle.sh.tmpl`은 `packages/Brewfile`과 macOS
cask Brewfile의 hash를 추적한다. 패키지 선언이 바뀌면 `chezmoi apply`가 자동으로:

```bash
brew bundle --no-upgrade --file=...
```

을 실행한다.

`--no-upgrade`를 사용하므로 기존 설치 패키지를 일괄 업그레이드하지 않고 누락된
패키지를 설치하는 데 집중한다.

## Themes (macOS/Linux)

[`Tinty`](https://github.com/tinted-theming/tinty) is the theme manager.
Use its native commands, not a dotfiles wrapper:

```sh
chezmoi diff
chezmoi apply
tinty sync
tinty apply base16-dracula
tinty current
```

`sync` downloads/updates the scheme catalog and official template repositories;
`apply` selects their prebuilt app themes and runs the configured hooks.
In Fish, `tinty apply ` and `tinty info ` complete available scheme IDs with
Tab. Shift+Tab opens a family-first fzf picker ordered by the family's GitHub
Stars (Radar), with a distinct variant count per family. A fixed-width `⁸`
column between Stars and the family name means at least one Tinted8 scheme is
available in the local Tinty catalog, not that every app integration supports
it. Families without Tinted8 leave that column blank. Enter on any family
opens its available variants (including Base16, Base24, and Tinted8), even when only one
scheme is available. The variant list keeps the family's representative Stars
in its header, not as a separate score for each scheme. Each row shows
16/24/T8, a `󰖨` icon for every light variant (including names containing
“light”), and a `` icon for exact native tmux layout matches. Other schemes
still receive Tinty tmux colors.

Both picker screens show the current family's display name and exact Scheme ID
on the top border (no extra header row). A `*` marks the current family in the
family list and the exact current scheme in its variant list. If `tinty current`
is not in the picker catalog, the border shows the ID alone and no row is marked;
if no scheme is active, the label is omitted. The current scheme is read once
when opening the picker.
Both screens show the selected full Scheme ID above the `tinty info` color
preview; search the family first, then its variants. The family preview also
shows the Radar representative repository's creation and last push dates when
cached. These are repository events, not first/last commit dates; missing Radar
metadata is shown as `-`. In the variant list,
Backspace deletes search text or returns to the family list when the query
is empty, restoring the family search query and selected position within its
filtered results. Variant search starts empty when entering a family.
Enter inserts the exact applicable ID; Escape leaves the command
unchanged. Unmatched families remain selectable without an invented Star
ranking. Tab retains Tinty's native list, including Tinted8. The picker
requires `jq`; without it Shift+Tab retains standard fzf completion. Rankings
and family metadata refresh at most daily and use cached values offline;
older family metadata falls back to the legacy ranking. Outside the theme
picker, Shift+Tab first opens Fish's searchable completion list. Pressing it
again while that list is open cancels the temporary selection and opens fzf
from the original input. This also works when Tab opened the Fish list.
Keys inside fzf retain fzf's own behavior. Run `tinty sync` first to download
the catalog. `tinty gallery` opens a browser gallery for preview and application;
it takes no scheme argument.

The managed configuration is
`chezmoi/dot_config/tinted-theming/tinty/config.toml`. Edit that source to change
targets. Use Tinty v0.35.0 or newer: native `write-to-file` deploys Neovim,
Vim, Ghostty, Yazi and lazygit themes without hooks. The official
`tinted-delta` item supplies Git configuration for Base16/Base24 without a
custom hook. Chezmoi pre-creates Neovim's `colors/` directory so older Tinty
installations can also write the generated colorscheme. fzf inherits the
terminal palette without a hook. Harlequin theme matching and native tmux
layout management live under `hooks/`. The flat `harlequin.py` hook excludes
its own directory from Python imports to avoid shadowing the installed
Harlequin package; tmux keeps its own directory because it has multiple
cooperating files.
Start with **Base16**: it is the common supported system
across these integrations. Base24 and Tinted8 are different palette systems,
not higher-quality versions, and not all configured targets support them.
Most targets use Tinted renditions, not the original app-specific
Dracula/Catppuccin palettes; native tmux ports are the exception.

| Application | Tinty integration |
| --- | --- |
| Ghostty | Native `write-to-file`; manually reload configuration to apply the theme |
| Neovim | `tinted-nvim` for Base16/Base24/Tinted8; native `write-to-file` deploys the selected loader |
| Vim (local) | Native `write-to-file` with official `tinted-vim` for Base16/Base24; Tinted8 leaves the previous Vim theme unchanged |
| tmux | `tinted-tmux` colors plus theme-author statusbars where available; otherwise OMT layout with Tinty-driven ANSI colors |
| fzf | Native `--color=base16`, inheriting the terminal's 16 ANSI colors; no Tinty hook |
| Yazi | Native `tinted-scheme` flavor; other theme settings, layout and keymaps are preserved |
| delta | Official `tinted-delta` Git config for Base16/Base24; Tinted8 retains the last Delta theme |
| lazygit | Official theme merged after native config through `LG_CONFIG_FILE`; explicit user overrides win |
| Harlequin | Matching installed native theme; otherwise `textual-light`/`textual-dark` according to the Tinty variant |

After the first apply, open a new shell so the lazygit merge environment and
fzf's managed options file are loaded. Later fzf invocations inherit the active
terminal palette; Delta uses the selected Base16/Base24 scheme. Reopen lazygit,
Yazi, and Neovim. Tinty's `write-to-file` deploys
the selected `tinted-nvim` loader to `colors/tinted-theming.vim`; the
`tinted-nvim` plugin provides the palette and highlights for Base16, Base24,
and Tinted8. Existing Neovim sessions keep their theme. Run `chezmoi apply`,
`tinty sync`, and `nvim --headless "+Lazy sync" +qa` on a new machine before
`tinty apply tinted8-catppuccin-latte`.

Local Vim enables truecolor and loads the unmodified upstream theme on startup;
no Vim colorscheme plugin is required. The theme defines its own RGB colors;
Vim's `background` option is no longer forced to Tinty's scheme variant. Plugins
that rely on this option may follow Vim's terminal detection instead. Its explorer uses a continuous `│` divider
rather than Vim's dotted `|`; split separators keep the editor background
after changing colorschemes. Tinty skips Vim for unsupported Tinted8 schemes;
Vim retains its previously applied theme (or its default colors on a fresh
installation). No custom cross-system fallback is performed. Restart Vim or run
`:colorscheme tinted-theming` after changing schemes.

Bufferline derives tab colors from the active theme. Its local configuration
clears LazyVim's native Catppuccin overrides, whose name match also catches
Tinted IDs such as `tinted8-catppuccin-latte` and otherwise applies dark tab colors.

Delta loads the official `tinted-delta` configuration through
`~/.local/share/tinted-theming/tinty/tinted-delta-configs-file.gitconfig`.
The selected Base16/Base24 config supplies syntax colors and light/dark diff
styles, including when Lazygit's diff renderer redirects Delta's output.
`tinted-delta` does not support Tinted8: Tinty leaves the previously selected
Delta config unchanged (or Delta defaults on a fresh installation), so its
colors may not match the new terminal palette. Run `chezmoi apply`, `tinty sync`
and reapply the active scheme after upgrading; reopen Lazygit to refresh its
diff. Git navigation, line numbers and layout are unchanged. The old
generated `delta/theme.gitconfig` is no longer included and can be removed
manually.

The dashboard uses the shared [`assets/dashboard/`](../assets/dashboard/) text files;
only the Neovim renderer defines its colored accents.
The dashboard ASCII art derives its colors from Neovim highlight groups on
`ColorScheme` instead of using fixed hex colors; its bold and italic accents
remain unchanged.

Harlequin's global Tinty hook updates only `theme` in every existing profile
of `$HARLEQUIN_CONFIG_PATH` (default: `~/.config/db/harlequin.toml`).
It reads the installed Harlequin theme registry rather than maintaining a
scheme-name mapping. For example, `tinted8-catppuccin-latte` selects the native
`catppuccin-latte`; unmatched schemes select `textual-light` or `textual-dark`.
This selects native colors, not Tinty's exact palette. Connections, keymaps,
and TOML comments are preserved; the rewritten file is mode 0600.
The hook uses Harlequin's own Python environment (Homebrew/uv/pipx layout).
Without Harlequin or a profile file it does nothing: generate profiles first,
then reapply the Tinty scheme. The profile generator preserves these selections;
reapply after adding profiles, and restart Harlequin to see the new theme.

After `tinty apply`, reload Ghostty's configuration manually (default macOS
shortcut: `Cmd+Shift+,`). For tmux, `tinty apply` resets the
running server to OMT, then applies Tinty colors and any matching native
statusbar. The same order runs on tmux startup/reload, so a previous statusbar
cannot leak into the next theme.

Native tmux ports installed by `chezmoi apply`: Catppuccin (four flavors),
Rosé Pine (main, moon, dawn), Dracula, Nord, Gruvbox (dark/light), Everforest
(dark/light hard, medium, soft; unqualified Everforest uses dark-medium),
Tomorrow (default/night/eighties), and the first-party Nightfox variants
(Nightfox, Carbonfox, Dawnfox, Dayfox, Duskfox, Nordfox, Terafox), Tokyo Night
(night/day/moon/storm), and Ukiyo (Kanagawa, Solarized and OneDark variants).
These trusted upstream tmux configs may execute shell code; Catppuccin is pinned
to v2.3.2. Matching Base16 and Base24 IDs use the same native tmux port.
Catppuccin's status modules are explicitly placed by `native-themes.json`:
session on the left, application and metrics on the right. Session foregrounds
resolve from the current palette when switching between dark flavors and Latte.
Other schemes retain OMT's status layout, with Tinty colors from Ghostty and
`tinted-tmux`. Native plugin palettes may differ from Tinted renditions in
other apps.

The native registry and apply hook live under `hooks/tmux/`. The registry is
the single source of theme-to-repository mappings, entrypoints and dependencies.
Chezmoi's `.chezmoiexternals/tmux-themes.toml.tmpl` reads that JSON directly:
all registered repositories install to `~/.local/share/tmux/themes/`.
Catppuccin uses the v2.3.2 archive; other repositories use Git externals with
a weekly refresh and fast-forward-only pulls. Use `chezmoi -R apply ~/.local/share/tmux/themes`
to refresh them explicitly. Unlike the old lazy installer, the first
`chezmoi apply` downloads all registered themes. The old
`tinted-theming/tinty/native-repos` cache under the XDG data directory remains
untouched and can be removed manually once the new layout works.
The apply hook performs no Git operations; missing native dependencies fall
back to the official palette and OMT layout. Run `tinty apply <scheme-id>`
after migration to regenerate native config with the new paths.
TPM continues to manage ordinary tmux plugins; it does not load every native
statusbar at startup. Tinty items require scheme-named theme files, whereas
native tmux plugins have different executable entrypoints and dependencies.
Keeping this small selective loader preserves the original layouts without
registering every theme as an active TPM plugin.

The GitHub Stars ranking measures scheme popularity, not native tmux support.
For example, the color-only dedicated Solarized port is not registered;
Solarized uses Ukiyo's native layout instead.

Choosing a Base24 scheme does not update the Base16-only Yazi and lazygit targets.
For a consistent theme across these integrations, select a `base16-…` scheme.

After changing Tinty items, run `tinty sync` and `tinty apply <scheme-id>`.

Chezmoi places app configs under its usual home-directory targets. The native
`write-to-file` paths deliberately match these targets: `~/.config/nvim`,
`~/.config/ghostty`, `~/.config/yazi`, and `~/.config/tinted-theming/tinty/generated`.
Tinty expands `~`, not shell environment variables. If you use a non-default
`XDG_CONFIG_HOME`, `NVIM_APPNAME` or `YAZI_CONFIG_HOME`, adjust the corresponding
`write-to-file` path explicitly. Tinty creates parent directories and writes the
complete generated file directly (not via an atomic rename). These files are
theme artifacts, not user configuration. Chezmoi's Yazi `theme.toml` selects
`tinted-scheme`; run `tinty apply` before opening Yazi on a fresh installation.

Other apps keep their own native settings, not a Tinty hook. Chezmoi selects
bat's `base16-256` theme on new installs and replaces a previous Dracula selection
without discarding other bat options; its ANSI colors follow the terminal.
Starship uses its own local config (or defaults); its ANSI color names also follow the
terminal when no named palette is selected. Chezmoi no longer manages the
Starship prompt. Atuin, btop, eza, lazydocker, and Harlequin do not
automatically follow new Tinty selections. An explicit `BAT_THEME` export
takes precedence over bat's native config.

The former themeset runtime is not used. The native tmux provider mapping
is managed under `chezmoi/dot_config/tinted-theming/tinty/hooks/tmux/`; native repositories
use the data cache described above. Existing themeset files are left
untouched but are no longer loaded.
Delta and fzf inherit the terminal palette. There are no separate bundled
fzf or Delta themes. Windows remains
independently configured. Shell syntax highlighting, OpenCode, Claude Code,
JankyBorders and desktop GUI application themes remain independently managed.

## fzf and shell integration

`chezmoi/.chezmoidata/fzf.yaml` is the single source for Bash/Zsh/Fish fzf
settings. `fileCommand` uses `fd --type f --exclude .git` for both plain
fzf and Ctrl+T: only non-hidden, non-ignored files are listed. `.git`
directories are excluded and fd's default ignore rules (including `.gitignore`)
still apply. Fish Ctrl+T also searches from the directory parsed from the current
token. Piped input bypasses this command.

In both the Ctrl+T file picker and Ctrl+F / `rg.fzf` content picker, Shift-H
toggles hidden files and Shift-I toggles ignored files independently. Both
states start off. The `hidden:off ignored:off >` prompt shows both states; each key reloads the list while
retaining the current query (including `rg.fzf`'s result filter). `.git` stays
excluded in every state. The Fish Ctrl+T widget retains its parsed search
directory on reload. These bindings do not affect piped fzf input.

On macOS, Ctrl+Y copies the selected file's absolute path, shows confirmation
on the fzf header border for two seconds, then restores its `FILES` label
without closing the picker. Repeated copies restart the timer.

`ctrlT` holds common picker options; `ctrlTByOS` adds options for the chezmoi
target OS. `ctrlTHeader` and `ctrlTHeaderByOS` provide the shared multiline header
and platform-specific help. Each shell template renders these values before initializing fzf;
there is no runtime config loader. Edit the YAML and run `chezmoi apply` to update
the generated shell files.

### navi command catalog

Fish Ctrl+G inserts a navi command for review before execution. Chezmoi
manages personal cheats in the exact directory `~/.config/navi/cheats/`;
cheats absent from the source are removed on apply. No tldr pages are imported
into navi. Use the separate `tlrc` client for tldr examples.
`~/.config/navi/config.yaml` points navi at the managed cheats, so direct
`navi` and the Fish widget use the same entries. Its fzf options keep the
picker open for explicit confirmation even when only one command or variable
value matches. Previous `navi repo add` imports remain outside the active
search path. xxh bundles the navi binary without cheats.
Harlequin profile selection, profile regeneration, and the SSH tunnel command
live in `chezmoi/dot_config/navi/exact_cheats/harlequin.cheat`. Each file
in `chezmoi/dot_config/navi/forwards/` is named after an SSH host alias and
contains labeled forwarding targets; navi selects the host, then its target.

The local catalog also includes recurring Gradle builds, Docker Compose stack
startup/shutdown, and xxh Fish connections. These are
templates derived from repeated Atuin workflows, not an import of shell history;
paths, hostnames, and credentials are never copied into the catalog.

Linux administration entries share a `linux` tag. Search that tag directly in
navi's fzf picker, or choose “Browse cheats by tag” to select a tag in a second
fzf picker. `navi.cheat` derives its tag choices from the installed `.cheat`
files; it excludes its own `navi, catalog` tags.
`systemd.cheat` covers service state and journal inspection, `process-port.cheat`
finds processes and listening ports, and `user-permissions.cheat` inspects and
changes local accounts and file permissions. Review the matching read-only entry
before a stop, restart, TERM signal, user creation, or permission change; port
lookup never kills a process automatically. These commands require Linux and the
corresponding tools (`systemd`, `procps`, `iproute2`, `lsof`, and account utilities).

The finder displays the unabridged tag, command, then description
(`--with-nth=4,6,5`) instead of navi's pre-truncated display fields.
fzf can horizontally scroll the full line to a search match and redraw it
after a pane resize; selection still returns navi's original command.

Zsh keeps native completion on Tab and uses Homebrew's `fzf-tab` on Shift+Tab
to search command options, paths, and Harlequin profiles. Shift+Tab replaces
reverse completion; keys inside fzf retain fzf's own behavior. The plugin loads
after `compinit` and fzf's shell integration, before autosuggestions and syntax
highlighting. Ctrl+T remains the fzf file picker; Ctrl+R remains Atuin. After
applying `~/.zshrc`, open a new Zsh session (`exec zsh`) to load the bindings.

### Bash: Oh My Bash

Bash uses [Oh My Bash (OMB)](https://github.com/ohmybash/oh-my-bash) as the
interactive configuration framework, not a collection of replacement loaders.
Chezmoi deploys the complete upstream archive to `~/.oh-my-bash`, pinned to
`94c2977eda06f230aafa9628fcd869123f01896b`.
The external uses an exact directory: local edits or extra files inside that
tree are not preserved by apply. Change the revision in
`.chezmoiexternal.toml`; do not run OMB's installer or updater.
`DISABLE_AUTO_UPDATE=true` disables its update check, and `OSH_THEME=''` leaves
the prompt to Starship.

The enabled plugins are `bash-preexec`, `git`, `sudo`, `colored-man-pages`,
`fzf`, and `zoxide`; the alias module is `general`, and the completion module is
`system`. `bash-preexec` loads first and uses OMB's bundled
`tools/bash-preexec.sh` to provide the preexec/precmd hooks Atuin needs to
record commands; loading Atuin's UI alone is not sufficient. No separate
backend download or custom hook implementation is needed. The Git plugin
already loads OMB's Git completion provider. OMB loads plugins before
completion modules, so the fzf plugin is deliberately loaded once through OMB's
module loader immediately after core startup: it can then wrap the system's
existing completion candidates. There is no separate `fzf --bash` or
`zoxide init bash` in `.bashrc`. Shared fd/bat picker options are set before OMB;
the shared `cat=bat` / `ls=eza` aliases are set afterward and win over upstream
defaults. `bashmarks` is not enabled because its `g` conflicts with Git; OMB's
`tmux-autoattach` is not enabled because the existing tmux session and JetBrains
guard remain authoritative.

This complete interactive setup requires **Bash 4.3+**, even though OMB itself
supports older Bash. macOS `/bin/bash` 3.2 and other older versions print a
diagnostic and stop interactive initialization before loading OMB or modern
plugins; use Homebrew Bash or upgrade Bash on the host. A missing managed OMB
loader also prints an error and returns failure instead of silently running a
partial configuration. Noninteractive startup still loads only the existing
environment/secrets configuration and returns before OMB.

OMB's core libraries are intentionally accepted as a whole, even when a plugin
list is empty. Important changes from the former minimal Bash setup:

- `noclobber` prevents `>` from overwriting an existing file; use `>|` for a
  deliberate overwrite.
- Extended/recursive globbing, `autocd`, directory spelling correction, and
  `CDPATH=.` are enabled. OMB wraps `cd` with its own directory-stack tracking
  and numbered navigation.
- Bash history appends on each prompt, uses a very large history limit, removes
  duplicates, ignores several common commands, and searches by prefix with the
  up/down arrows. The enabled `bash-preexec` backend removes `ignorespace`
  behavior so its hooks can observe commands with leading spaces; a leading
  space is therefore not a reliable way to keep a command out of Bash history.
  Atuin retains its separate history store and filtering policy, records through
  those hooks, and owns Ctrl+R after its later initialization.
- The `general` alias module adds interactive `cp`/`mv`, parent-creating `mkdir`,
  and other upstream convenience aliases. Inspect `alias` before relying on
  unqualified interactive commands.

OMB supplies configuration, aliases, completion providers, and plugin wiring;
it does not install fzf, zoxide, Atuin, Starship, fd, bat, or ripgrep. Those
executables remain in the package manifests. OMB is not
[ble.sh](https://github.com/akinomyoga/ble.sh) and does not itself add inline
autosuggestions or syntax highlighting; no ble.sh integration is enabled here.

For ordinary Tab selection, Bash additionally keeps
[`lincheney/fzf-tab-completion`](https://github.com/lincheney/fzf-tab-completion).
OMB's fzf plugin provides native `**` + Tab completion, not this general Tab
candidate picker. Chezmoi downloads only the Bash script to
`~/.config/bash/fzf-bash-completion.sh`, pinned to commit
`7014e0a7cd68fe3530e2f58c45740d17e98f05b8`.
Command-specific candidates come from `bash-completion`; the fzf plugins do
not generate them themselves. Homebrew installs `bash-completion@2`. OMB's
`system` provider reads `/etc/bash_completion` and
`/etc/profile.d/bash_completion.sh`, plus Homebrew completion locations on
macOS. On Linux with Homebrew, `.bashrc` first sources Homebrew's native
`$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh` when the prefix is set and
the file is readable, before OMB/fzf. This preserves Linuxbrew completion;
OMB still owns the distribution/system provider. macOS additionally installs GNU awk/sed/grep and
coreutils; the GNU coreutils PATH remains scoped to the Tab widget, not the
session. The Tab plugin uses Bash scripts only, with no `LD_PRELOAD`
integration. Open a new modern Bash session after applying the configuration;
see the [targeted setup instructions](setup.md#bash-interactive-shell-oh-my-bash).

Chezmoi manages `~/.config/fzf/options` with fzf's native `--color=base16`.
Bash/Zsh/Fish use this file via `FZF_DEFAULT_OPTS_FILE`; fzf reads the terminal's
16 ANSI colors instead of a separately generated theme. The same options file
is inherited by the Harlequin picker even when it clears `FZF_DEFAULT_OPTS`.
After `chezmoi apply`, open a new shell to stop using the previous generated
`fzf.opts`. After `tinty apply`, reload Ghostty to update the terminal palette.
Existing generated `fzf.opts` files are unused and can be removed once old
shells have been closed. No custom color correction or fzf Tinty hook remains.
Key bindings, previews, search and ranking behavior are unchanged. Remote xxh
keeps its existing fallback when the managed options file is absent.
The tmux hook still repairs invalid colors in upstream tmux themes.

In Fish, Shift+Tab after `tinty apply ` or `tinty info ` opens the family → variant
picker. In the variant list, Backspace deletes query text; with an empty query,
it returns to the family list focused on the family just selected.

For `kill` in Fish, the second Shift+Tab (or Shift+Tab after opening completions
with Tab) opens an fzf list of PID, TCP listening ports, and command name.
Search any column; Enter inserts only the selected PID(s), and cancellation
preserves the original input. Processes without a visible listener show `—`.
One `lsof` query per opening groups all ports per PID and deduplicates IPv4/IPv6
listeners. UDP sockets and outbound TCP connections are excluded. No privilege
escalation is used, so other users' listeners may be invisible. This requires
`lsof` (included with macOS; install it separately on Linux). Signal options
and `%` job references retain Fish's normal completion candidates.

Inside tmux, Ctrl+H/J/K/L moves between local panes, including while a local
shell fzf picker or an SSH/xxh session is active. Use arrow keys inside fzf.
Local Vim/Neovim still receives these keys for integrated split navigation.
The local tmux server cannot tell whether an SSH session is running remote Vim,
so it keeps the keys for local pane navigation even in remote Vim. Use remote
Vim's Ctrl+W then h/j/k/l to move between remote splits (including NERDTree);
remote Vim cannot select panes through the local tmux socket.
The tmux wrapper reapplies vim-tmux-navigator after Oh My Tmux on each reload:
Oh My Tmux's root Ctrl+L clear-screen binding would otherwise replace right
navigation when Tinty reloads the config. If an existing session is still using
the old binding, apply the chezmoi config and reload tmux (`prefix + r`).

The isolated navigation regression uses native terminal receivers named
`ssh`/`sshpass`, `fzf`, and `vim`; it does not connect to a remote host:

```sh
sh tests/tmux-navigation.sh
```

It requires tmux, Python 3, a C compiler, and the installed tmux navigator plugin.

Startup logic stays explicit in each shell file: Homebrew/secrets loading, tool
initialization, tmux, Zsh completion/plugins, Fish key bindings, and Git Bash's
Scoop/mise shims. A little duplication is intentional; there is no cross-shell
initialization dispatcher or shared tool list. Bash initializes mise →
Linuxbrew's completion profile when present → OMB (bash-preexec, zoxide, and
system completions) → OMB fzf → custom Ctrl+F /
ordinary Tab → Atuin → Starship. Zsh/Fish retain mise → fzf → Atuin → zoxide →
Starship. All use
Emacs editing and auto-attach tmux outside existing tmux sessions and JetBrains
terminals. Noninteractive Bash/Fish startup skips interactive tools. Fish uses
built-in suggestions/highlighting. Harlequin completion remains Zsh/Fish-specific.
Bash, Zsh, and Fish Ctrl+T file pickers use `--no-height` to fill the current
terminal pane, with a hidden-by-default right-side 50% `bat` preview with line numbers.
Like `rg.fzf`, Ctrl+T uses the default bottom-input layout, a bordered multiline
query/help header without bold/dim escape codes, and a border separating the preview.
Picker help is in English and stays on two lines: `file query` for Ctrl+T or
`content query / result filter` for Ctrl+F, followed by hidden/ignored toggles,
open, and preview shortcuts. The macOS-only copy hint stays on that same action
row. Enter/Tab and Ctrl+F's Alt+A/D selection shortcuts still work but are not
listed in the compact header.
Fish reconstructs the header with a startup action so its shell integration
cannot flatten embedded newlines while collecting default options.
Ctrl+/ toggles the preview on and off; Ctrl+Down shows it below at 40%, and
Ctrl+Right shows it on the right at 50%. `/` remains available for search.
Enter inserts selected paths into the command line; Ctrl+O opens a file in
`$EDITOR` (Vim if unset) and returns to the picker when the editor exits.
On macOS, disable conflicting Mission Control shortcuts to let Ctrl+arrow reach fzf.
On macOS, Ctrl+Y copies the focused file's absolute path via `realpath` and
`pbcopy` without closing the Ctrl+T picker. There is no custom Alt+Y binding.
The copy binding and its header are omitted on Linux and Windows.

For interactive file-content search, press Ctrl+F in Zsh/Fish or Bash 4+,
or run `rg.fzf [QUERY]` from a project directory. Ctrl+F replaces Emacs
forward-character editing when `rg.fzf` is installed; the right arrow remains
available. Bash inserts shell-escaped, NUL-delimited paths at the current
Readline cursor and preserves the input to its right; cancellation preserves
the existing input. It accounts for Bash 4's byte offsets versus Bash 5+'s
character offsets. Older Bash retains its standard Ctrl+F movement.
Chezmoi installs `chezmoi/dot_local/bin/executable_rg.fzf` to `~/.local/bin/rg.fzf`
on macOS/Linux. The managed script is adapted from a
[pinned upstream revision](https://github.com/junegunn/everything.fzf/blob/77edfb6e763281efb09d0d0aa925822ec64d7426/rg.fzf),
with its license retained. It requires Bash, fzf, ripgrep, and bat.
Use a recent fzf: the interactive bindings were verified with 0.75.0;
Debian's 0.60 build rejected the existing `ctrl-down` preview binding.
Content search excludes hidden files and directories by default and respects
ripgrep's default ignore rules, including `.gitignore`. Shift-H includes hidden
files; Shift-I includes ignored files. `.git` remains excluded with either toggle.
Type `pattern / filter` to search contents with rg and narrow the results with fzf
(for example, `rg.fzf 'handleLogin / .ts:'`). Enter returns selected file paths,
without line numbers or matched text; the Ctrl+F shell binding inserts them
with shell escaping. Multiple matches in the same file yield one path.
Ctrl+O opens the matching file and line in `$EDITOR` (Vim if unset) without
exiting the picker. Tab selects multiple results; Vim/Neovim receive multiple
matches as a quickfix list when opened with Ctrl+O.
On macOS, Ctrl+Y copies the focused file's absolute path, then closes without
inserting. Ctrl+T uses the same key but keeps its picker open; Alt+Y has no custom binding.
The picker fills the current terminal pane, including inside tmux, without a popup.
The preview starts visible on the right at 50%, with matching-line highlighting
and scrolling. Ctrl+/ toggles it; Ctrl+Down shows it below at 40%, and Ctrl+Right
shows it on the right at 50%, matching the Ctrl+T preview controls.
Ctrl+F preserves existing command text, inserts accepted file paths at the
cursor, and leaves the command line unchanged on cancellation or clipboard copy.
Ctrl+T and Alt+C retain their file selection and directory navigation roles.
When run directly, `rg.fzf` prints one path per line; `rg.fzf --print0 [QUERY]`
prints NUL-delimited paths for shell integration.

## PowerShell and tmux shell selection

`chezmoi/Documents/PowerShell/profile.ps1.tmpl` uses the same shared values while
keeping native PSReadLine/PSFzf, Scoop, and `.secrets.ps1` handling. Command aliases
map one name to one executable; C++ flags use native wrapper functions because
PowerShell aliases cannot carry arguments. Windows tool integrations remain
independent rather than imitating Unix initialization. DB paths are used only when
the files exist, with existing environment values taking precedence.
Compiler wrappers preserve piped source input as well as ordinary file arguments.
`scripts/windows/test-shell-profile.ps1` checks both paths and compiler failure
status; it requires PowerShell 7, chezmoi, and `g++.exe` or `clang++.exe` on PATH.

See [shell setup](setup.md#fish-interactive-shell) for trying Fish and selecting a
login shell; chezmoi does not change the account shell.

Tmux explicitly starts new windows and panes with `/opt/homebrew/bin/fish`,
independent of the account login shell. This Apple Silicon Homebrew path is set
in `chezmoi/dot_tmux.conf.local.tmpl`; adjust it when using another installation path.

## 문서화 원칙

앞으로 새 도구를 추가할 때 다음 기준으로 기록한다.

```text
설치만 하면 끝                -> Brewfile 주석으로 충분
shell init/key binding 필요    -> 이 문서에 추가
wrapper/alias/function 추가    -> 이 문서에 추가
Git hook/driver 등록 필요      -> 이 문서에 추가
로그인/daemon 자동실행 필요   -> 이 문서에 추가
Neovim extra/plugin 설정 필요  -> 이 문서에 추가
OS별 별도 설치/분기 필요      -> 이 문서에 추가
```

일반적인 명령어와 사용법은 devkit cheatsheet에, 이 저장소에서 실제로 적용한
integration은 이 문서에 남긴다.

## Shared shell configuration and repository sync

Ghostty is managed in `chezmoi/dot_config/ghostty/config`; available fonts are
installed via `packages/Brewfile.cask`. See [Terminal fonts](terminal-fonts.md)
for the current font stack, Korean glyph mapping, alternatives, and switching.
Ghostty extends the bottom tmux status-row colors into leftover window pixels;
vertical padding is disabled. Open a new Ghostty tab after changing padding
settings, since existing terminals retain their prior padding.

Zsh is the reference for the Bash, Zsh, and Fish interactive environment.
`chezmoi/.chezmoidata/shell.yaml` contains only shared values: command aliases
(`cat`/`ls`), the C++ standard, environment variables, local/SSH editors, and the
Harlequin/Vertica config paths. Bash, Zsh, Fish, and the Windows PowerShell profile
render these values directly in their own startup templates. Edit the YAML, then
run `chezmoi apply`; do not edit generated home files to change shared values.

### Repository sync

`repos` is installed by `chezmoi apply`. Configure the default repository list in
`${XDG_CONFIG_HOME:-$HOME/.config}/repos/config`, a **trusted Bash file** sourced
by the command:

```bash
repo "$HOME/projects/site" "git@github.com:you/site.git"
repo "$HOME/projects/docs" "https://github.com/you/docs.git"
```

Each `repo` entry supplies a local path and its clone URL. No account, host, or
repository paths are built into the executable. The private `secrets` repository
provides this machine's list via its `setup.sh`; other users can create their own
config file. Only source a config file you trust.

```bash
repos clone                      # clone missing configured repositories
repos pull                       # fast-forward configured repositories
repos push                       # push configured repositories ahead of upstream
repos pull --workspace           # configured list plus $WORKSPACE_DIR's direct children
repos pull .                     # repositories immediately under the current directory
repos push "$HOME/projects"      # repositories immediately under this path
```

The path form needs no config. `clone`, the default pull/push, and `--workspace`
require at least one configured entry; `--workspace` additionally needs
`WORKSPACE_DIR`. A missing config is an error, not a silent no-op.

Failed pulls include a Git diagnostic in the summary (or the exit status if Git
prints nothing). Local-only repositories without a remote cannot be pulled; add
a remote and upstream branch when they are ready to sync.

## Verify tmux local changes against upstream

- Use this when you want to check whether the rendered `dot_tmux.conf.local.tmpl`
  has drifted from upstream OMT defaults.

```zsh
git diff --no-index --color=always \
  <(curl -fsSL 'https://raw.githubusercontent.com/gpakosz/.tmux/master/.tmux.conf.local') \
  <(chezmoi cat ~/.tmux.conf.local)
```

- If you only want to compare the currently applied file with upstream:

```zsh
git diff --no-index --color=always \
  <(curl -fsSL 'https://raw.githubusercontent.com/gpakosz/.tmux/master/.tmux.conf.local') \
  ~/.tmux.conf.local
```

- No output means the files match.
- `git diff --no-index` exits with status `1` when differences are found, which is
  expected and does not indicate command failure.

- If you want to force `delta` even when your shell decides to suppress pager
  output (eg. inside pipes), use:

```zsh
git diff --no-index --color=always \
  <(curl -fsSL 'https://raw.githubusercontent.com/gpakosz/.tmux/master/.tmux.conf.local') \
  <(chezmoi cat ~/.tmux.conf.local) \
  | delta
```

- If you want a plain change summary only:

```python
import urllib.request
import difflib
import subprocess
from pathlib import Path

upstream_url = 'https://raw.githubusercontent.com/gpakosz/.tmux/master/.tmux.conf.local'
up = urllib.request.urlopen(upstream_url).read().decode().splitlines()
local = subprocess.check_output(
    ['chezmoi', 'cat', str(Path.home() / '.tmux.conf.local')],
    text=True,
).splitlines()

diff_lines = list(difflib.unified_diff(up, local, lineterm=''))
print('added', sum(1 for l in diff_lines if l.startswith('+') and not l.startswith('+++')))
print('removed', sum(1 for l in diff_lines if l.startswith('-') and not l.startswith('---')))
```

## Agent configuration

OMP's `~/.omp/agent/config.yml` is partially managed by
`chezmoi/private_dot_omp/private_agent/modify_private_config.yml`: apply enforces
`defaultThinkingLevel: auto`, text thinking-level labels, the built-in
`dark-catppuccin` dark theme, and role-specific effort (`smol: "@default:low"`,
`slow`/`plan: "@default:high"`) while preserving the machine-local default model
and light theme. Role aliases follow the default model without
pinning another provider or model. Authentication databases, sessions, and caches
stay unmanaged. See the official [model-role docs](https://omp.sh/docs/roles) and
[alias/effort rules](https://github.com/can1357/oh-my-pi/blob/main/docs/models.md).
Thinking-level meanings and controls are documented in the
[OMP cheatsheet](https://github.com/clang-engineer/devkit/blob/main/reference/cheatsheets/omp.md#추론-강도).
After applying, restart OMP; an existing session may retain its saved thinking level.
The `modify_` source is a chezmoi Go template, not raw YAML; the repository's
YAML syntax hook excludes chezmoi modify scripts.
