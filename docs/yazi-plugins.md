# Yazi 플러그인 검토 체크리스트

현재 사용·제외 결정은 이 문서에서 관리한다. **설치 상태의 원본**은 [`package.toml`](../chezmoi/dot_config/yazi/package.toml), 단축키·미리보기 연결은 [`keymap.toml`](../chezmoi/dot_config/yazi/keymap.toml)·[`yazi.toml`](../chezmoi/dot_config/yazi/yazi.toml)·[`init.lua`](../chezmoi/dot_config/yazi/init.lua)다. 사용법은 [Yazi cheatsheet](https://github.com/clang-engineer/devkit/blob/main/reference/cheatsheets/yazi.md)를 참고한다.

- `[x] 사용`: 패키지가 잠겨 있으며 실제로 사용 중. 변경 시 설정·의존성도 함께 확인한다.
- `[ ] 검토`: 아직 채택하지 않음. 필요와 기존 기능과의 차이를 확인하고 결정한다.
- `[ ] 제외`: 검토했지만 현재 구성에서 쓰지 않기로 결정했거나 채택한 대안에 밀림. 이름에 취소선을 긋고 이유는 남긴다. 이유가 바뀌면 다시 검토한다.
- `[ ] 우선순위 낮음`: 현재 필요가 확인되지 않음. 설치 상태는 아님.

GitHub Stars는 **저장소 단위**다. 공식 `yazi-rs/plugins`는 여러 플러그인을 담은 하나의 저장소이므로 하위 플러그인끼리 Stars 순위를 매기지 않는다. 아래 목록은 대화에서 검토한 [공식 묶음](https://github.com/yazi-rs/plugins) 21개와 Radar의 Yazi Ecosystem 독립 프로젝트 12개(2026-12-08 기준)를 포괄한다. Radar의 `yazi-rs/plugins` 행은 공식 묶음이므로 중복 기재하지 않았다. 순위와 Stars는 변동하므로 결정 기준으로 고정하지 않는다.

## 공식 `yazi-rs/plugins` (21개)

| 체크 | 플러그인 | 역할 | 현재 판단 |
|---|---|---|---|
| [x] | [smart-enter](https://github.com/yazi-rs/plugins/tree/main/smart-enter.yazi) | 폴더 진입·파일 열기를 `l`로 통합 | 사용 |
| [x] | [full-border](https://github.com/yazi-rs/plugins/tree/main/full-border.yazi) | 패널 테두리 | 사용: 기본 둥근 테두리; `init.lua`에서 활성화 |
| [x] | [toggle-pane](https://github.com/yazi-rs/plugins/tree/main/toggle-pane.yazi) | `Space uZ`로 미리보기 패널 최대화·복원 | 사용; 이미지 자체 배율은 변경하지 않음 |
| [ ] | [jump-to-char](https://github.com/yazi-rs/plugins/tree/main/jump-to-char.yazi) | 파일명 첫 글자로 이동 | 검토: 기본 탐색 대비 필요 확인 |
| [ ] | ~~[compress](https://github.com/yazi-rs/plugins/tree/main/compress.yazi)~~ | 선택 파일 압축 | **제외**: 압축·미리보기를 모두 제공하는 `ouch` 사용 중 |
| [x] | [git](https://github.com/yazi-rs/plugins/tree/main/git.yazi) | 목록에 Git 상태 표시 | 사용 |
| [ ] | [mount](https://github.com/yazi-rs/plugins/tree/main/mount.yazi) | 디스크 마운트·해제 | 검토: 사용 사례 미확인 |
| [ ] | [rclone](https://github.com/yazi-rs/plugins/tree/main/rclone.yazi) | 원격 저장소 관리 | 검토: rclone 기반 작업 필요 시 |
| [x] | [vcs-files](https://github.com/yazi-rs/plugins/tree/main/vcs-files.yazi) | Git 변경 파일 탐색 | 사용: `Space` → `g` → `s`로 변경·미추적 파일 모아 보기 (`git` 상태 표시와 역할 다름) |
| [x] | [piper](https://github.com/yazi-rs/plugins/tree/main/piper.yazi) | 외부 명령을 미리보기로 연결 | 사용: Markdown에 `glow` 연결 |
| [ ] | [types](https://github.com/yazi-rs/plugins/tree/main/types.yazi) | Lua API 타입 정의 | 우선순위 낮음: 플러그인 개발 시 필요 |
| [ ] | ~~[zoom](https://github.com/yazi-rs/plugins/tree/main/zoom.yazi)~~ | 작은 이미지 확대 | **제외**: 큰 이미지는 패널 크기 제한으로 확대되지 않아 활용도 낮음 |
| [ ] | ~~[smart-filter](https://github.com/yazi-rs/plugins/tree/main/smart-filter.yazi)~~ | 필터 결과가 유일한 폴더면 자동 진입 | **제외**: 찾기만 할 때 자동 이동이 불편함. `f`는 기본 필터로 복원 |
| [x] | [chmod](https://github.com/yazi-rs/plugins/tree/main/chmod.yazi) | 파일 권한 변경 | 사용 |
| [x] | [mime-ext](https://github.com/yazi-rs/plugins/tree/main/mime-ext.yazi) | 확장자로 MIME 판별 | 사용; 미확인 로컬 확장자는 `file(1)`로 처리 |
| [x] | [smart-paste](https://github.com/yazi-rs/plugins/tree/main/smart-paste.yazi) | 커서 아래 폴더 또는 현재 폴더에 붙여넣기 | 사용: `p` 대체, `P` 유지 |
| [ ] | [diff](https://github.com/yazi-rs/plugins/tree/main/diff.yazi) | 파일 비교·패치 복사 | 검토: 비교 작업 빈도 확인 |
| [ ] | [no-status](https://github.com/yazi-rs/plugins/tree/main/no-status.yazi) | 상태줄 숨기기 | 우선순위 낮음: 외형 변경 필요 미확인 |
| [ ] | [mactag](https://github.com/yazi-rs/plugins/tree/main/mactag.yazi) | macOS 태그 연동 | 검토: 태그 사용 여부 확인 |
| [ ] | [visual-pivot](https://github.com/yazi-rs/plugins/tree/main/visual-pivot.yazi) | 범위 선택의 반대쪽 끝으로 커서 이동 | 검토: 범위 선택 UX 필요 시 |
| [ ] | [term-cwd](https://github.com/yazi-rs/plugins/tree/main/term-cwd.yazi) | 터미널에 현재 폴더 전달 | 검토: 터미널 연동 필요 시 |

## 독립 프로젝트 (Radar 목록, 공식 묶음 제외)

| 체크 | 프로젝트 | 역할 | 현재 판단 |
|---|---|---|---|
| [ ] | [mikavilpas/yazi.nvim](https://github.com/mikavilpas/yazi.nvim) | Neovim에서 Yazi 열기 | 검토: **Yazi 패키지가 아닌 Neovim 플러그인** |
| [x] | [ndtoan96/ouch.yazi](https://github.com/ndtoan96/ouch.yazi) | 압축·압축 파일 미리보기 | 사용 |
| [x] | [dedukun/bookmarks.yazi](https://github.com/dedukun/bookmarks.yazi) | 영속 북마크 | 사용 |
| [x] | [wylie102/duckdb.yazi](https://github.com/wylie102/duckdb.yazi) | 데이터 파일 미리보기 | 사용 |
| [ ] | ~~[imsi32/yatline.yazi](https://github.com/imsi32/yatline.yazi)~~ | 탭·선택 파일 정보가 표시되는 헤더·상태줄 | **제외**: 꾸민 헤더·상태줄이 취향에 맞지 않아 기본 UI 사용 |
| [ ] | ~~[Rolv-Apneseth/starship.yazi](https://github.com/Rolv-Apneseth/starship.yazi)~~ | Yazi에 Starship 프롬프트 표시 | **제외**: 탭 헤더를 프롬프트로 대체하고 기존 셸 프롬프트와 역할 중복; 기본 UI 사용 |
| [ ] | ~~[KKV9/compress.yazi](https://github.com/KKV9/compress.yazi)~~ | 선택 파일 압축 | **제외**: `ouch` 사용 중 |
| [ ] | ~~[dedukun/relative-motions.yazi](https://github.com/dedukun/relative-motions.yazi)~~ | 상대 번호·Vim식 이동 | **제외**: 상대 번호만을 위해 목록 그리기·이동 키를 덮어쓰고 싶지 않음 |
| [ ] | ~~[Reledia/glow.yazi](https://github.com/Reledia/glow.yazi)~~ | Markdown 미리보기 | **제외**: `piper + glow` 사용 중 |
| [ ] | ~~[h-hg/yamb.yazi](https://github.com/h-hg/yamb.yazi)~~ | 북마크·fzf 이동 | **제외**: `bookmarks` 사용 중; fzf 이동 필요 시 재검토 |
| [ ] | [uhs-robert/sshfs.yazi](https://github.com/uhs-robert/sshfs.yazi) | SSHFS 원격 탐색 | 검토: 원격 마운트 사용 시 |
| [ ] | [AnirudhG07/rich-preview.yazi](https://github.com/AnirudhG07/rich-preview.yazi) | Rich 기반 미리보기 | 검토: 현재 미리보기에서 빠진 형식 확인 |

## 키맵 버전 전환

- `keymap-yazi.toml`: Space 리더 도입 전의 개인 설정. Yazi 순정 키맵이 아니라 기존 플러그인 단축키를 포함한다.
- `keymap-lazyvim.toml`: Space 리더와 `\` 파일 선택 버전.
- `keymap.toml`: Yazi가 실제로 읽는 파일. 현재는 Space 버전이다.

두 보관본을 배포한 뒤, 원하는 버전을 활성 파일에 복사하고 Yazi를 다시 시작한다.

```sh
# 원본으로 전환
cp ~/.config/yazi/keymap-yazi.toml ~/.config/yazi/keymap.toml

# Space 버전으로 전환
cp ~/.config/yazi/keymap-lazyvim.toml ~/.config/yazi/keymap.toml
```

선택을 다음 배포에도 유지하려면 `chezmoi re-add ~/.config/yazi/keymap.toml`로 반영한다.
그렇지 않으면 다음 `chezmoi apply`가 저장소의 활성 버전으로 되돌린다.
키를 수정할 때는 해당 보관본도 함께 갱신해야 전환 시 수정 내용이 사라지지 않는다.

## LazyVim식 보조 단축키

`Space`를 리더로 사용하고, 파일 선택 토글·다음 파일 이동은 `\`로 옮겼다. 그 외 기본 키와 `H`/`L` 방문 기록 이동은 유지한다. `Space` 뒤에 아래 키를 순서대로 누른다.
기존 커스텀 `gs`는 `Space gs`, `T`는 `Space uZ`로 통일했다. 백틱 북마크 이동은 Vim식 마크 이동에 익숙한 조작으로 유지하며, `Space sm`(Marks)에서도 같은 목록을 연다.
권한 변경·압축·DuckDB 미리보기·북마크 관리 등 나머지 커스텀은 유지한다.

| 조합 | Yazi 동작 |
|---|---|
| `gg` / `gs` | lazygit / Git 변경 파일; Git 저장소 밖에서 `gg`는 생성 질문 없이 Yazi로 복귀 |
| `Space` | fzf로 현재 디렉터리 아래 파일·디렉터리 찾기; 리더까지 `Space Space` |
| `fF` / `sG` | 현재 디렉터리 기준 파일 이름 / 내용 검색; LazyVim의 cwd 검색 조합에 대응 |
| `ff` / `sg` | 위 cwd 검색의 별칭; LazyVim과 달리 프로젝트 루트를 자동 탐색하지 않음 |
| `fn` | 파일 생성; 이름 끝에 `/`를 붙이면 디렉터리 |
| `sk` | 키맵 도움말 |
| `sm` | 북마크 목록; Vim 마크 대신 Yazi 북마크 |
| `uZ` | 미리보기 패널 최대화·복원; LazyVim의 편집 창 Zoom에 대응 |
| `Tab` → `Tab` | 현재 디렉터리로 새 탭 |
| `Tab` → `[` / `]` | 이전 / 다음 탭 |
| `Tab` → `d` / `bd` | 현재 탭 닫기; 마지막 탭이면 종료 |
| `qq` | Yazi 종료 |

Yazi는 후보가 하나만 남으면 즉시 실행한다. `Space s`는 검색과 도움말·북마크 중 다음 키를
기다린다. `Space q0`는 아무 동작 없이 취소하는 후보로, `Space qq`를 끝까지 입력해야 종료된다.
`Space b0`도 같은 방식으로 취소 후보를 제공하므로, 탭을 닫으려면 `Space bd`를 끝까지 입력한다.
`Space u0`는 최대화 취소 후보이며, `Space uZ`를 끝까지 입력해야 미리보기를 최대화·복원한다.
LazyVim의 세션·버퍼 관리 기능을 재현하기 위한 별도 스크립트나 플러그인은 추가하지 않는다.

## 변경할 때

1. 목적·기존 기능과의 차이·의존성·Yazi 버전 호환성을 확인하고 위의 판단과 이유를 갱신한다.
2. 채택 시 `ya pkg add`로 버전·해시를 생성한 뒤 `package.toml`에 잠그고 필요한 초기화·키맵·외부 도구를 등록한다. 제외 시 잠금·키맵·연동을 함께 제거한다.
3. `chezmoi diff`로 배포 차이를 보고 `chezmoi apply`로 적용한다. 이 저장소의 Yazi 설치 훅은 bookmarks·duckdb 로컬 패치도 적용하므로 잠긴 전체 패키지를 재설치할 때는 훅을 사용한다.
4. 실제 Yazi에서 바뀐 키나 미리보기를 확인하고, [cheatsheet](https://github.com/clang-engineer/devkit/blob/main/reference/cheatsheets/yazi.md)의 사용법도 동기화한다.
