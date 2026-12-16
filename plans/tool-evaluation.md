# 도구 평가 및 도입

Radar / Rankings에서 발견한 도구를 비교하고 실제 사용 환경에 도입하기 위한 지속적인 평가 기록이다. 기존 개별 계획(예: [Herdr](herdr-evaluation.md))은 유지하며, 상세 검토가 길어질 경우 별도 문서로 분리한다.

## 평가 절차

1. 발견: 전체 및 분야별 랭킹에서 후보를 하나씩 검토한다. AI 여부만으로 포함하거나 제외하지 않는다.
2. 비교: 동일한 문제를 해결하는 경쟁 도구와 기존 환경을 비교한다.
3. 기록: 목적, 차별점, 지표, 연동 방법, 관리 비용, 미확인 사항과 판단을 남긴다.
4. 도입: 승인된 후보만 chezmoi에 반영한다. 공식 연동 우선, 커스텀 코드 최소화.
5. 검증: 실제 사용 효과, 오류, 성능 및 유지관리 부담을 확인한다.
6. 재평가: 유지·대체·제거를 결정한다.

## 평가 기준

- 도구 추천 및 경쟁 비교에서는 누적 Stars와 확인 가능한 최근 Stars 순증을 기준일과 함께 표시한다. 기간별 스냅샷이 없으면 `미집계`로 표시한다. 생성 이후 월평균은 과거 기록이나 참고용이며 새 종합점수에 넣지 않는다.
- 최근 업데이트와 유지보수는 별도로 확인한다. Stars는 관심도이지 품질, 사용량, 유지보수 안정성의 보증이 아니다.
- 기존 도구와의 중복, 실제 해결할 문제, 기능 차별성, 기술적 가치, 설치 및 운영 비용, 플랫폼·에이전트 호환성.
- 공식 문서 및 실제 테스트를 우선한다. 미확인 기능은 확정하지 않는다.
- 회사 코드·문서의 외부 LLM 전송 여부, 라이선스, 보안 정책을 확인한다.

상태: 발견 → 검토 → 도입 후보 → 실험 → 유지 / 보류 / 제거. 후보 확정은 설치 완료를 의미하지 않는다.

## Chrome 확장 프로그램 참고 목록 (2026-12-16)

나중에 필요할 때 찾아볼 후보 목록이다. **현재 설치·사용 여부나 채택 결정은 기록하지 않는다.** Chrome 웹 스토어의 사용자 수는 변하므로 순위·수치를 고정하지 않고, 실제 작업에 필요할 때만 설치한다. 설치 전에는 게시자, 권한, 최근 업데이트를 확인하고 Chrome 기본 개발자 도구로 충분한지도 비교한다.

| 확장 프로그램 | 필요한 경우 |
|---|---|
| [GoFullPage](https://chromewebstore.google.com/detail/gofullpage-full-page-scre/fdpohaocaechififmbbbbbknoalclacl) | 전체 페이지 캡처 |
| [React Developer Tools](https://chromewebstore.google.com/detail/react-developer-tools/fmkadmapgofadopljbjfkapdkoienihi) | React 컴포넌트 디버깅 |
| [ColorZilla](https://chromewebstore.google.com/detail/colorzilla/bhlhnicpbhignbdhedgjhgdocnmhomnp) | 화면 색상 확인 |
| [Wappalyzer](https://chromewebstore.google.com/detail/wappalyzer-technology-pro/gppongmhjkpfnbhagpmjfkannfbllamg) | 웹사이트 기술 스택 파악 |
| [WhatFont](https://chromewebstore.google.com/detail/whatfont/jabopobgcpjmedljpbcaablpmlmfcogm) | 화면 글꼴 확인 |
| [Vue.js devtools](https://chromewebstore.google.com/detail/vuejs-devtools/nhdogjmejiglipccpnnnanhbledajbpd) | Vue 앱 디버깅 |
| [Redux DevTools](https://chromewebstore.google.com/detail/redux-devtools/lmhkpmbekcpmknklioeibfkpmmfibljd) | Redux 상태 변화 확인 |
| [Web Developer](https://chromewebstore.google.com/detail/web-developer/bfbameneiokkgbdmiekhjnmfkcnldhhm) | 브라우저 개발 기능 모음 |
| [axe DevTools](https://chromewebstore.google.com/detail/axe-devtools-web-accessib/lhdoppojpmngadmnindnejefpokejbdd) | 웹 접근성 점검 |
| [Requestly](https://chromewebstore.google.com/detail/requestly-intercept-modif/mdnleldcmiljblolnjhpnblkcekpdkpa) | HTTP 요청·응답 수정 및 API 모킹; 권한 검토 필요 |
| [Octotree](https://chromewebstore.google.com/detail/octotree-github-code-tree/bkhaagjahfmjljalopjnoealnfndnagc) | GitHub 저장소의 파일 트리 탐색 |
| [Refined GitHub](https://chromewebstore.google.com/detail/refined-github/hlepfoohegkhhmjieoechaddaejaokhf) | GitHub 사용성 개선; Octotree와 중복 비교 |
| [Bookmark Sidebar](https://chromewebstore.google.com/detail/bookmark-sidebar/jdbnofccmhefkmjbkkdkfiicjkgofkdh) | 북마크를 사이드바에서 검색·정리 |
| [floccus bookmarks sync](https://chromewebstore.google.com/detail/floccus-bookmarks-sync/fnaicdffflnofjppbagibeoednhnbjhg) | 브라우저·기기 간 북마크 동기화 |

## 종합 랭킹 개선안 (2026-12-16)

[랭킹 스냅샷](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/data/rankings.json)의 `github-top-stars` 1,003개 중 7일 순증은 1,000개가 집계됐고, 30일·90일 순증은 아직 없다. 공개 [Rankings](https://clang-engineer.github.io/rankings/) 페이지는 이미 누적순을 기본으로 열고 7일순을 별도로 제공한다. 기존 30/70 종합은 월평균을 사용한 별도 정렬이며, 아래 과거 순위 기록은 당시 기준을 보존한다.

| 도구 | 기존 종합 | 누적 Stars | 7일 순증 |
|---|---:|---:|---:|
| OpenDesign | 27위 | 121위 (112,374) | 112위 (+716) |
| Impeccable | 33위 | 97위 (127,012) | 23위 (+2,653) |

새 종합은 분야별 동일 후보군에서 **누적 Stars 순위 30% + 최근 30일 순증 순위 50% + 그 이전 세 30일 구간 순증의 중앙값 순위 20%**로 시범 계산한다. 7일 순증은 급등을 별도로 보는 데만 쓴다. 필요한 120일 이력이 없는 저장소는 새 종합에서 `집계 중`으로 두고 누적순·기간별 순위에서는 계속 비교한다. 데이터가 쌓이면 상위 20개에서 일회성 급등과 꾸준한 상승이 구분되는지, 신생 도구가 별도 트렌드 목록에서 발견되는지 확인한 뒤 공개 적용 여부를 결정한다.

## 초기 후보 추적 기록

기준: 2026-12-09 [랭킹 수집 데이터](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/data/rankings.json). 초기 후보의 검토 기록을 보존하며 종합 순위 오름차순으로 정렬한다.

| 종합 순위 | 도구 | 주요 기능 | Stars | 월평균(약) | 상태 |
|---:|---|---|---:|---:|---|
| 11 | [Orca](https://github.com/stablyai/orca) | 여러 코딩 에이전트를 데스크톱·모바일·원격에서 관리 | 168,428 | 19,173 | 보류: tmux/Herdr와 역할 중복 |
| 12 | [Graphify](https://github.com/Graphify-Labs/graphify) | 코드·문서 관계를 지식 그래프로 만들고 조회 | 158,896 | 19,356 | 로컬 CLI·OMP 연동됨: 대형 저장소 비교 전 |
| 20 | [Caveman](https://github.com/JuliusBrussee/caveman) | 답변·도구 출력을 줄이는 스킬과 로컬 프록시 | 125,744 | 15,364 | 보류: 프록시·기존 간결 규칙 중복 |
| 54 | [RTK](https://github.com/rtk-ai/rtk) | 개발 명령 출력을 압축해 모델에 전달하는 CLI 프록시 | 89,259 | 8,468 | 설치·OMP 연동됨: 효과 검증 중 |
| 71 | [Headroom](https://github.com/headroomlabs-ai/headroom) | 도구 출력·로그·파일을 모델 입력 전에 압축 | 81,781 | 7,415 | 비교 후보 |
| 74 | [CodeGraph](https://github.com/colbymchenry/codegraph) | 코드를 미리 인덱싱하고 변경에 맞춰 관계 그래프 갱신 | 79,921 | 7,494 | 비교 후보: Graphify와 대조 |
| 101 | [Mole](https://github.com/tw93/Mole) | 디스크 사용량 분석·캐시 정리·앱 제거 | 77,653 | 5,344 | macOS CLI 도입: 수동 정리·삭제 전 검토 |
| — | [Serena](https://github.com/oraios/serena) | LSP 기반 심볼 조회·코드 탐색·편집을 MCP로 제공 | 32,087¹ | 약 1.6k¹ | 필요시: 현재 LSP와 중복 |

¹ Serena는 랭킹 스냅샷에 없던 비교 대상으로 [2026-12-10 GitHub 메타데이터](https://api.github.com/repos/oraios/serena)의 Stars와 생성일(2025-03-23) 기준 월평균을 별도로 산정했다.

## 재검토 (2026-12-10)

위 지표는 2026-12-09 랭킹 스냅샷이며 월평균은 생성일 대비 누적값이다. [GitHub 저장소 메타데이터](https://api.github.com/repos/rtk-ai/rtk), [Graphify](https://api.github.com/repos/Graphify-Labs/graphify), [Mole](https://api.github.com/repos/tw93/Mole)에서 세 저장소의 최근 push 및 라이선스를 확인했다. Stars만으로 도입을 승인하지 않는다.

### RTK — OMP 전역 연동, 효과 검증 중

- Homebrew `rtk` 1.3.0을 설치하고 공식 `rtk init --agent omp --global`로 OMP 확장을 등록했다. Brewfile과 chezmoi 설치 단계가 이를 재현한다. 텔레메트리는 `rtk telemetry status`에서 비활성으로 확인했다.
- `rtk rewrite -- 'git status'`는 `rtk git status`와 종료 코드 3(허용되는 advisory 재작성)을 반환했다. 직접 `rtk git status`의 출력 추정량은 127→37 토큰이었다. 별도 OMP 비대화형 세션에서 bash로 `git status --short` 실행 후 RTK 기록 명령 수가 1→2로 증가했다. 단 두 명령의 출력 추정량이지 전체 비용 절감의 증거는 아니다.
- OMP의 전용 read/grep/find 도구는 대상이 아니다. 테스트 실패·진단 출력의 원본과 비교하고 필요 시 `rtk bypass`로 전체 출력을 확인한다. [공식 연동과 기본 프로필 제약](https://www.rtk-ai.app/docs/getting-started/supported-agents/#oh-my-pi-omp)을 유지한다.

### Graphify — 로컬 CLI·OMP 플러그인 연동, 효용 검증 중

- `uv tool`의 `graphifyy==0.9.129`를 설치하고 Pi용 공식 스킬을 설치해 chezmoi symlink로 OMP에 노출했다. [공식 Pi/OMP 안내](https://docs.graphify.com/open-source/agents/other.md#pi-and-oh-my-pi)의 `graphify pi guard path`를 OMP 플러그인으로 연결했다. Pi의 관리되는 `settings.json`에는 동적 경로를 추가하지 않는다. Python 환경 변경 시 chezmoi 설치 단계를 다시 실행해 플러그인 링크를 갱신한다.
- 임시 Python 코드에서 `graphify extract . --code-only`, `graphify cluster-only . --no-label`, `graphify explain 'source()'`를 실행해 호출 관계(3 nodes, 3 edges)와 소스 행을 확인했다. `omp plugin doctor`는 플러그인 정상·패키지 manifest 부재 경고 1개, OMP 비대화형 실행은 정상 종료했다. 대규모 실제 프로젝트 정확성은 아직 비교하지 않았다.
- 기본 문서·미디어 의미 분석은 모델로 내용을 보낼 수 있고 `graphify-out/`에도 소스 정보가 남는다. 회사·비밀 저장소는 전송 경로와 보관 정책 검증 전 제외한다. 이 저장소는 `graphify-out/`을 무시한다. [로컬 코드 전용 실행법](https://docs.graphify.com/open-source/quickstart.md#keep-everything-on-your-machine)을 우선하고 Git Hook·호스팅 Graphify는 활성화하지 않았다.

### Mole — macOS CLI 도입, 수동 정리

- Mole을 수동 디스크 정리 도구로 도입하며 기존 개인 정리 스크립트를 제거했다. 스크립트의 Docker 볼륨 정리와 Outlook 프로필 보고는 Mole의 `clean`으로 자동 대체되지 않는다. 필요하면 해당 데이터를 별도로 검토한다.
- macOS Brewfile로 Mole 1.76.0을 설치했다. `mo analyze --json /private/tmp`는 경로·용량 등의 JSON 결과를 반환했고 `mo clean --dry-run`은 실제 삭제 없이 약 3.63GB·411개 항목을 제안했다. 이 미리보기에서 Chrome, Gradle, Claude, Codex는 제외되었고 Docker 데이터는 12.58GB로 보고되었지만 삭제 대상으로 선택하지 않았다. `chezmoi apply`에서도 삭제 기능을 실행하지 않는다.
- [공식 README](https://github.com/tw93/Mole#preview-safely)에 따르면 `clean`, `purge`, `installer`는 영구 삭제하고 `uninstall`은 기본적으로 휴지통을 사용한다. `mo clean --dry-run`도 실제 삭제의 안전성을 보장하지 않으며 정리 전 현재 앱·캐시 상태를 확인해야 한다.

### OpenSpec·Impeccable — OMP 조건부 자동 선택 (2026-12-10)

- 사용자 승인으로 OpenSpec 2.3.0을 Brewfile에 추가하고, 공식 전역 설치로 core 스킬 7개를 등록했다. 설치 단계의 임시 프로젝트는 종료 시 제거하며, 실제 저장소에는 해당 변경이 필요할 때만 `openspec/`을 만든다.
- Impeccable은 npm 설치기 4.13.6으로 공식 Pi 스킬을 설치했다(설치된 스킬 표기 4.13.2, 엔진 0.1.36). Impeccable만 chezmoi 링크로 OMP에 노출하고, OpenSpec은 `~/.agents/skills/`에서 직접 발견하므로 개별 링크를 만들지 않는다. 업스트림 파일은 복제·수정하지 않는다. 설치기는 고정했지만 내려받는 스킬 릴리스 전체가 고정되는 것은 아니다.
- `~/.omp/agent/rules/agent-workflows.md`는 UI 설계·수정·비평에 Impeccable을, 복잡하거나 여러 세션·서브시스템에 걸치는 구현 및 명시적 시나리오가 필요한 민감한 변경에 OpenSpec을 선택한다. 질문·조사·오타·단순 설정 수정은 OpenSpec을 생략한다. 프롬프트마다 새 변경을 만들지 않고 기존 명세·승인된 계획을 재사용한다.
- Impeccable 텔레메트리는 영구 설정에서 off를 확인했다. OpenSpec 명령에는 텔레메트리 opt-out 환경변수를 지정한다. 자동 편집 훅·live 모드·호스팅 서비스는 활성화하지 않았다. 자동 선택은 에이전트 지침이지 강제 실행 훅이 아니다.
- 검증: 임시 HTML의 `h1 → h3`를 Impeccable 탐지기가 `skipped-heading`으로 보고하고 종료 코드 2(발견 있음)를 반환했다. OpenSpec은 임시 변경 생성과 JSON 상태 조회에 성공했다. 새 OMP 세션에서 관련 스킬을 읽고 UI→Impeccable, 복잡한 권한 변경→OpenSpec, 설정 오타→생략을 선택했다. 설치 스크립트의 재실행·shfmt·ShellCheck도 통과했다. 실제 화면의 시각적 품질 향상이나 완전한 기능 변경의 명세 준수까지 검증한 것은 아니다.

### UI UX Pro Max — 격리 시험, 도입 보류 (2026-12-10)

- `ui-ux-pro-max-cli@2.15.0`의 `universal --global --offline` 설치를 임시 HOME에서 실행했다. Python 3 표준 라이브러리로 검색이 동작했지만 스킬 1개가 아니라 `ui-ux-pro-max`와 보조 스킬 6개가 생성된다. `--dry-run`은 설치기 도움말과 실제 실행에서 지원하지 않았다.
- 랭킹 분야 선택 UI를 대상으로 `category picker discoverability rankings` 검색은 결과 0개, `filter selection visible state` 재검색은 일반적인 선택 상태·칩 접근성 지침 3개를 반환했다. 기존 Impeccable의 인지 부하·활성 상태 점검과 비교해 이 사례의 추가 가치는 확인되지 않았다. 공유 브라우저 프로필 점유와 독립 Chrome 캡처 시간 초과로 실제 화면의 시각 비교도 수행하지 못했다.
- OMP 전역 설치·자동 선택 규칙은 추가하지 않았다. 실제 UI 작업에서 한 화면을 시각적으로 비교하기 전까지 보류한다.

## 다음 검토

RTK는 대표 테스트 실패의 진단 정보 보존과 실제 OMP 세션 절감 효과를 확인한다. Graphify는 공개 대형 프로젝트에서 기존 탐색·CodeGraph와 경로 정확도, 생성물과 갱신 비용을 비교한다. OpenSpec·Impeccable은 위 설치·스모크 검증을 마쳤으며 실제 변경에서 명세 유지 비용·UI 비평 효용을 확인한다. agent-browser의 격리된 상호작용과 Trivy의 공개 설정 검사는 필요 시 별도로 시험한다. Mole은 수동 분석과 사전 검토 후 정리에만 사용한다.

## 전체 랭킹 탐색 목록 (60개)

기준: 2026-12-09T12:44:21.968Z의 `github-top-stars` 분야 1,002개. 월평균은 Radar와 동일하게 누적 Stars를 운영 개월 수로 나누며 최소 1개월, 30.4375일/월을 적용한다. 종합 순위는 누적 Stars 순위 × 0.3 + 월평균 Stars 순위 × 0.7의 가중평균(낮을수록 상위)으로 정렬하고, 동점이면 누적 Stars, 저장소 ID 순으로 정렬한다. 전체 1,002개에서 순위를 산정한 뒤 후보만 선별하므로 번호가 연속하지 않는다. Infisical·Serena는 이 집계 밖의 비교 후보로 종합 순위를 추정하지 않는다. 종합 순위 미확인 항목은 끝에 둔다. 생성일 미확인 프로젝트의 월평균 순위는 모집단 크기 + 1로 계산한다. 아래는 설치 승인 목록이 아니다.

블로그에는 검토 가치가 있는 도구를 소개하고 보류 이유도 기록한다. 이미 정착된 기반 기술과 무관한 프로젝트는 생략 가능하다. 개인 설정 계획은 이 문서에 유지한다.

2026-12-10 상태는 공식 README·문서와 현재 dotfiles 구성을 비교한 **1차 적합성 판단**이다. 기존 설치 확인 외에 후보의 기능·성능·정확성을 실행 검증한 결과가 아니며, 필요시/비교/실험 후보는 자동 설치 승인이 아니다.

기존 50개에 초기 후보에만 있던 Caveman·Serena와 이번 추천 중 미기록 8개를 합쳤다. Firecrawl·n8n은 기존 항목을 유지하고 활용 조건을 보완했다. 분야별 표 대신 **종합 순위 오름차순**으로 읽으며, 기능과 개인 환경에서의 도입 판단을 구분한다. 기능 설명은 수집된 저장소 소개·기존 평가 근거를 바탕으로 하고, 이번 추천 10개는 공식 README·문서도 확인했다. Context7은 사용자 도입 확인과 이번 세션의 문서 조회 성공, Ponytail은 현재 세션 활성 상태를 반영했다.

| 종합 순위 | 도구 | 누적 Stars | 월평균 Stars(약) | 주요 기능 | 상태·활용 조건 |
|---:|---|---:|---:|---|---|
| 3 | [openclaw](https://github.com/openclaw/openclaw) | 395,912 | 31,703 | 외부 채널과 도구를 연결해 개인 AI 에이전트 작업 실행 | 부적합: 상주·외부 채널 요구 없음 |
| 4 | [Matt Pocock Skills](https://github.com/mattpocock/skills) | 343,368 | 33,816 | 요구사항 인터뷰·버그 진단·TDD·작업 회고를 위한 스킬 모음 | `grill-me`·`grilling`·`retro`·`writing-for-agents`를 OMP에 연동: 사용자 요청 시 인터뷰·회고; 실제 효용 검증 전 |
| 5 | [ECC](https://github.com/affaan-m/ECC) | 319,880 | 29,912 | 스킬·메모리·보안·조사 절차를 묶어 에이전트 작업체계 구성 | 보류: 광범위한 훅·메모리 중복 |
| 6 | [superpowers](https://github.com/obra/superpowers) | 335,264 | 23,971 | 개발 방법론을 에이전트 스킬로 제공해 작업 절차 안내 | 필요시: 현 OMP 절차와 중복 |
| 8 | [ponytail](https://github.com/DietrichGebert/ponytail) | 207,613 | 35,011 | 불필요한 코드·추상화를 줄이고 최소한의 완결된 변경 유도 | 현재 세션 활성; 초기 평가는 필요시였으며 별도 중복 도입 불필요 |
| 11 | [Anthropic Skills](https://github.com/anthropics/skills) | 206,174 | 14,170 | 문서 생성·편집 등 작업별 스킬; PDF·DOCX·PPTX·XLSX 포함 | 도입 후보: 지식 문서의 보고서·발표자료 변환; 현재 에이전트 호환성·의존성 확인 |
| 13 | [orca](https://github.com/stablyai/orca) | 168,428 | 19,173 | 여러 코딩 에이전트를 데스크톱·모바일·원격에서 관리 | 보류: tmux/workmux와 중복 |
| 14 | [graphify](https://github.com/Graphify-Labs/graphify) | 158,896 | 19,356 | 코드·문서·스키마 관계를 지식 그래프로 만들고 경로·영향 관계 조회 | 로컬 CLI·OMP 연동: 비교 전 |
| 16 | [UI UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | 161,479 | 13,140 | UI 색상·타이포그래피·레이아웃·접근성 가이드와 디자인 시스템 제안 | 격리 CLI 시험 후 보류: 실제 화면·Impeccable 대비 효용 미검증 |
| 17 | [MarkItDown](https://github.com/microsoft/markitdown) | 200,549 | 8,078 | PDF·Word·PowerPoint·Excel 등의 내용을 Markdown으로 변환 | 도입 후보: 외부 자료를 지식 문서·Graphify 입력으로 준비; 스캔 PDF는 별도 OCR 필요 |
| 18 | [Build Your Own X](https://github.com/codecrafters-io/build-your-own-x) | 568,251 | 5,515 | Git·DB·셸·검색엔진 등을 직접 구현하는 단계별 학습자료 모음 | 학습 후보: 한 주제씩 구현·기술 글로 정리; 설치 도구가 아님 |
| 21 | [firecrawl](https://github.com/firecrawl/firecrawl) | 218,539 | 6,874 | 웹페이지·사이트 내용을 Markdown·구조화 데이터로 추출 | 비교: 사이트 단위 추출 요구 시; 단일 URL 조회로 충분하면 추가 불필요 |
| 24 | [spec-kit](https://github.com/github/spec-kit) | 154,704 | 9,922 | 명세 기반 개발을 위한 문서·작업 절차 제공 | 비교: 큰 변경 때 OpenSpec과 |
| 25 | [MarkItDown](https://github.com/microsoft/markitdown) | 200,549 | 8,078 | PDF·Word·PowerPoint·Excel 등의 내용을 Markdown으로 변환 | 도입 후보: 외부 자료를 지식 문서·Graphify 입력으로 준비; 스캔 PDF는 별도 OCR 필요 |
| 30 | [archify](https://github.com/tt-a1i/archify) | 106,596 | 13,615 | 아이디어·계획·코드 구조를 다이어그램과 설명으로 변환하는 스킬 | 필요시: 공개 프로젝트 시각화 |
| 31 | [firecrawl](https://github.com/firecrawl/firecrawl) | 218,539 | 6,874 | 웹페이지·사이트 내용을 Markdown·구조화 데이터로 추출 | 비교: 사이트 단위 추출 요구 시; 단일 URL 조회로 충분하면 추가 불필요 |
| 33 | [impeccable](https://github.com/pbakaus/impeccable) | 124,359 | 9,744 | 코딩 에이전트에 UI 비평·감사·디자인 개선 지침 제공 | 설치·OMP 연동: UI 작업 자동 선택; 훅·클라우드 비활성 |
| 36 | [Build Your Own X](https://github.com/codecrafters-io/build-your-own-x) | 568,251 | 5,515 | Git·DB·셸·검색엔진 등을 직접 구현하는 단계별 학습자료 모음 | 학습 후보: 한 주제씩 구현·기술 글로 정리; 설치 도구가 아님 |
| 39 | [pi](https://github.com/earendil-works/pi) | 126,375 | 7,899 | 모델 API·에이전트 루프·TUI·코딩 CLI를 제공하는 도구 모음 | 사용 중: pi·omp 별도 실행 |
| 54 | [rtk](https://github.com/rtk-ai/rtk) | 89,259 | 8,468 | Git·테스트 등 개발 명령 출력을 압축해 모델 입력량 감소 | 설치·OMP 연동: 효과 검증 중 |
| 69 | [last30days-skill](https://github.com/mvanhorn/last30days-skill) | 82,627 | 7,867 | 여러 소셜·커뮤니티 출처에서 주제별 최근 동향 조사 | 보류: 세션·API 접근 부담 |
| 71 | [headroom](https://github.com/headroomlabs-ai/headroom) | 81,781 | 7,415 | 도구 출력·로그·파일·검색 문맥을 모델 입력 전에 압축 | 비교: 모델 프록시 부담 확인 |
| 74 | [codegraph](https://github.com/colbymchenry/codegraph) | 79,921 | 7,494 | 코드를 미리 인덱싱하고 변경에 맞춰 관계 그래프 갱신 | 비교: Graphify와 로컬 정확도 |
| 78 | [System Design Primer](https://github.com/donnemartin/system-design-primer) | 379,837 | 3,236 | 캐시·DB·분산 시스템 설계의 장단점·연습문제·Anki 카드 제공 | 학습 후보: 기술사 개념·설계 사례 보강; 시험 전용 교재는 아님 |
| 101 | [Mole](https://github.com/tw93/Mole) | 77,653 | 5,344 | 디스크 사용량 분석·캐시 정리·앱 제거·시스템 유지관리 | macOS CLI 도입: 수동 정리 |
| 117 | [n8n](https://github.com/n8n-io/n8n) | 213,614 | 2,384 | 시각적 워크플로와 코드로 여러 서비스·AI 작업 연결 | 보류: 상주 자동화 요구 없음; 반복 수집→요약→알림 요구가 생기면 재검토 |
| 118 | [OpenSpec](https://github.com/Fission-AI/OpenSpec) | 76,750 | 4,757 | AI 코딩 작업의 요구사항·변경을 명세 중심으로 기록 | 설치·OMP 연동: 복잡한 구현에 선택 적용; 작은 수정 생략 |
| 124 | [open-code-review](https://github.com/alibaba/open-code-review) | 59,036 | 8,747 | 정적 규칙과 LLM을 결합해 코드 변경 검토·행 단위 의견 생성 | 필요시: 큰 PR 별도 검토 |
| 145 | [crawl4ai](https://github.com/unclecode/crawl4ai) | 88,680 | 2,859 | 웹페이지를 크롤링하고 AI 처리용 콘텐츠 추출 | 비교: 로컬 다중 페이지 수집 시 |
| 148 | [herdr](https://github.com/herdrdev/herdr) | 54,945 | 6,513 | 터미널 멀티플렉싱과 코딩 에이전트 실행 환경 제공 | 기존 실험: 설치·설정됨 |
| 152 | [LocalSend](https://github.com/localsend/localsend) | 103,001 | 2,155 | 로컬 네트워크의 다른 OS 기기끼리 파일·텍스트 전송 | 활용 후보: Mac↔Windows·Android 자료 이동; AirDrop으로 충분하면 추가 불필요 |
| 159 | [chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp) | 62,612 | 4,197 | Chrome DevTools를 에이전트에 연결해 성능·네트워크·브라우저 상태 진단 | 필요시: 성능·네트워크 진단 |
| 161 | [agent-browser](https://github.com/vercel-labs/agent-browser) | 55,947 | 5,125 | 에이전트가 CLI로 브라우저 페이지를 탐색·조작 | 조건부 실험: 격리·종료 검증 |
| 162 | [MinerU](https://github.com/opendatalab/MinerU) | 84,933 | 2,549 | 복잡한 PDF·Office 문서를 Markdown·JSON으로 구조화 | 필요시: 복잡한 PDF/OCR |
| 168 | [Excalidraw](https://github.com/excalidraw/excalidraw) | 137,157 | 1,648 | 손그림 스타일 다이어그램·와이어프레임 편집과 SVG·PNG 내보내기 | 활용 후보: 기술사 개념도·블로그 그림; Mermaid로 충분하면 기존 방식 유지 |
| 175 | [context7](https://github.com/upstash/context7) | 66,161 | 3,235 | 라이브러리를 식별하고 최신·버전별 문서와 코드 예제 조회 | 도입됨: 사용자 확인; 이번 OMP 세션에서 MarkItDown 문서 조회 성공 |
| 187 | [codebase-memory-mcp](https://github.com/DeusData/codebase-memory-mcp) | 49,847 | 5,275 | 코드·문서·인프라 관계를 영속 그래프로 저장하고 MCP로 조회 | 비교: 대규모 영향 분석 시 |
| 208 | [uptime-kuma](https://github.com/louislam/uptime-kuma) | 95,369 | 1,462 | 서비스 가용성을 지속 감시하는 자체 호스팅 도구 | 필요시: 상시 감시 대상 없음 |
| 235 | [container](https://github.com/apple/container) | 52,276 | 2,853 | Mac의 경량 가상머신에서 Linux 컨테이너 생성·실행 | 보류: macOS 26 이상 필요 |
| 242 | [GitNexus](https://github.com/abhigyanpatwari/GitNexus) | 49,114 | 3,029 | 코드 관계를 분석해 탐색·이해를 돕는 코드 인텔리전스 도구 | 보류: 비상업 라이선스·중복 |
| 271 | [omarchy](https://github.com/omacom/omarchy) | 48,343 | 2,645 | 미리 구성된 Linux 데스크톱·개발 환경 제공 | 도입 제외: macOS와 플랫폼 불일치 |
| 296 | [Pake](https://github.com/tw93/Pake) | 64,347 | 1,291 | 웹사이트를 macOS·Windows·Linux 데스크톱 앱으로 패키징 | 보류: 대상 웹앱 없음 |
| 317 | [Recordly](https://github.com/webadderallorg/Recordly) | 38,243 | 4,287 | 제품·작업 과정을 보여 주는 시연 영상 제작 | 필요시 활용: 비밀 화면 제외 |
| 335 | [hoppscotch](https://github.com/hoppscotch/hoppscotch) | 81,074 | 925 | 웹·데스크톱·CLI에서 API 요청 작성·실행·테스트 | 비교: 협업·웹 UI 필요 시 |
| 352 | [coolify](https://github.com/coollabsio/coolify) | 68,102 | 967 | 자체 서버에 정적 사이트·애플리케이션·DB 배포·관리 | 부적합: 운영 서버 없음 |
| 438 | [bruno](https://github.com/usebruno/bruno) | 48,803 | 969 | API 요청 모음을 파일로 관리하고 요청·테스트 실행 | 필요시: 로컬 API 요청 모음 |
| 513 | [drawdb](https://github.com/drawdb-io/drawdb) | 40,503 | 993 | 브라우저에서 DB 관계 다이어그램을 편집하고 SQL 생성 | 기존 웹 활용 |
| 517 | [sniffnet](https://github.com/GyulyVGC/sniffnet) | 43,773 | 837 | 네트워크 트래픽을 관찰·분석하는 모니터링 도구 | 필요시: 패킷 진단 문제 발생 시 |
| 564 | [zx](https://github.com/google/zx) | 45,892 | 683 | JavaScript로 셸 명령을 조합하는 스크립트 작성 지원 | 필요시: Node 스크립트 한정 |
| 596 | [dive](https://github.com/wagoodman/dive) | 54,800 | 533 | Docker 이미지의 계층별 내용을 탐색·분석 | 필요시: 최적화할 이미지 없음 |
| 621 | [mise](https://github.com/jdx/mise) | 36,902 | 786 | 언어·개발 도구 버전, 환경변수와 프로젝트 작업 실행 관리 | 사용 중: Brewfile·설정 존재 |
| 632 | [bubbletea](https://github.com/charmbracelet/bubbletea) | 46,111 | 556 | Go로 대화형 터미널 UI를 만드는 프레임워크 | 부적합: 새 TUI 개발 계획 없음 |
| 648 | [streamlit](https://github.com/streamlit/streamlit) | 46,708 | 534 | Python으로 데이터 앱·대시보드를 작성·공유 | 필요시: 공유용 Python 앱 발생 시 |
| 656 | [searxng](https://github.com/searxng/searxng) | 40,356 | 594 | 여러 검색 서비스·DB의 결과를 한곳에 모으는 메타 검색엔진 | 보류: 검색 서버 운영 부담 |
| 687 | [appsmith](https://github.com/appsmithorg/appsmith) | 41,355 | 535 | DB·API와 연결한 관리 화면·내부 업무 도구·대시보드 제작 | 부적합: 운영할 내부 앱 없음 |
| 703 | [ClickHouse](https://github.com/ClickHouse/ClickHouse) | 51,487 | 408 | 대규모 데이터의 실시간 분석 쿼리를 처리하는 DBMS | 부적합: 서버형 분석 DB 불필요 |
| 740 | [duckdb](https://github.com/duckdb/duckdb) | 43,901 | 433 | 프로세스 안에 내장해 데이터 분석 쿼리를 실행하는 DB | 사용 중: Yazi 데이터 미리보기 |
| 770 | [changedetection.io](https://github.com/dgtlmoon/changedetection.io) | 36,301 | 516 | 웹페이지 변경을 감지하고 알림 전송 | 필요시: 지속 감시 URL 발생 시 |
| 777 | [trivy](https://github.com/aquasecurity/trivy) | 40,113 | 436 | 이미지·저장소·설정에서 취약점·비밀정보·잘못된 설정 검사 | 제한적 실험: 공개 설정 수동 검사 |
| 937 | [devdocs](https://github.com/freeCodeCamp/devdocs) | 39,706 | 252 | 여러 기술·API 문서를 한 화면에서 검색·열람 | 기존 북마크 |
| — | [Serena](https://github.com/oraios/serena) | 32,087¹ | 약 1.6k¹ | LSP 기반 심볼 조회·코드 탐색·편집을 MCP로 제공 | 필요시: 현재 LSP와 중복 |
| — | [infisical](https://github.com/Infisical/infisical) | 미확인 | 미확인 | 애플리케이션·환경별 비밀정보를 관리하는 플랫폼 | 보류: 현재 sops/age로 충분 |

### 이번 추천의 적용 범위

- Matt Pocock Skills는 `grill-me`·`grilling`·`retro`·`writing-for-agents`만 선별 설치한다. 사용자가 요청할 때 인터뷰 또는 작업 회고를 수행한다. 합의한 복잡한 변경만 OpenSpec에 기록하며, 회고의 환경 개선 제안은 검토 후 적용한다. OMP에는 업스트림 진입점이 호출하는 Skill 도구가 없어 해당 보조 스킬을 직접 읽도록 규칙을 둔다. 나머지 스킬은 설치하지 않는다.
- UI UX Pro Max는 임시 환경의 CLI 검색만 시험했다. 보조 스킬 6개가 함께 설치되고 기존 Impeccable과 지침이 겹치므로 OMP 상시 연동은 보류한다. 실제 UI 작업 하나에서 시각적 결과를 비교한 뒤 재판단한다.
- [MarkItDown](https://github.com/microsoft/markitdown)은 고충실도 문서 복제보다 모델 입력·텍스트 분석용 변환에 적합하다. 기본 PDF 변환은 텍스트 계층을 읽으므로 스캔 PDF는 별도 OCR이 필요하다. 이미지 설명·OCR 등 선택 기능의 외부 모델 전송 여부를 확인하고 원본을 유지한다.
- Build Your Own X와 System Design Primer는 설치할 프로그램이 아니라 학습자료다. 전자는 한 가지 기술의 구현 실습, 후자는 기술사 개념·설계 판단의 보충자료로 활용한다.
- Firecrawl은 Context7의 라이브러리 문서 조회와 달리 일반 웹 콘텐츠 수집용이다. Local·Cloud·자체 호스팅의 기능·전송 범위·운영 부담을 구분한다. n8n은 짧은 스크립트로 충분한 작업을 옮기지 않으며, 실제 반복 자동화 요구가 생길 때 자격증명·실행 기록 관리까지 검토한다.
- Excalidraw는 자유 배치·주석이 필요한 개념도·와이어프레임에 활용한다. LocalSend는 서로 다른 OS 기기 사이의 로컬 전송에 적합하며, 같은 네트워크의 방화벽·기기 격리 설정을 확인한다.

## TUI·CLI 추천

전체 후보 중 터미널에서 직접 실행·조작하는 도구 13개를 별도로 추렸다. **TUI는 대화형 터미널 화면, CLI는 명령·옵션·파이프로 사용하는 인터페이스**를 뜻한다. AI 스킬 모음, 웹·GUI 중심 앱, TUI 개발 라이브러리는 이 목록에서 제외한다. 독립 CLI 도구가 아닌 Context7 같은 문서 조회 연동도 전체 목록에서 관리한다.

순위·Stars·월평균은 위 전체 목록과 같은 2026-12-09 수집본 기준이며, TUI·CLI 안에서 순위를 다시 매기지 않고 종합 순위 오름차순으로 정렬한다. **사용 중·실험 중 항목과 신규 검토 후보를 구분**하고, 필요시 후보는 해당 작업이 생겼을 때만 도입한다. 기존 전체 목록의 보안·운영 제약과 검증 기록도 함께 적용한다.

| 종합 순위 | 도구 | 인터페이스 | 누적 Stars | 월평균 Stars(약) | 주요 기능 | 추천·사용 상태 |
|---:|---|---|---:|---:|---|---|
| 12 | [Graphify](https://github.com/Graphify-Labs/graphify) | CLI | 158,896 | 19,356 | 코드·문서 관계 그래프 생성과 호출·영향 관계 탐색 | 연동됨: 큰 공개 저장소에서 기존 검색 대비 효용 검증 |
| 25 | [MarkItDown](https://github.com/microsoft/markitdown) | CLI | 200,549 | 8,078 | PDF·Office 파일을 Markdown으로 변환하고 파이프 입력 처리 | 신규 도입 후보: 외부 자료 정리에 활용; 스캔 PDF는 별도 OCR 필요 |
| 31 | [Firecrawl](https://github.com/firecrawl/firecrawl) | CLI | 218,539 | 6,874 | 웹 콘텐츠를 Markdown·구조화 데이터로 추출 | 필요시 비교: 사이트 단위 수집; Local·Cloud 전송 범위 구분 |
| 39 | [pi](https://github.com/earendil-works/pi) | TUI·CLI | 126,375 | 7,899 | 터미널에서 모델과 대화하며 코딩 에이전트 작업 실행 | 사용 중: pi·OMP를 별도로 실행하며 중복 도입 불필요 |
| 54 | [RTK](https://github.com/rtk-ai/rtk) | CLI | 89,259 | 8,468 | 개발 명령 출력을 압축해 모델 입력량 감소 | 연동됨: 실패·진단 정보 보존과 실제 절감 효과 검증 |
| 101 | [Mole](https://github.com/tw93/Mole) | TUI·CLI | 77,653 | 5,344 | 디스크 사용량을 탐색하고 캐시·앱·빌드 산출물 정리 | 도입됨: 분석·미리보기 후 수동 정리; 삭제 자동화 금지 |
| 148 | [Herdr](https://github.com/herdrdev/herdr) | 터미널 멀티플렉서 | 54,945 | 6,513 | 터미널 작업과 코딩 에이전트 실행 환경 관리 | 실험 중: 기존 tmux와 비교; 기본 환경 교체는 별도 판단 |
| 161 | [agent-browser](https://github.com/vercel-labs/agent-browser) | CLI | 55,947 | 5,125 | 명령으로 브라우저 페이지 탐색·조작 | 조건부 실험: 기존 브라우저 도구로 부족할 때; 세션 격리·종료 검증 |
| 564 | [zx](https://github.com/google/zx) | CLI·스크립팅 | 45,892 | 683 | JavaScript에서 셸 명령과 비동기 작업 조합 | 필요시: Node 기반 자동화가 복잡할 때; 단순 셸 스크립트는 유지 |
| 596 | [dive](https://github.com/wagoodman/dive) | TUI·CLI | 54,800 | 533 | Docker·OCI 이미지 계층별 파일 변경·공간 낭비 분석 | 필요시: 이미지 용량 최적화 작업이 생길 때 |
| 621 | [mise](https://github.com/jdx/mise) | CLI | 36,902 | 786 | 도구·런타임 버전, 환경변수와 프로젝트 작업 관리 | 사용 중: 기존 버전 관리와 작업 실행에 활용 |
| 740 | [DuckDB](https://github.com/duckdb/duckdb) | CLI·SQL 셸 | 43,901 | 433 | 서버 없이 로컬 데이터를 SQL로 분석 | 사용 중: Yazi 미리보기와 로컬 데이터 분석에 활용 |
| 777 | [Trivy](https://github.com/aquasecurity/trivy) | CLI | 40,113 | 436 | 저장소·컨테이너의 취약점·비밀정보·설정 오류 검사 | 제한적 실험: 공개 dotfiles 수동 검사; 결과 로그 외부 공개 금지 |

이 분류는 기존 60개 평가 목록의 추천 보기다. 설치 여부만으로 기능의 효과를 검증했다고 보지 않으며, 이미 정착된 fzf·Yazi·lazygit 등 터미널 기반 도구를 새 도입 후보로 중복 추천하지 않는다. 일반적인 사용법은 [devkit](https://github.com/clang-engineer/devkit)의 도구 지도·치트시트를 따른다.

## 사용 주체별 도구 평가

종합 순위는 발견 지표이며, 실제 도입 우선순위는 사용 주체와 기존 환경에서의 활용처를 기준으로 판단한다. 아래 분류는 실제 사용량 통계가 아니라 설계 목적과 개인 환경에 따른 분류이며, 한 도구가 여러 역할을 가질 수 있다.

| 분류 | 판단 기준 | 기존 환경의 예시 | 추가 검토 후보 |
|---|---|---|---|
| User-facing Tools | 사람이 터미널에서 직접 탐색·편집·조작 | Harlequin, Neovim, Yazi, lazygit, lazydocker, btop, Herdr | dive, Mole(도입됨) |
| Backend / Composable Tools | 다른 프로그램·스크립트·에이전트에서 호출하는 처리 기능 | DuckDB, rg, fd, jq, Poppler | MarkItDown, Trivy, Firecrawl, MinerU, Crawl4AI |
| Agent Tools | 에이전트의 실행·조회·분석 능력 확장 | RTK, Graphify, Context7 | agent-browser, Chrome DevTools MCP, CodeGraph |
| Agent Skills | 에이전트의 작업 절차와 판단 지침 확장 | OpenSpec, Impeccable, Matt Pocock Skills | Anthropic Skills, Archify, Last30Days |

### 에이전트 구성 요소별 평가

[Radar](https://clang-engineer.github.io/radar/)의 분야 및 [Devkit 확장 생태계 지도](https://github.com/clang-engineer/devkit/blob/main/reference/tool-ecosystem.md)와 용어를 맞춘다. 아래는 사용 주체 분류와 별개인 확장 역할 분류다.

| 분야 | 기존 도입·실험 | 추가 비교 후보 |
|---|---|---|
| Agent Runtimes | Pi, OMP | OpenClaw |
| Agent Skills | Impeccable, Matt Pocock Skills, OpenSpec의 워크플로 Skills | Anthropic Skills, Superpowers, Archify |
| Agent Tools | RTK, Graphify, Context7(문서 조회) | agent-browser, CodeGraph, Headroom |
| MCP Servers | Context7은 네이티브 확장으로 도입(MCP 미등록) | Serena, Chrome DevTools MCP |
| Agent Extensions | RTK·Graphify 연동 확장, Ponytail(Rules & Prompts) | 런타임별 플러그인 및 Memory |
| Agent Bundles | 별도 범용 Bundle 도입 없음 | ECC |
| Agent Orchestration | Herdr는 멀티플렉서 실험으로 별도 관리 | workmux, Orca(도입 상태 별도 확인) |

분류는 프로젝트의 주목적과 제공 인터페이스를 구분한다. MCP 서버를 제공하는 프로젝트라도 현재 설치 방식이 네이티브 확장일 수 있다. 범용 DuckDB·MarkItDown·Trivy 등은 기존 기능 분야에 두며, 에이전트에서 호출할 수 있다는 이유만으로 AI 전용 도구로 분류하지 않는다. 후보 상태와 설치 승인 여부는 위 평가 기록을 따른다.

### 도입 원칙

- 직접 사용하는 도구는 반복적인 터미널 작업의 편의성, 키맵, 탐색 및 편집 경험을 우선한다.
- 기반 도구는 구체적인 소비 주체(Yazi, Neovim, 셸 스크립트, 에이전트 등)와 연동 목적이 있을 때 도입한다. 단순히 설치하거나 Stars가 높다는 이유만으로 추가하지 않는다.
- 에이전트 도구·스킬은 기존 기능과 중복 여부, 호출 인터페이스, 자동 선택 조건, 보안 및 관리 비용을 확인한다. 설치만으로 자동 활용을 보장하지 않는다.
- DB 작업의 주력 TUI는 Harlequin으로 유지한다. DuckDB는 Yazi 미리보기와 로컬 데이터 처리에 활용하며, Harlequin의 DuckDB 어댑터는 자체 Python DuckDB 엔진을 사용한다. 다른 DBMS 전용 어댑터가 모두 DuckDB를 거치는 것은 아니다. 원격 DB 접속을 DuckDB로 통합하는 변경은 별도 검증 전 적용하지 않는다.

## 분야별 비교 근거

### AI 에이전트 및 개발 방법론


[spec-kit](https://github.github.io/spec-kit/integrations/omp.html)과 [OpenSpec](https://openspec.dev/docs/supported-tools)은 모두 OMP를 지원한다. OpenSpec은 설치·OMP 자동 선택 규칙을 적용했으며, 복잡한 변경의 명세와 작업 기록에 사용한다. 작은 dotfiles 수정에 전체 명세 절차를 강제하지 않는다. 실제 변경에서 산출물·유지 비용을 확인하며 spec-kit을 중복 설치하지 않는다. Superpowers/ECC는 기존 OMP 작업 규칙과 역할이 겹친다.

### AI 컨텍스트 및 코드 분석


코드 그래프 계열은 현재 LSP·검색과 다른 복잡한 관계 질의가 필요한 저장소에서만 **한 번에 하나씩** 비교한다. [Serena](https://github.com/oraios/serena)는 심볼 조회·편집용 LSP 기반 MCP로 현재 LSP와 겹친다. [CodeGraph 텔레메트리](https://github.com/colbymchenry/codegraph/blob/main/TELEMETRY.md)는 기본 활성이라 시험 전 비활성화 여부를 확인한다. [GitNexus](https://github.com/abhigyanpatwari/GitNexus)는 비상업 라이선스를 확인해야 한다. [Context7](https://github.com/upstash/context7/blob/master/docs/clients/pi.mdx)은 외부 서비스의 문서를 읽는다. 초기에는 버전별 문서 조회 수요가 있을 때 연결하는 후보였으나, 현재는 도입되어 이번 세션에서 MarkItDown 문서 조회에 사용했다. [Open Code Review](https://github.com/alibaba/open-code-review)는 네이티브 LLM 모드에서 변경 코드를 모델 엔드포인트로 전송한다. [Headroom](https://github.com/headroomlabs-ai/headroom#agent-compatibility)은 `omp` 래퍼를 제공하지만 모델 프록시·인증 경계를 추가한다. [Caveman](https://github.com/JuliusBrussee/caveman#six-rocks-one-install)은 짧은 응답뿐 아니라 도구 결과·모델 선택까지 다루므로 기존 간결 규칙·RTK와 겹친다.

### 웹 자동화 및 정보 수집


기존 `pi-web-access`는 검색·URL 조회를 맡는다. Firecrawl/Crawl4AI는 **사이트 단위 수집** 요구가 있을 때 비교한다. [agent-browser](https://agent-browser.dev/sessions)는 세션을 유지하므로 브라우저 격리·소유 프로세스 종료를 검증해야 한다. [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp#disclaimers)는 브라우저 내용을 MCP에 노출하고 사용 통계·CrUX 전송 옵션이 있어 상시 등록하지 않는다. 개인 Chrome 프로필과 디버깅 포트 취급은 기존 OMP 안전 규칙을 따른다.


### 인프라 및 보안


[Apple container](https://github.com/apple/container#requirements)는 이 머신보다 높은 macOS 26 이상을 요구한다. [Trivy](https://trivy.dev/latest/docs/target/filesystem/)는 기존 shellcheck·prek와 달리 파일시스템의 취약점·비밀정보를 검사하므로 공개 dotfiles 한정 수동 실험 가치가 있다. 결과에 비밀값이 포함될 수 있어 로그 공개·자동 업로드는 하지 않는다. Infisical/n8n은 운영 서비스와 자격증명 저장 경계를 추가하므로 현재 설정에 기본 도입하지 않는다.

### 데이터베이스 및 API


DuckDB는 이미 Brewfile·Yazi에서 사용 중이다. 반복할 API 요청 모음이 생기면 [파일 기반 Bruno](https://github.com/usebruno/bruno)를 `curl`과 비교한다. [Hoppscotch](https://github.com/hoppscotch/hoppscotch)는 협업 기능이 필요한 경우에만 비교하고, 내부 API 요청이 호스팅 프록시를 경유하는 설정인지 확인한다. 토큰을 공유·커밋하지 않는다.

### 문서·UI·시각화


Archify는 다이어그램 생성 **스킬**, Impeccable은 UI 비평 **스킬·탐지기**, Bubble Tea는 Go **라이브러리**라 설치형 사용자 도구와 다르다. [Impeccable](https://github.com/pbakaus/impeccable#live-mode)은 설치 후 OMP의 UI 작업에 자동 선택하도록 연결했다. 요청된 UI 수정은 허용하되 자동 편집 훅·live 모드·호스팅 연동은 켜지 않는다. MinerU는 Poppler 미리보기로 해결되지 않는 구조화 문서가 생길 때만 로컬 처리와 외부 업로드를 구분해 비교한다.
