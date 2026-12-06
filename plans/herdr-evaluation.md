# Herdr 도입 검토

상태: 검토 중 (2026-12-06). 기존 tmux 환경을 유지하며 병행 실험한다. 실제 설정 변경은 별도 결정 후 진행한다.

## 목적

AI 작업 공간의 연속성 개선. 실행 중 에이전트 상태 표시보다 과거 작업을 검색하고 재개하는 경험을 우선 평가한다.

## 검증 항목

- [ ] Ghostty에서 Herdr TUI를 독립 실행하고 tmux와 비교한다.
- [ ] Workspace / Tab / Pane 관리, detach, 재접속 및 재부팅 후 복원을 검증한다.
- [ ] Codex, Pi 등 에이전트 세션 복원과 닫힌 pane의 과거 대화 검색을 구분하여 검증한다.
- [ ] 기존 tmux 키맵을 필요한 범위에서 TOML로 이식하고 Vim/Neovim 통합 이동 및 fzf popup을 검토한다.
- [ ] Tinty 연동은 Ghostty ANSI 팔레트 상속을 우선 시험하고, 필요할 때만 템플릿 또는 hook을 추가한다. 실행 중 테마 갱신도 검증한다.
- [ ] chezmoi native-first 원칙에 따라 설정 배치 및 패키지 관리를 검토한다.
- [ ] xxh 원격 배포 가능성, 플랫폼별 바이너리 크기와 메모리 사용량을 실측한다.
- [ ] workmux 및 에이전트 이력 관리 도구와 비교한다.
- [ ] Radar의 Herdr 생태계 및 AI 세션 관리 분야, Devkit의 멀티플렉서 관계도를 검토한다.

## 전환 기준

기존 tmux 설정은 삭제하지 않는다. 실제 개발 작업에서 작업 재개 비용이 줄어드는지, 안정성과 키맵 호환성이 충분한지 확인한 뒤 전환 여부를 결정한다. 공식 문서와 커뮤니티에서 확인한 기능도 설치 환경에서 재검증한다.

## 참고

- https://github.com/herdrdev/herdr
- https://herdr.dev/
- https://github.com/raine/workmux
- https://github.com/hiroppy/tmux-agent-sidebar
