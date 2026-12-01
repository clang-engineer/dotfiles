# xxh Neovim 선택 설치 계획

2026-12-01 대화에서 정한 **미구현 계획**이다. 이 기록만으로 dotfiles 코드나 로컬 설정을 변경하지 않는다.

## 현재 확인한 상태

- Vim 바이너리는 다운로드·전송하지 않는다. 서버 Vim을 사용하고, Vim 설정과 vim-plug를 전달한다.
- Neovim 바이너리와 LazyVim starter는 현재 항상 다운로드·전송한다.
- xxh Fish 설정의 기본 `EDITOR`와 `VISUAL`은 `vim`이다. 아래 선택 옵션은 아직 없다.

## 결정

- 선택지는 **Neovim 사용 여부 하나**로 제한한다. 데이터 키는 `xxhUseNeovim`, 기본값과 키 생략 시 동작은 `false`로 한다.
- 로컬 `~/.config/chezmoi/chezmoi.toml`의 기존 `[data]`에 `xxhUseNeovim = true` 또는 `false`를 저장한다. 파일은 `chezmoi edit-config`로 연다.
- `false`: 서버 Vim을 사용하고 Vim 설정·vim-plug만 전달한다. Neovim·LazyVim 다운로드와 패키지 포함을 생략한다. 공통 셸·검색 도구는 그대로 유지한다.
- `true`: 현재의 고정 버전 Neovim 바이너리와 LazyVim starter를 다운로드·전송하고, 기본 `EDITOR`와 `VISUAL`도 `nvim`으로 설정한다.
- 서버에 Vim이 있다는 전제로 둔다. Vim 바이너리 설치·전송이나 별도 버전 검사는 추가하지 않는다.
- 매번 `--override-data`를 전달하거나, 별도 설치 스크립트·초기화 질문을 추가하지 않는다. 일반 SSH와 로컬 편집기 설정은 바꾸지 않는다.

## 구현할 변경

1. Fish staging의 `.chezmoiexternal.toml`을 `.tmpl`로 전환하고, Neovim·LazyVim 항목만 `xxhUseNeovim`으로 분기한다.
2. xxh의 `config.fish.tmpl`에서 기본 편집기를 분기한다. `VIMINIT`이 Neovim의 LazyVim 설정을 덮어쓰지 않도록 하며, Fish에서 직접 실행하는 경우뿐 아니라 Git 등이 기본 편집기를 실행하는 경우도 고려한다.
3. 기존 staging에 Neovim·LazyVim 파일이 남아 있어도 `false`에서는 패키지에 포함되지 않게 한다. 다운로드 생략만으로 전송 생략이 보장된다고 가정하지 않는다.
4. `docs/setup.md`에 기본값, 로컬 설정 위치, 적용 및 기존 userconfig 재빌드·업로드 방법을 반영한다.

## 구현 후 확인할 사항

- 키 생략·`false`·`true` 각각의 외부 다운로드 목록과 Fish 설정 렌더링을 확인한다.
- `false`에서는 기존 staging 파일 유무와 관계없이 Neovim·LazyVim이 전송 패키지에서 제외되는지 확인한다.
- `true`에서는 Neovim·LazyVim이 포함되고, 직접 실행과 기본 편집기 호출 모두 올바른 설정으로 시작하는지 확인한다.
- Vim 기본 경로와 일반 SSH·로컬 설정에 의도치 않은 변경이 없는지 확인한다.

출처: dotfiles 저장소에서 나눈 xxh 편집기 선택 대화. 현재 동작의 근거는 `docs/setup.md`, xxh Fish staging의 `.chezmoiexternal.toml`, `config.fish.tmpl`, `functions/nvim.fish`다.
