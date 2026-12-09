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
| [RTK](https://github.com/rtk-ai/rtk) | 명령 출력 압축 | 89,259 | 8.5k | 미집계 | 도입 후보 |
| [Graphify](https://github.com/Graphify-Labs/graphify) | 코드 관계 분석 | 158,896 | 19.4k | 3,719 | 도입 후보 |
| [Headroom](https://github.com/headroomlabs-ai/headroom) | 컨텍스트 압축 | 81,781 | 7.3k | 600 | 비교 후보 |
| [Caveman](https://github.com/JuliusBrussee/caveman) | 응답 압축 | 125,744 | 15.2k | 1,951 | 후순위 |
| [CodeGraph](https://github.com/colbymchenry/codegraph) | 코드 인덱싱 | 79,921 | 7.5k | 709 | 비교 후보 |
| [Serena](https://github.com/oraios/serena) | 심볼 기반 코드 탐색 | 미확인 | 미확인 | 미확인 | 비교 후보 |
| [Orca](https://github.com/stablyai/orca) | 에이전트 관리 | 168,428 | 19.2k | 22,166 | 보류: tmux/Herdr와 역할 중복 |
| [Mole](https://github.com/tw93/Mole) | macOS 시스템 관리 | 77,653 | 5.3k | 1,861 | 도입 후보 |

## Mole

- 목적: macOS 디스크 분석, 앱 제거 및 시스템 정리.
- 비교: btop, ncdu, AppCleaner 등과 기능 중복 및 대체 가능성 확인.
- 검증: 삭제 대상과 dry-run 지원, 안전성, 기존 도구 대비 실용성. 도입 후보이며 실제 설치 전.

## RTK

- 목적: 에이전트의 CLI 출력 압축 및 토큰 절감. 기존 셸 도구를 대체하지 않는다.
- 계획: 전역 설치 후 Oh My Pi 공식 확장 연동. `rtk init --agent omp --global` 및 생성되는 확장 경로를 설치 버전에서 확인하고 chezmoi 관리 방식 결정.
- 비교: Headroom은 더 넓은 컨텍스트 압축, Caveman은 응답 압축 중심으로 역할이 다르다.
- 검증: 대표 git/rg/빌드/테스트 명령의 출력 정확성, 실패 정보 보존, 실제 토큰 절감, 미지원 명령 처리.

## Graphify

- 목적: 코드·문서·SQL 관계를 구조화하여 사람과 에이전트의 프로젝트 탐색을 개선.
- 계획: 전역 설치, 프로젝트별 선택적 그래프 생성. Pi 연동(`graphify install --platform pi`, `graphify pi guard install`)과 Git Hook(`graphify hook install`)은 버전별 지원 및 OMP 호환성 확인 후 적용.
- 비교: Serena, CodeGraph, Codebase Memory MCP, GitNexus. 정적 분석 범위, 의미 분석 비용, 갱신 방식, 질의 정확도, 로컬 실행 여부를 비교한다.
- 검증: 대표 프로젝트에서 기존 rg/LSP 탐색과 비교하고 그래프 갱신 비용, 생성물 관리 및 민감 데이터 전송 여부를 확인한다.
- 미확인: OMP 전용 호환성, 정확한 설치 경로, 자동 갱신 정책. 검증 전 전역 강제 활성화하지 않는다.

## 다음 검토

RTK와 Graphify의 비교 및 연동 검증을 진행하면서 전체 랭킹에서 분야를 가리지 않고 새로운 후보를 하나씩 추가한다. 이미 충분한 도구가 있는 분야는 성장세만으로 중복 도입하지 않는다.

## 전체 랭킹 탐색 목록 (50개)

기준: 2026-12-09T12:44:21.968Z; 월평균은 Radar와 동일하게 최소 1개월, 30.4375일/월 기준. 종합 순위는 누적 순위와 월평균 순위의 평균(동점 누적 Stars 우선). 수집 대상 전체에서 산정 후 선별한다. Infisical은 수집 외 예외 후보이며 지표 미확인. 아래는 설치 승인 목록이 아니다.

블로그에는 검토 가치가 있는 도구를 소개하고 보류 이유도 기록한다. 이미 정착된 기반 기술과 무관한 프로젝트는 생략 가능하다. 개인 설정 계획은 이 문서에 유지한다.

### AI 에이전트 및 개발 방법론

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [superpowers](https://github.com/obra/superpowers) | 6 | 335,264 | 23,971 | 개발 방법론 | 미검토 |
| [ECC](https://github.com/affaan-m/ECC) | 5 | 319,880 | 29,912 | 에이전트 최적화 | 미검토 |
| [ponytail](https://github.com/DietrichGebert/ponytail) | 8 | 207,613 | 35,011 | 코드 간소화 | 미검토 |
| [spec-kit](https://github.com/github/spec-kit) | 24 | 154,704 | 9,922 | 명세 기반 개발 | 미검토 |
| [OpenSpec](https://github.com/Fission-AI/OpenSpec) | 144 | 76,750 | 4,757 | 명세 기반 개발 | 미검토 |
| [pi](https://github.com/earendil-works/pi) | 36 | 126,375 | 7,899 | 에이전트 프레임워크 | 미검토 |
| [orca](https://github.com/stablyai/orca) | 13 | 168,428 | 19,173 | 에이전트 관리 | 보류 |
| [openclaw](https://github.com/openclaw/openclaw) | 2 | 395,912 | 31,703 | 개인 AI | 미검토 |

### AI 컨텍스트 및 코드 분석

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [graphify](https://github.com/Graphify-Labs/graphify) | 14 | 158,896 | 19,356 | 코드 지식 그래프 | 도입 후보 |
| [rtk](https://github.com/rtk-ai/rtk) | 82 | 89,259 | 8,468 | CLI 출력 압축 | 도입 후보 |
| [headroom](https://github.com/headroomlabs-ai/headroom) | 101 | 81,781 | 7,415 | 컨텍스트 압축 | 비교 후보 |
| [codegraph](https://github.com/colbymchenry/codegraph) | 105 | 79,921 | 7,494 | 코드 인덱싱 | 비교 후보 |
| [codebase-memory-mcp](https://github.com/DeusData/codebase-memory-mcp) | 275 | 49,847 | 5,275 | 코드 관계 저장 | 미검토 |
| [GitNexus](https://github.com/abhigyanpatwari/GitNexus) | 328 | 49,114 | 3,029 | 코드 관계 분석 | 미검토 |
| [context7](https://github.com/upstash/context7) | 206 | 66,161 | 3,235 | 기술 문서 조회 | 추천·검증 전 |
| [open-code-review](https://github.com/alibaba/open-code-review) | 188 | 59,036 | 8,747 | 코드 리뷰 | 미검토 |

### 웹 자동화 및 정보 수집

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [firecrawl](https://github.com/firecrawl/firecrawl) | 21 | 218,539 | 6,874 | 웹 추출 | 미검토 |
| [agent-browser](https://github.com/vercel-labs/agent-browser) | 230 | 55,947 | 5,125 | 브라우저 조작 | 추천·검증 전 |
| [chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp) | 208 | 62,612 | 4,197 | 브라우저 디버깅 | 미검토 |
| [last30days-skill](https://github.com/mvanhorn/last30days-skill) | 97 | 82,627 | 7,867 | 트렌드 조사 | 미검토 |
| [crawl4ai](https://github.com/unclecode/crawl4ai) | 146 | 88,680 | 2,859 | 웹 크롤링 | 미검토 |
| [changedetection.io](https://github.com/dgtlmoon/changedetection.io) | 840 | 36,301 | 516 | 웹 변경 감지 | 미검토 |
| [searxng](https://github.com/searxng/searxng) | 717 | 40,356 | 594 | 통합 검색 | 미검토 |

### 시스템 및 개발 환경

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [Mole](https://github.com/tw93/Mole) | 133 | 77,653 | 5,344 | 시스템 유지관리 | 도입 후보 |
| [herdr](https://github.com/herdrdev/herdr) | 224 | 54,945 | 6,513 | 에이전트 작업 환경 | 기존 실험 |
| [omarchy](https://github.com/omacom/omarchy) | 344 | 48,343 | 2,645 | 통합 Linux 환경 | 설계 참고 |
| [mise](https://github.com/jdx/mise) | 742 | 36,902 | 786 | 도구 버전 관리 | 미검토 |
| [Pake](https://github.com/tw93/Pake) | 307 | 64,347 | 1,291 | 웹 앱 패키징 | 보류 |
| [zx](https://github.com/google/zx) | 575 | 45,892 | 683 | 스크립팅 | 미검토 |

### 인프라 및 보안

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [container](https://github.com/apple/container) | 301 | 52,276 | 2,853 | 컨테이너 실행 | 관찰 |
| [coolify](https://github.com/coollabsio/coolify) | 320 | 68,102 | 967 | 배포 플랫폼 | 미검토 |
| [uptime-kuma](https://github.com/louislam/uptime-kuma) | 180 | 95,369 | 1,462 | 가용성 감시 | 미검토 |
| [dive](https://github.com/wagoodman/dive) | 541 | 54,800 | 533 | 이미지 분석 | 미검토 |
| [sniffnet](https://github.com/GyulyVGC/sniffnet) | 562 | 43,773 | 837 | 네트워크 분석 | 미검토 |
| [trivy](https://github.com/aquasecurity/trivy) | 805 | 40,113 | 436 | 취약점 검사 | 미검토 |
| [infisical](https://github.com/Infisical/infisical) | — | 미확인 | 미확인 | 비밀정보 관리 | 개인 보류 |
| [n8n](https://github.com/n8n-io/n8n) | 79 | 213,614 | 2,384 | 워크플로 자동화 | 미검토 |

### 데이터베이스 및 API

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [drawdb](https://github.com/drawdb-io/drawdb) | 598 | 40,503 | 993 | ERD | 웹 활용 |
| [duckdb](https://github.com/duckdb/duckdb) | 749 | 43,901 | 433 | 임베디드 분석 DB | 미검토 |
| [ClickHouse](https://github.com/ClickHouse/ClickHouse) | 657 | 51,487 | 408 | 분석 DB | 미검토 |
| [bruno](https://github.com/usebruno/bruno) | 446 | 48,803 | 969 | API 테스트 | 미검토 |
| [hoppscotch](https://github.com/hoppscotch/hoppscotch) | 284 | 81,074 | 925 | API 테스트 | 미검토 |
| [appsmith](https://github.com/appsmithorg/appsmith) | 729 | 41,355 | 535 | 내부 업무 도구 | 미검토 |
| [streamlit](https://github.com/streamlit/streamlit) | 640 | 46,708 | 534 | 데이터 앱 | 미검토 |

### 문서·UI·시각화

| 도구 | 종합 순위 | 누적 Stars | 월평균 Stars | 역할 | 상태 |
|---|---:|---:|---:|---|---|
| [archify](https://github.com/tt-a1i/archify) | 37 | 106,596 | 13,615 | 아키텍처 시각화 | 미검토 |
| [impeccable](https://github.com/pbakaus/impeccable) | 32 | 124,359 | 9,744 | UI 디자인 | 미검토 |
| [MinerU](https://github.com/opendatalab/MinerU) | 158 | 84,933 | 2,549 | 문서 추출 | 미검토 |
| [Recordly](https://github.com/webadderallorg/Recordly) | 473 | 38,243 | 4,287 | 시연 영상 | 필요시 활용 |
| [bubbletea](https://github.com/charmbracelet/bubbletea) | 628 | 46,111 | 556 | Go TUI | 미검토 |
| [devdocs](https://github.com/freeCodeCamp/devdocs) | 926 | 39,706 | 252 | 기술 문서 탐색 | 북마크 |
