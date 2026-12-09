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

- 모든 도구 추천 및 경쟁 비교에서 누적 Stars와 생성일 대비 월평균 Stars를 함께 표시한다. 계획 문서에도 도구별 두 지표와 기준일을 기록하고, 확인할 수 없는 값은 미확인으로 표시한다.

- 누적 Stars, 생성일 대비 월평균 Stars(누적 Stars / 경과 월), 실제 7·30·90일 증가량, 최근 업데이트 및 유지보수.
- 월평균은 최근 한 달 증가량과 구분한다. 기록이 없으면 미집계로 표시한다. Stars는 관심도이지 품질이나 사용량의 보증이 아니다.
- 기존 도구와의 중복, 실제 해결할 문제, 기능 차별성, 기술적 가치, 설치 및 운영 비용, 플랫폼·에이전트 호환성.
- 공식 문서 및 실제 테스트를 우선한다. 미확인 기능은 확정하지 않는다.
- 회사 코드·문서의 외부 LLM 전송 여부, 라이선스, 보안 정책을 확인한다.

상태: 발견 → 검토 → 도입 후보 → 실험 → 유지 / 보류 / 제거. 후보 확정은 설치 완료를 의미하지 않는다.

## 후보 목록

기준: 2026-12-09 [랭킹 수집 데이터](https://github.com/clang-engineer/clang-engineer.github.io/blob/main/data/rankings.json).

| 도구 | 분야 | Stars | 월평균(약) | 7일 증가 | 상태 |
|---|---|---:|---:|---:|---|
| [RTK](https://github.com/rtk-ai/rtk) | 명령 출력 압축 | 89,259 | 8.5k | 미집계 | 제한적 실험 후보: OMP 프로젝트 한정 |
| [Graphify](https://github.com/Graphify-Labs/graphify) | 코드 관계 분석 | 158,896 | 19.4k | 3,719 | 비교 후보: 로컬 그래프 효용 미검증 |
| [Headroom](https://github.com/headroomlabs-ai/headroom) | 컨텍스트 압축 | 81,781 | 7.3k | 600 | 비교 후보 |
| [Caveman](https://github.com/JuliusBrussee/caveman) | 출력·도구 응답 압축 | 125,744 | 15.2k | 1,951 | 보류: 프록시·기존 간결 규칙 중복 |
| [CodeGraph](https://github.com/colbymchenry/codegraph) | 코드 인덱싱 | 79,921 | 7.5k | 709 | 비교 후보: Graphify와 대조 |
| [Serena](https://github.com/oraios/serena) | 심볼 기반 코드 탐색 | 32,087¹ | 약 1.6k¹ | 미집계 | 필요시: 현재 LSP와 중복 |
| [Orca](https://github.com/stablyai/orca) | 에이전트 관리 | 168,428 | 19.2k | 22,166 | 보류: tmux/Herdr와 역할 중복 |
| [Mole](https://github.com/tw93/Mole) | macOS 시스템 관리 | 77,653 | 5.3k | 1,861 | 실험 후보: 분석만, 삭제 보류 |

¹ Serena는 랭킹 스냅샷에 없던 비교 대상으로 [2026-12-10 GitHub 메타데이터](https://api.github.com/repos/oraios/serena)의 Stars와 생성일(2025-03-23) 기준 월평균을 별도로 산정했다.

## 재검토 (2026-12-10)

위 지표는 2026-12-09 랭킹 스냅샷이며 월평균은 생성일 대비 누적값이다. [GitHub 저장소 메타데이터](https://api.github.com/repos/rtk-ai/rtk), [Graphify](https://api.github.com/repos/Graphify-Labs/graphify), [Mole](https://api.github.com/repos/tw93/Mole)에서 세 저장소의 최근 push 및 라이선스를 확인했다. Stars만으로 도입을 승인하지 않는다. 설치·연동·삭제 명령은 실행하지 않았다.

### RTK — 제한된 실험 후보

- 목적: 에이전트가 실행한 CLI 명령의 출력을 압축한다. 기존 셸 도구는 유지한다. [공식 OMP 연동](https://www.rtk-ai.app/docs/getting-started/supported-agents/#oh-my-pi-omp)은 `rtk init --agent omp`로 프로젝트의 `.omp/extensions/rtk.ts`를 생성한다. 전역 설치는 `--global`을 추가하며 기본 OMP 프로필만 자동 탐지한다.
- 이 환경은 전용 read/grep/find 도구를 사용하므로 bash 출력 압축의 실제 혜택은 별도 측정이 필요하다. 명령 재작성으로 오류 세부 정보가 누락되거나 승인·감사 경계가 달라질 수 있다. [절감 지표](https://www.rtk-ai.app/docs/getting-started/embedding/#what-the-numbers-mean)는 출력 바이트 기반 추정치이지 청구 비용이 아니다.
- 다음 단계: 설치 승인 후 한 프로젝트에서 `rtk init --agent omp --dry-run`으로 생성 파일·기존 설정 충돌을 확인한다. 실제 git/rg/테스트 실패 출력과 원본을 비교하고 `rtk gain` 및 원본 출력 복구 경로를 확인한 뒤 전역 활성화·chezmoi 관리 여부를 판단한다. [텔레메트리](https://www.rtk-ai.app/docs/resources/telemetry/)는 기본 꺼짐이며 실험 시에도 동의하지 않는다.

### Graphify — 로컬 비교 후보

- 코드 관계 그래프는 현재의 rg/LSP 탐색과 일부 겹친다. [공식 CLI](https://docs.graphify.com/open-source/installation.md)는 `graphifyy`를 `uv tool install`로 설치한다. **이전 검토의 OMP 미지원 판단은 잘못됐다.** [공식 Pi/OMP 안내](https://docs.graphify.com/open-source/agents/other.md#pi-and-oh-my-pi)에 `graphify install --platform pi`, `graphify pi guard install`, OMP의 `omp plugin install "$(graphify pi guard path)"`가 명시돼 있다. 설치 후 Python 환경 변경 시 플러그인 경로를 갱신해야 한다.
- [로컬 코드 전용 추출](https://docs.graphify.com/open-source/quickstart.md#keep-everything-on-your-machine)은 `graphify extract . --code-only` 및 `graphify cluster-only . --no-label`로 가능하다. 기본 문서·미디어 의미 분석은 모델로 내용이 전송될 수 있으며 생성된 `graphify-out/`에도 소스 정보가 남는다. 회사·비밀 저장소는 출력 저장 위치와 전송 경로 검증 전 제외한다.
- 다음 단계: 큰 공개 프로젝트에서 우선 CLI만 실행해 기존 탐색·CodeGraph와 경로 정확성 및 갱신 비용을 비교한다. 우세할 때만 Pi/OMP 가드·Git Hook을 별도로 검토한다. 호스팅 Graphify는 계정·원격 인덱싱을 사용하는 별개 제품이다.

### Mole — 분석 한정 실험 후보

- `duf --only local` 실행 결과 시스템 APFS의 가용 공간은 8.6G(사용률 96.2%)로 저장 공간 압박이 실제 있다. `dust`, `duf`, `btop`은 이미 설치됐고 `dust -d 1 .`로 현재 프로젝트 디스크 분석도 확인했다. `mo analyze`가 더 유용한 원인 탐색을 제공하는지 비교할 가치가 있지만 청소가 필요한 파일은 아직 확인되지 않았다.
- [공식 README](https://github.com/tw93/Mole#preview-safely)는 삭제 전 `--dry-run`을 안내한다. `clean`, `purge`, `installer`는 영구 삭제하고 `uninstall`은 기본적으로 휴지통을 사용한다. [자체 보안 검토](https://github.com/tw93/Mole/blob/main/SECURITY_AUDIT.md)는 독립 인증이 아니며 경합 중 경로 교체 위험을 남겨 둔다.
- 저장 공간 원인을 기존 `dust`로 먼저 확인한다. 부족할 때 macOS에서만 `brew install mole`로 CLI를 수동 시험하고 `mo analyze`와 `mo clean --dry-run`의 후보를 검토한다. 실제 삭제는 별도 승인 전 실행하지 않고 macOS/Linux/Windows 공통 필수 패키지에도 추가하지 않는다.

## 다음 검토

우선 기존 도구로 저장 공간 원인을 확인하고 Mole 분석의 추가 가치를 비교한다. RTK는 프로젝트 한정으로 실제 절감과 실패 출력 보존을 확인한다. 새 후보는 OpenSpec의 중간 규모 변경 기록, agent-browser의 격리된 상호작용, Trivy의 공개 설정 검사를 각각 필요가 생긴 한 경로에서만 시험한다. Graphify는 큰 공개 프로젝트에서 CodeGraph와 로컬 CLI를 비교한다. 성장세만으로 중복 도입하지 않는다.

## 전체 랭킹 탐색 목록 (50개)

기준: 2026-12-09T12:44:21.968Z; 월평균은 Radar와 동일하게 최소 1개월, 30.4375일/월 기준. 종합 순위는 누적 순위와 월평균 순위의 평균(동점 누적 Stars 우선). 수집 대상 전체에서 산정 후 선별한다. Infisical은 수집 외 예외 후보이며 지표 미확인. 아래는 설치 승인 목록이 아니다.

블로그에는 검토 가치가 있는 도구를 소개하고 보류 이유도 기록한다. 이미 정착된 기반 기술과 무관한 프로젝트는 생략 가능하다. 개인 설정 계획은 이 문서에 유지한다.

2026-12-10 상태는 공식 README·문서와 현재 dotfiles 구성을 비교한 **1차 적합성 판단**이다. 기존 설치 확인 외에 후보의 기능·성능·정확성을 실행 검증한 결과가 아니며, 필요시/비교/실험 후보는 자동 설치 승인이 아니다.

### AI 에이전트 및 개발 방법론

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [superpowers](https://github.com/obra/superpowers) | 6 | 335,264 | 23,971 | 개발 방법론 | 필요시: 현 OMP 절차와 중복 |
| [ECC](https://github.com/affaan-m/ECC) | 5 | 319,880 | 29,912 | 에이전트 작업체계 | 보류: 광범위한 훅·메모리 중복 |
| [ponytail](https://github.com/DietrichGebert/ponytail) | 8 | 207,613 | 35,011 | 간결한 구현 유도 스킬 | 필요시: 기존 범위 규칙과 중복 |
| [spec-kit](https://github.com/github/spec-kit) | 24 | 154,704 | 9,922 | 명세 기반 개발 | 비교: 큰 변경 때 OpenSpec과 |
| [OpenSpec](https://github.com/Fission-AI/OpenSpec) | 144 | 76,750 | 4,757 | 명세 기반 개발 | 제한적 실험: 중간 규모 변경 |
| [pi](https://github.com/earendil-works/pi) | 36 | 126,375 | 7,899 | 에이전트 프레임워크 | 사용 중: pi·omp 별도 실행 |
| [orca](https://github.com/stablyai/orca) | 13 | 168,428 | 19,173 | 에이전트 관리 | 보류: tmux/workmux와 중복 |
| [openclaw](https://github.com/openclaw/openclaw) | 2 | 395,912 | 31,703 | 개인 AI 게이트웨이 | 부적합: 상주·외부 채널 요구 없음 |

[spec-kit](https://github.github.io/spec-kit/integrations/omp.html)과 [OpenSpec](https://openspec.dev/docs/supported-tools)은 모두 OMP를 지원한다. 작은 dotfiles 수정에 전체 명세 절차를 강제하지 않는다. 중간 규모 변경에 가벼운 OpenSpec을 한 번 시험하고, spec-kit의 산출물·운영 부담과 비교한다. Superpowers/ECC는 기존 OMP 작업 규칙과 역할이 겹친다.

### AI 컨텍스트 및 코드 분석

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [graphify](https://github.com/Graphify-Labs/graphify) | 14 | 158,896 | 19,356 | 코드 지식 그래프 | 비교: 큰 공개 프로젝트 로컬 CLI |
| [rtk](https://github.com/rtk-ai/rtk) | 82 | 89,259 | 8,468 | CLI 출력 압축 | 제한적 실험: OMP 프로젝트 한정 |
| [headroom](https://github.com/headroomlabs-ai/headroom) | 101 | 81,781 | 7,415 | 컨텍스트 압축 | 비교: 모델 프록시 부담 확인 |
| [codegraph](https://github.com/colbymchenry/codegraph) | 105 | 79,921 | 7,494 | 코드 인덱싱 | 비교: Graphify와 로컬 정확도 |
| [codebase-memory-mcp](https://github.com/DeusData/codebase-memory-mcp) | 275 | 49,847 | 5,275 | 코드 관계 저장 | 비교: 대규모 영향 분석 시 |
| [GitNexus](https://github.com/abhigyanpatwari/GitNexus) | 328 | 49,114 | 3,029 | 코드 관계 분석 | 보류: 비상업 라이선스·중복 |
| [context7](https://github.com/upstash/context7) | 206 | 66,161 | 3,235 | 기술 문서 조회 | 필요시: 버전별 API 문서 수요 |
| [open-code-review](https://github.com/alibaba/open-code-review) | 188 | 59,036 | 8,747 | 코드 리뷰 | 필요시: 큰 PR 별도 검토 |

코드 그래프 계열은 현재 LSP·검색과 다른 복잡한 관계 질의가 필요한 저장소에서만 **한 번에 하나씩** 비교한다. [Serena](https://github.com/oraios/serena)는 심볼 조회·편집용 LSP 기반 MCP로 현재 LSP와 겹친다. [CodeGraph 텔레메트리](https://github.com/colbymchenry/codegraph/blob/main/TELEMETRY.md)는 기본 활성이라 시험 전 비활성화 여부를 확인한다. [GitNexus](https://github.com/abhigyanpatwari/GitNexus)는 비상업 라이선스를 확인해야 한다. [Context7](https://github.com/upstash/context7/blob/master/docs/clients/pi.mdx)은 외부 서비스의 문서를 읽으므로 버전별 문서 조회가 반복될 때만 연결한다. [Open Code Review](https://github.com/alibaba/open-code-review)는 네이티브 LLM 모드에서 변경 코드를 모델 엔드포인트로 전송한다. [Headroom](https://github.com/headroomlabs-ai/headroom#agent-compatibility)은 `omp` 래퍼를 제공하지만 모델 프록시·인증 경계를 추가한다. [Caveman](https://github.com/JuliusBrussee/caveman#six-rocks-one-install)은 짧은 응답뿐 아니라 도구 결과·모델 선택까지 다루므로 기존 간결 규칙·RTK와 겹친다.

### 웹 자동화 및 정보 수집

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [firecrawl](https://github.com/firecrawl/firecrawl) | 21 | 218,539 | 6,874 | 웹 추출 | 비교: 사이트 단위 추출 요구 시 |
| [agent-browser](https://github.com/vercel-labs/agent-browser) | 230 | 55,947 | 5,125 | 브라우저 조작 | 조건부 실험: 격리·종료 검증 |
| [chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp) | 208 | 62,612 | 4,197 | 브라우저 디버깅 | 필요시: 성능·네트워크 진단 |
| [last30days-skill](https://github.com/mvanhorn/last30days-skill) | 97 | 82,627 | 7,867 | 트렌드 조사 | 보류: 세션·API 접근 부담 |
| [crawl4ai](https://github.com/unclecode/crawl4ai) | 146 | 88,680 | 2,859 | 웹 크롤링 | 비교: 로컬 다중 페이지 수집 시 |
| [changedetection.io](https://github.com/dgtlmoon/changedetection.io) | 840 | 36,301 | 516 | 웹 변경 감지 | 필요시: 지속 감시 URL 발생 시 |
| [searxng](https://github.com/searxng/searxng) | 717 | 40,356 | 594 | 통합 검색 | 보류: 검색 서버 운영 부담 |

기존 `pi-web-access`는 검색·URL 조회를 맡는다. Firecrawl/Crawl4AI는 **사이트 단위 수집** 요구가 있을 때 비교한다. [agent-browser](https://agent-browser.dev/sessions)는 세션을 유지하므로 브라우저 격리·소유 프로세스 종료를 검증해야 한다. [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp#disclaimers)는 브라우저 내용을 MCP에 노출하고 사용 통계·CrUX 전송 옵션이 있어 상시 등록하지 않는다. 개인 Chrome 프로필과 디버깅 포트 취급은 기존 OMP 안전 규칙을 따른다.

### 시스템 및 개발 환경

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [Mole](https://github.com/tw93/Mole) | 133 | 77,653 | 5,344 | 시스템 유지관리 | 실험 후보: 분석만, 삭제 보류 |
| [herdr](https://github.com/herdrdev/herdr) | 224 | 54,945 | 6,513 | 터미널 멀티플렉서 | 기존 실험: 설치·설정됨 |
| [omarchy](https://github.com/omacom/omarchy) | 344 | 48,343 | 2,645 | 통합 Linux 환경 | 도입 제외: macOS와 플랫폼 불일치 |
| [mise](https://github.com/jdx/mise) | 742 | 36,902 | 786 | 도구 버전 관리 | 사용 중: Brewfile·설정 존재 |
| [Pake](https://github.com/tw93/Pake) | 307 | 64,347 | 1,291 | 웹 앱 패키징 | 보류: 대상 웹앱 없음 |
| [zx](https://github.com/google/zx) | 575 | 45,892 | 683 | 스크립팅 | 필요시: Node 스크립트 한정 |

### 인프라 및 보안

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [container](https://github.com/apple/container) | 301 | 52,276 | 2,853 | 컨테이너 실행 | 보류: macOS 26 이상 필요 |
| [coolify](https://github.com/coollabsio/coolify) | 320 | 68,102 | 967 | 배포 플랫폼 | 부적합: 운영 서버 없음 |
| [uptime-kuma](https://github.com/louislam/uptime-kuma) | 180 | 95,369 | 1,462 | 가용성 감시 | 필요시: 상시 감시 대상 없음 |
| [dive](https://github.com/wagoodman/dive) | 541 | 54,800 | 533 | 이미지 분석 | 필요시: 최적화할 이미지 없음 |
| [sniffnet](https://github.com/GyulyVGC/sniffnet) | 562 | 43,773 | 837 | 네트워크 분석 | 필요시: 패킷 진단 문제 발생 시 |
| [trivy](https://github.com/aquasecurity/trivy) | 805 | 40,113 | 436 | 취약점 검사 | 제한적 실험: 공개 설정 수동 검사 |
| [infisical](https://github.com/Infisical/infisical) | — | 미확인 | 미확인 | 비밀정보 관리 | 보류: 현재 sops/age로 충분 |
| [n8n](https://github.com/n8n-io/n8n) | 79 | 213,614 | 2,384 | 워크플로 자동화 | 보류: 상주 자동화 요구 없음 |

[Apple container](https://github.com/apple/container#requirements)는 이 머신보다 높은 macOS 26 이상을 요구한다. [Trivy](https://trivy.dev/latest/docs/target/filesystem/)는 기존 shellcheck·prek와 달리 파일시스템의 취약점·비밀정보를 검사하므로 공개 dotfiles 한정 수동 실험 가치가 있다. 결과에 비밀값이 포함될 수 있어 로그 공개·자동 업로드는 하지 않는다. Infisical/n8n은 운영 서비스와 자격증명 저장 경계를 추가하므로 현재 설정에 기본 도입하지 않는다.

### 데이터베이스 및 API

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [drawdb](https://github.com/drawdb-io/drawdb) | 598 | 40,503 | 993 | ERD | 기존 웹 활용 |
| [duckdb](https://github.com/duckdb/duckdb) | 749 | 43,901 | 433 | 임베디드 분석 DB | 사용 중: Yazi 데이터 미리보기 |
| [ClickHouse](https://github.com/ClickHouse/ClickHouse) | 657 | 51,487 | 408 | 분석 DB | 부적합: 서버형 분석 DB 불필요 |
| [bruno](https://github.com/usebruno/bruno) | 446 | 48,803 | 969 | API 테스트 | 필요시: 로컬 API 요청 모음 |
| [hoppscotch](https://github.com/hoppscotch/hoppscotch) | 284 | 81,074 | 925 | API 테스트 | 비교: 협업·웹 UI 필요 시 |
| [appsmith](https://github.com/appsmithorg/appsmith) | 729 | 41,355 | 535 | 내부 업무 도구 | 부적합: 운영할 내부 앱 없음 |
| [streamlit](https://github.com/streamlit/streamlit) | 640 | 46,708 | 534 | 데이터 앱 | 필요시: 공유용 Python 앱 발생 시 |

DuckDB는 이미 Brewfile·Yazi에서 사용 중이다. 반복할 API 요청 모음이 생기면 [파일 기반 Bruno](https://github.com/usebruno/bruno)를 `curl`과 비교한다. [Hoppscotch](https://github.com/hoppscotch/hoppscotch)는 협업 기능이 필요한 경우에만 비교하고, 내부 API 요청이 호스팅 프록시를 경유하는 설정인지 확인한다. 토큰을 공유·커밋하지 않는다.

### 문서·UI·시각화

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [archify](https://github.com/tt-a1i/archify) | 37 | 106,596 | 13,615 | 에이전트 다이어그램 스킬 | 필요시: 공개 프로젝트 시각화 |
| [impeccable](https://github.com/pbakaus/impeccable) | 32 | 124,359 | 9,744 | 에이전트 UI 설계·비평 스킬 | 제한적 실험: UI 수정 시 |
| [MinerU](https://github.com/opendatalab/MinerU) | 158 | 84,933 | 2,549 | 문서 추출 | 필요시: 복잡한 PDF/OCR |
| [Recordly](https://github.com/webadderallorg/Recordly) | 473 | 38,243 | 4,287 | 시연 영상 | 필요시 활용: 비밀 화면 제외 |
| [bubbletea](https://github.com/charmbracelet/bubbletea) | 628 | 46,111 | 556 | Go TUI 프레임워크 | 부적합: 새 TUI 개발 계획 없음 |
| [devdocs](https://github.com/freeCodeCamp/devdocs) | 926 | 39,706 | 252 | 기술 문서 탐색 | 기존 북마크 |

Archify는 다이어그램 생성 **스킬**, Impeccable은 UI 비평 **스킬·탐지기**, Bubble Tea는 Go **라이브러리**라 설치형 사용자 도구와 다르다. [Impeccable](https://github.com/pbakaus/impeccable#live-mode)은 실제 UI 변경 시 단일 컴포넌트 비평부터 시험하고 자동 훅·소스 수정은 보류한다. MinerU는 Poppler 미리보기로 해결되지 않는 구조화 문서가 생길 때만 로컬 처리와 외부 업로드를 구분해 비교한다.
