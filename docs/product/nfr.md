# 공통 비기능 요구사항

상태: 초안 (2026-12-10)

앱 전체에 공통인 "얼마나 잘" 입니다. 기능 명세는 여기의 번호(`NFR-PERF-1` 등)를 그대로 가리킵니다. 한 기능에만 해당하는 비기능 요구사항은 그 기능의 명세에 적습니다. 문장은 [쓰기 규칙](../writing-rules.md)을 따릅니다.

`확인` 칸은 그 요구사항을 무엇으로 확인하는지입니다. `없음 → 할 일 (#이슈)` 은 아직 자동 확인이 없다는 뜻입니다. 테스트 클래스는 `backend/src/test/java/com/heattrip/heat_trip_backend/` 아래, Dart 테스트는 `app/test/` 아래에 있습니다.

## 응답 속도 (PERF)

부하 조건(동접 · 활동 모델 · 환경)과 재는 법은 [부하 테스트 재는 법](../quality/load-testing.md)에 있습니다. 운영 서버에는 부하를 걸지 않습니다.

| 번호 | 요구사항 | 확인 |
|---|---|---|
| NFR-PERF-1 | `[MUST]` 채팅 요청(`/api/chat/**`)의 p95 응답 시간은 500ms 안이다. | 없음 → 할 일 (k6 `thresholds`, [#870](https://github.com/sanghyunbang/pawloop/issues/870) · [#871](https://github.com/sanghyunbang/pawloop/issues/871)) |
| NFR-PERF-2 | `[MUST]` 같은 부하에서 채팅 요청의 오류율은 1% 미만이다. | 없음 → 할 일 (k6 `thresholds`, [#870](https://github.com/sanghyunbang/pawloop/issues/870)) |
| NFR-PERF-3 | `[SHOULD]` 상대가 보낸 메시지가 방 화면의 앱에 닿기까지의 전달 지연은 p95 로 (숫자 미정) 안이다. 숫자는 부하 없이 잰 값을 보고 정한다. | 없음 → 할 일 ([#890](https://github.com/sanghyunbang/pawloop/issues/890) 에서 처음 잰다) |

## 실패에 대비 (REL)

| 번호 | 요구사항 | 확인 |
|---|---|---|
| NFR-REL-1 | `[MUST]` DB 연결을 기다리는 요청(`hikaricp_connections_pending`)이 1분 넘게 0보다 크게 남지 않는다. 남으면 그 배포를 되돌린다(ADR-0011). | 없음 → 할 일 (경보 규칙, [#865](https://github.com/sanghyunbang/pawloop/issues/865)) |

## 보안과 개인정보 (SEC)

| 번호 | 요구사항 | 확인 |
|---|---|---|
| NFR-SEC-1 | `[MUST]` 공공데이터 키는 서버에만 둔다. 앱은 환경값을 `--dart-define` 으로만 받고, 환경 파일을 번들에 넣지 않는다. | `app/test/env_not_bundled_test.dart` |
| NFR-SEC-2 | `[MUST NOT]` 서버는 관광공사(KTO) 서비스 키를 로그에 남기지 않는다. | `config/KtoKeyLoggingTest` |
| NFR-SEC-3 | `[MUST]` 앱은 로그의 좌표를 소수 둘째 자리까지만 남긴다. | `app/test/core/net/log_redaction_coordinates_test.dart` |
| NFR-SEC-4 | `[MUST]` 약관에 동의하지 않은 계정의 요청은 서버가 403 으로 막는다. 게스트에게 열린 주소의 GET 만 예외다. | `security/ConsentRequiredIntegrationTest` |
| NFR-SEC-5 | `[MUST NOT]` 저장소에 공공누리 제4유형(상업적 이용금지 · 변경금지) 데이터를 두지 않는다. 이유를 적은 문서 한 곳만 그 식별자를 쓴다. | `contract/RestrictedGeoDataTest` |
| NFR-SEC-6 | `[MUST NOT]` 문서에 사람의 기계 경로(`/Users/이름` 등)를 남기지 않는다. | `docs/DocsHaveNoLocalPathsTest` |

## 요청 한도 (RATE)

| 번호 | 요구사항 | 확인 |
|---|---|---|
| NFR-RATE-1 | `[MUST]` 채팅의 요청 한도는 계정마다 따로 센다. 같은 IP 뒤의 두 계정은 서로의 한도를 쓰지 않는다. 인증이 없으면 IP 로 센다. | `security/ChatRateLimitFilterTest` |
| NFR-RATE-2 | `[MUST]` 쓰기 주소와 공개 주소는 모두 요청 한도 규칙에 들어 있다. | `security/WriteEndpointsAreRateLimitedTest` · `config/PublicPathsAreRateLimitedTest` |

## 데이터 (DATA)

| 번호 | 요구사항 | 확인 |
|---|---|---|
| NFR-DATA-1 | `[MUST]` `backend/mysql/post-start/` 의 모든 SQL 은 런북(`backend/mysql/README.md`)의 실행 커맨드와 설명 표에 있다. | `contract/MigrationRunbookIsCompleteTest` |
| NFR-DATA-2 | `[MUST]` 새 코드를 배포하기 전에, 그 코드가 요구하는 마이그레이션을 먼저 돌린다. | 사람이 확인 — `bash scripts/check-migrations.sh` |
