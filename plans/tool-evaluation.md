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
| [Graphify](https://github.com/Graphify-Labs/graphify) | 코드 관계 분석 | 158,896 | 19.1k | 3,719 | 도입 후보 |
| [Headroom](https://github.com/headroomlabs-ai/headroom) | 컨텍스트 압축 | 81,781 | 7.3k | 600 | 비교 후보 |
| [Caveman](https://github.com/JuliusBrussee/caveman) | 응답 압축 | 125,744 | 15.2k | 1,951 | 후순위 |
| [CodeGraph](https://github.com/colbymchenry/codegraph) | 코드 인덱싱 | 79,921 | 7.5k | 709 | 비교 후보 |
| [Serena](https://github.com/oraios/serena) | 심볼 기반 코드 탐색 | 미확인 | 미확인 | 미확인 | 비교 후보 |
| [Orca](https://github.com/stablyai/orca) | 에이전트 관리 | 168,428 | 18.8k | 22,166 | 보류: tmux/Herdr와 역할 중복 |
| [Mole](https://github.com/tw93/Mole) | macOS 시스템 관리 | 77,653 | 5.3k | 1,861 | 검토 중 |

## Mole

- 목적: macOS 디스크 분석, 앱 제거 및 시스템 정리.
- 비교: btop, ncdu, AppCleaner 등과 기능 중복 및 대체 가능성 확인.
- 검증: 삭제 대상과 dry-run 지원, 안전성, 기존 도구 대비 실용성. 아직 도입 승인 전.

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
