# 아키텍처 원칙 — 새 코드를 넣기 전에 확인할 것 (다중 인스턴스 · 외부 호출 · 경계)

> 2026-12-10 에 깃헙 이슈 [#86](https://github.com/sanghyunbang/pawloop/issues/86) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 원칙이 바뀌거나 새 항목이 생기면 이 본문을 고칩니다.
> 규약: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · 테스트 정책: [테스트 정책](../quality/testing.md) · 얕게 검증한 항목: [얕게 검증한 항목](../quality/shallow-verification.md) · 로드맵: [#20](https://github.com/sanghyunbang/pawloop/issues/20)

새 코드를 넣기 전에 여는 문서입니다. **추상적인 훈계는 안 읽히니까 안 적었습니다.** 대신 "무엇을 넣을 때 무엇을 확인하는가" 만 적고, 각 원칙마다 (a) 이 저장소에서 실제로 있었던 일, (b) 원전 링크, (c) **위반을 잡는 장치가 있는지** 를 답니다.

장치가 없으면 "지금은 사람이 봐야 합니다" 라고 그대로 적었습니다. 그게 이 문서가 필요한 이유입니다.

## 무엇이 들어 있나

| | 장 | 언제 여나 |
|:---:|:---|:---|
| 0 | 이 문서를 여는 순간들 | 아래 표의 작업을 시작할 때 |
| 1 | 원칙 1 — 인스턴스 지역 상태를 새로 만들지 않는다 | `static` 필드·`ConcurrentHashMap` 필드·세션·인메모리 캐시를 넣을 때 |
| 2 | **다중 인스턴스 준비도 표** | 위와 같음. **새 인메모리 상태를 넣으면 이 표에 줄을 추가한다** |
| 3 | 원칙 2 — 부팅 시점에 도는 것은 멱등해야 한다 | `ApplicationRunner`·`@PostConstruct`·`@EventListener(ApplicationReadyEvent)`·`@Scheduled` 를 넣을 때 |
| 4 | 원칙 3 — 밖으로 나가는 호출에 타임아웃과 상한을 건다 | `WebClient`·`http.get`·외부 SDK 를 부를 때 |
| 5 | 원칙 4 — 새 엔드포인트는 인가 규칙과 한도 표에 등록한다 | `@*Mapping` 을 하나 추가할 때 |
| 6 | 원칙 5 — 동시성 방어는 DB 제약으로 받친다 | 확인-후-쓰기·시퀀스 발급·락을 쓸 때 |
| 7 | 원칙 6 — 규칙은 코드로 지킨다 | 문서나 리뷰로 지키려는 규칙이 생겼을 때 |
| 8 | 원칙 7 — 문서는 자기 유효범위를 스스로 밝힌다 | `.md` 를 새로 쓰거나 고칠 때 |
| 9 | 원칙 8 — 손대지 않기로 한 것과 잔해를 구분한다 | 옛 코드를 만났을 때 |
| 10 | 알고 있고 지금은 안 고치는 것 (기록만) | 같은 지적이 또 나올 때 여기를 가리킨다 |
| 11 | 레퍼런스 | |

> [!NOTE]
> GitHub 이슈 본문은 제목에 앵커를 만들지 않습니다. 브라우저 검색(<kbd>Ctrl</kbd>+<kbd>F</kbd>)으로 장 번호를 찾으세요.

---

## 0. 이 문서를 여는 순간들

| 지금 하려는 것 | 볼 장 |
|:---|:---|
| `private static` 가변 필드, `ConcurrentHashMap`/`HashMap` 필드, `request.getSession()`, 인메모리 캐시를 넣는다 | **1·2** |
| `ApplicationRunner`·`@PostConstruct`·`@EventListener(ApplicationReadyEvent)`·`@Scheduled` 를 넣거나 되살린다 | **3** |
| `WebClient`·`http` 로 우리 밖을 부른다 | **4** |
| 컨트롤러에 `@*Mapping` 을 하나 더한다 | **5** |
| "이미 있는지 보고 없으면 만든다" 를 쓴다, 또는 번호를 발급한다 | **6** |
| "앞으로 이렇게 하기로 하자" 를 문서에만 적으려 한다 | **7** |
| `.md` 를 새로 쓴다 | **8** |
| 옛 코드를 만나서 지울지 말지 고민한다 | **9** |

---

## 1. 원칙 1 — 인스턴스 지역 상태를 새로 만들지 않는다

**규칙.** 요청 사이에 살아남는 상태를 인스턴스 메모리에 두려면, 두 가지를 함께 합니다.

1. **그 클래스의 javadoc 에 "인스턴스가 둘이면 무엇이 어떤 증상으로 깨지는가" 를 적는다.**
2. **§2 의 표에 줄을 추가한다.**

지금 서버는 단일 인스턴스입니다. 그래서 이것들은 **버그가 아닙니다** — ADR-0010 이 Redis 를 보류한 근거가 바로 그 전제이고, `backend/docker-compose.yml:4` 의 `container_name: heattrip-backend` 와 `:14` 의 고정 포트가 그 전제를 물리적으로 강제합니다(Compose 는 `container_name` 이 지정된 서비스를 1개 넘게 스케일하지 못합니다 — https://docs.docker.com/reference/compose-file/services/#container_name). 즉 `docker compose up --scale app=2` 는 지금 그 자리에서 거부됩니다.

**문제는 상태가 있다는 것이 아니라, 어디에 있는지 아무도 모른다는 것입니다.**

### 이 저장소에서 실제로 있었던 일

`OAuth/code/AuthCodeStore.java:27-46` 의 javadoc 이 이 원칙의 본보기입니다. 왜 인메모리인지(수명 60초·쓰기 잦고 읽기 한 번·단일 인스턴스), 수평 확장 시 무엇이 깨지는지(발급 인스턴스 ≠ 교환 인스턴스 → 정상 로그인이 401), 증상이 어떻게 보고되는지("가끔 로그인이 안 된다"), 대응이 무엇인지(스티키 세션이 아니라 공유 저장소), **그리고 Spring Security 의 기본 `HttpSessionOAuth2AuthorizationRequestRepository` 도 이미 세션에 의존한다는 것까지**(`:44-46`) 적혀 있습니다.

> [!IMPORTANT]
> 최근 감사 두 건이 "`SecurityConfig.java:112` 가 `authorizationRequestRepository` 를 안 덮은 것이 **미문서화된 최우선 critical**" 이라고 올렸습니다. 기술적 사실은 맞지만 "문서에 없다" 는 **틀렸습니다** — `AuthCodeStore.java:44-46` 에 이미 있습니다. 감사가 같은 파일 27-46행을 읽었다고 적어 놓고 마지막 문단을 놓쳤습니다.
>
> **교훈은 두 방향입니다.** ① javadoc 은 실제로 값을 했습니다. ② 그런데 **그 자리에 있어야 할 곳(`SecurityConfig`)에는 없어서** 두 사람이 연달아 놓쳤습니다. 여러 파일에 걸친 제약은 각 파일에 한 줄씩 상호참조를 답니다.

### 잡는 장치

**지금은 사람이 봐야 합니다.** `static` 가변 필드나 인메모리 맵을 막는 테스트도 린트도 없습니다. §2 의 표를 갱신하는 것만이 방어선입니다.

### 원전

- 12-Factor VI — Processes: https://12factor.net/processes ("share-nothing" 의 정의. `SessionCreationPolicy.STATELESS` 는 SecurityContext 를 세션에 안 넣는다는 뜻이지 서블릿 세션이 안 만들어진다는 뜻이 아닙니다)
- Spring Security — OAuth2 Login Advanced Configuration: https://docs.spring.io/spring-security/reference/servlet/oauth2/login/advanced.html

---

## 2. 다중 인스턴스 준비도 표

**새 인메모리 상태를 넣으면 여기에 줄을 추가합니다.** 이 표가 이 이슈의 핵심입니다.

| # | 어디 | 인스턴스 2대면 | 문서화 | 잡는 장치 |
|:---:|:---|:---|:---:|:---|
| 1 | `OAuth/code/AuthCodeStore.java:57` `codes` | 코드 발급 ≠ 교환 인스턴스 → 소셜 로그인 401 | ✅ javadoc 27-46 | 없음 |
| 2 | `config/SecurityConfig.java:112` — `authorizationRequestRepository` 미지정 → Spring Security 기본 `HttpSessionOAuth2AuthorizationRequestRepository` | **가장 먼저 깨진다.** 공급자 콜백 `/login/oauth2/code/*` 에서 `authorization_request_not_found` → `OAuth2FailureHandler` 경로 | △ `AuthCodeStore:44-46` 에만 있고 `SecurityConfig` 에는 없음 | 없음 |
| 3 | `OAuth/state/OAuthAppStateFilter.java:86` `request.getSession(true)` | 앱 state 유실 → 로그인 실패 | ❌ | 없음 |
| 4 | `security/ApiRateLimitFilter.java:34` `counters` | **한도가 인스턴스 수만큼 곱해진다.** 조용하다 — 429 가 덜 나오는 것을 알아챌 방법이 없다 | △ 클래스에는 없음. `docs/archive/backend-docs/operations/public-operation-transition/7_rate_limit.md:107` 에는 있음 | 없음 |
| 5 | `observability/alert/AlertRateLimiter.java:16` `lastSent` | 같은 에러에 슬랙 메시지가 N개 | ❌ | 없음 |
| 6 | ~~`curation/service/Cat3DictionaryService.java`~~ **2026-09-06 [도달성 표](app-backend-reachability.md) 로 지웠다** — `:38` `@PostConstruct load()` | 부팅 시점 스냅샷이고 **갱신 경로가 없다**(`load()` 재호출 지점 전수 0건). 소비자가 `ScoringService:47`·`CurationRecommendService:26` 즉 추천 랭킹 경로라, 인스턴스마다 다른 추천이 나온다 | ❌ | 없음 |
| 7 | `user/service/RefreshTokenPurgeScheduler.java:25` `@Scheduled` | N번 동시 실행. **다섯 중 가장 덜 위험하다 — 멱등이라서다**(§3) | ❌ | 없음 |
| 8 | ~~`BootstrapRunner.java`~~ **2026-09-06 [도달성 표](app-backend-reachability.md) 로 지웠다** — `:30-35` → `TraitSnapshotService` | 락 없는 read-modify-write. delete-all 후 재삽입 + `places` 전체 UPDATE. 동시 부팅 시 락 대기 타임아웃 → **기동 실패 → `restart: unless-stopped` 와 만나 재시작 루프** | ❌ | 없음 |
| 9 | ~~`tour/bootstrap/TraitBootstrap.java`~~ **2026-09-06 [도달성 표](app-backend-reachability.md) 로 지웠다** — `:38-41` | `count()>0` 확인 후 CSV 전량 INSERT. PK 가 `place_traits.place_id` 라 동시 부팅 시 **PK 충돌 → 기동 실패** | ❌ | 없음 |
| 10 | ~~`kakao/runner/KakaoLinkBackfillRunner.java`~~ **2026-09-06 [도달성 표](app-backend-reachability.md) 로 지웠다** | 켜면 외부 API 호출과 `delay-ms` 계산이 인스턴스 수만큼 배가된다. **기본 off** | ❌ | 없음 |
| 11 | `backend/prometheus/prometheus.yml:8-10` `static_configs: [app:8080]` | 여러 컨테이너가 한 시계열로 들어와 카운터 리셋으로 읽힌다 → **`rate()` 가 틀린 값을 낸다. 그래프는 계속 그려진다** | ❌ | 없음 |
| 12 | `backend/docker-compose.yml:4,14` `container_name` + 고정 포트 | **`--scale app=2` 가 그 자리에서 거부된다.** 2대로 늘리는 날 실제로 가장 먼저 걸리는 것 | ❌ | 없음 |
| 13 | nginx upstream (`.../nginx-production-template.conf:5-8`) | server 줄이 하나. 두 번째 인스턴스는 **조용히 트래픽을 한 건도 안 받는다** — 안 깨진 것처럼 보이는 게 더 나쁘다 | ❌ | 없음 |
| 14 | 로그·경보·메트릭에 **인스턴스 식별자 없음** (`application.properties:17`, `AlertOrchestrator:34-53`, `application.properties:69`) | 위 전부를 **조사 불가능**하게 만드는 승수. correlationId 는 요청 하나를 잇는 값이지 어느 인스턴스가 처리했는지를 말하지 않는다 | ❌ | 없음 |
| 15 | `config/AsyncConfig.java` `pushExecutor` 큐(1,000) — [#83](https://github.com/sanghyunbang/pawloop/issues/83) 푸시 발송 | 사건은 커밋한 인스턴스에서만 발행되므로 **같은 알림이 두 번 나가지는 않는다.** 인스턴스가 죽으면 그 큐에 남은 알림은 사라진다 — 알림은 최선 노력이고 메시지는 이미 저장돼 다음 폴링이 가져온다 | ✅ `AsyncConfig` javadoc | 없음 |

### 반대로, 다중 인스턴스에서 이미 맞는 것 — 근거와 함께

이걸 같이 적는 이유는 **없는 위험을 고치지 않게 하려는 것**입니다.

| 무엇 | 왜 맞나 |
|:---|:---|
| **Refresh 토큰 회전** | `RefreshTokenRepository.revokeIfLive`(`:41-49`)가 회전 권한을 인메모리 락이 아니라 **조건부 UPDATE 의 영향 행 수**로 정합니다. `where id=:id and revokedAt is null` 이 InnoDB 행 잠금 위에서 원자적 CAS 가 되므로 인스턴스가 몇 대든 정확히 한 요청만 1을 받습니다. 그 계약을 실제 MySQL Testcontainers 위 테스트가 이름으로 못 박아 놨습니다(`RefreshTokenRepositoryTest.revokeIfLive_returnsOneThenZero`) |
| **JWT 서명 키** | `JWTProvider` 가 `@Value("${jwt.secret}")` 로 설정에서 받고 `@PostConstruct` 에서 길이를 검증합니다. 인스턴스마다 랜덤이 아니라, A 가 서명한 AT 를 B 가 검증합니다 — 다중 인스턴스 인증 사고의 1번 원인인데 여기엔 없습니다 |
| **파일시스템** | 로컬 디스크 쓰기가 **0건**(`Files.*`·`FileOutputStream`·`createTempFile`·파일 로그 appender 전수). logback 설정 파일이 없어 로그는 stdout 만, 업로드는 S3 SDK 로 바로 갑니다 |
| **인메모리 비동기 원시요소** | `Executors`·`ScheduledExecutorService`·`new Timer`·`SseEmitter`·`DeferredResult`·`WebSocket`·`SimpMessagingTemplate`·`@Async` 전수 grep **0건**. 그래서 찾아야 할 목록이 위 표 하나로 끝납니다 **2026-09-06 부터 `@Async` 하나가 있다** — 푸시 발송([#83](https://github.com/sanghyunbang/pawloop/issues/83)), 위 표 15번. |
| **`RefreshTokenPurgeScheduler` 의 N번 실행** | 하는 일이 `deleteByExpiresAtBefore(now)` 단일 벌크 DELETE 라 두 번째 실행은 0건을 지웁니다. §3 참조 |
| **Flutter 의 single-flight** | `AuthedClient` 를 앱 코드에서 새로 만드는 곳이 없고(`lib` 안에는 생성자 선언과 `static final instance` 둘뿐), `/auth/token/refresh` 호출자도 `_performRefresh` 하나뿐입니다. 서버가 몇 대든 회전 판정은 DB 가 원자적으로 합니다 |

---

## 3. 원칙 2 — 부팅 시점에 도는 것은 멱등해야 한다

**규칙.** `ApplicationRunner`·`@PostConstruct`·`@EventListener(ApplicationReadyEvent)`·`@Scheduled` 를 넣거나 되살릴 때, 다음 문장을 참으로 만들거나 **왜 참이 아닌지를 javadoc 에 적습니다.**

> "이 코드가 같은 DB 를 향해 동시에 두 번 실행돼도 결과가 같다."

### 왜 이 문장이냐 — 같은 "N번 실행" 인데 결말이 정반대입니다

| | `RefreshTokenPurgeScheduler` | `TraitSnapshotService` / `TraitBootstrap` |
|:---|:---|:---|
| 하는 일 | `delete from refresh_token where expires_at < :now` 단일 벌크 DELETE | `deleteAllInBatch()` → `saveAll()` → `places` 전체 UPDATE / `count()>0` 확인 후 CSV 전량 INSERT |
| 두 번째 실행 | **0건을 지운다. 무해** | 락 대기 타임아웃(`innodb_lock_wait_timeout` 기본 50초) 또는 PK 충돌 |
| 결말 | 로그가 두 줄 | **ApplicationRunner 의 예외 = 컨텍스트 종료 = 프로세스 종료.** `restart: unless-stopped` 와 만나 재시작 루프 |

**"동시 실행된다" 만 적으면 다음 사람이 없는 위험을 고치려 듭니다.** 멱등하면 멱등하다고 적어야 값이 있습니다.

### 이 저장소에서 실제로 있었던 일

`config/SchedulingConfig.java` 의 javadoc 이 절반의 본보기입니다. `@EnableScheduling` 을 켜면서 **다른 `@Scheduled` 가 함께 깨어나지 않는지** 확인하고, `tour.schedules.TourFetchScheduler` 의 애너테이션이 주석 처리돼 있다는 사실까지 적었습니다. 거기까지는 좋습니다.

**빠진 축이 다중 인스턴스 동시 실행 하나입니다.** 그 자리에 "이 잡은 인스턴스마다 돈다. 다만 단일 벌크 DELETE 라 멱등이고, 남는 것은 새벽 4:30 의 잠금 경합과 로그 두 줄뿐이다" 를 적으면 이 원칙이 완성됩니다.

### 부팅 순서에 대해 알아야 할 것

톰캣은 `refreshContext()` 안에서 이미 떠 있고 `ApplicationRunner` 는 그 뒤에 돕니다. **즉 부팅 재구축이 도는 동안 포트는 이미 열려 있습니다.** 롤링 재기동에서 nginx 가 아직 준비 안 된 인스턴스로 트래픽을 보내는 원인이 이것이고, `management.endpoint.health.probes.enabled=true`(`application.properties:66`)로 readiness 프로브가 이미 떠 있는데 아무도 안 씁니다.

### 잡는 장치

**지금은 사람이 봐야 합니다.**

### 원전

- 12-Factor IX — Disposability: https://12factor.net/disposability
- MySQL `innodb_lock_wait_timeout`: https://dev.mysql.com/doc/refman/8.0/en/innodb-parameters.html#sysvar_innodb_lock_wait_timeout
- Spring Boot Graceful Shutdown: https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html

---

## 4. 원칙 3 — 밖으로 나가는 호출에 타임아웃과 상한을 건다

**규칙.** 우리 프로세스 밖으로 나가는 모든 호출에 다음 넷을 정합니다. 정하지 않는 것은 "무한" 을 고른 것입니다.

1. **타임아웃** — connect / response 둘 다
2. **재시도 횟수와 조건** — 무엇에 대해 재시도하는가(5xx? 연결 오류? 4xx 는 절대 아님)
3. **최악 소요 시간 = 타임아웃 × 시도 횟수.** 이 값이 **그 앞단의 타임아웃보다 작아야 합니다**
4. **실패했을 때 무엇을 반환하는가** — 폴백인가, 즉시 실패인가

### 이 저장소의 실제 상태 — 정책이 없는 게 아니라 두 곳만 빠졌습니다

| 어디 | 타임아웃 | 재시도 | 최악 |
|:---|:---|:---|:---|
| `config/LlmWebClientConfig.java:36-43` | ✅ connect/response/read/write 전부 | — | — |
| `curation/adapter/out/SeedEmotionClient.java:70-73` | ✅ 30초 | `Retry.backoff` | — |
| `curation/adapter/out/OpenAiRecommendationAdapter.kt:41-47` | ✅ 180초 | `Retry.backoff(2, 300ms)` | **≈ 9분.** nginx 는 `proxy_read_timeout 120s` — **역전** |
| `config/WebClientConfig.java:15-27` (KTO) | ❌ 없음 | ❌ | **무한** |
| `config/WebClientConfig.java:30-40` (Kakao) | ❌ 없음 | ❌ | **무한** |
| 앱 `explore`·`emotion_map`·`social`·`pet_places` | ✅ 8~12초 | — | — |
| 앱 **인증 갱신** (`authed_client.dart` `refreshTimeout`) | ✅ 15초 | 단일 비행 | — |
| 앱 **인증 나머지** (`auth_repository_impl.dart:221` 등) | ❌ 아직 | — | **무한** |

### 왜 3번(최악 소요 시간)이 별도 항목인가

타임아웃을 걸어도 그 값이 앞단보다 크면 아무 소용이 없습니다. 클라이언트는 120초에 504 를 받고 포기하는데 백엔드 스레드는 9분을 더 돕니다 — 사용자가 재시도하면 스레드가 곱해집니다.

### 앱에서 특히 조심할 것

Dart 의 `Future.timeout` 은 **원본 작업을 취소하지 않습니다**(https://api.dart.dev/stable/dart-async/Future/timeout.html). `AuthedClient` 의 `_refreshInFlight`(`:116`)는 진행 중 future 를 재사용하고 `whenComplete` 로만 비우므로, 완료되지 않는 future 는 **영원히 남고** 이후 401 이 전부 거기 붙습니다. **타임아웃은 호출부가 아니라 `_performRefresh` 안쪽에 걸어야 합니다.**

그리고 `AuthState` 가 `unknown` 에 머무르면 `auth_redirect.dart` 의 규칙표상 **어떤 경로든 스플래시**이고, `v2/screens/splash_screen.dart` 에는 재시도도 안내도 없습니다.

### 잡는 장치

**지금은 사람이 봐야 합니다.** 서킷 브레이커도 없습니다(`resilience4j`·`CircuitBreaker` grep 0건) — 지금 넣을 필요는 없다고 보지만, LLM 서비스를 분리하거나 외부 API 로 옮기는 시점에는 다시 판단합니다.

### 원전

- Nygard, *Release It!* — Integration Points / Slow Responses: https://pragprog.com/titles/mnee2/release-it-second-edition/
- Fowler, CircuitBreaker: https://martinfowler.com/bliki/CircuitBreaker.html
- 12-Factor IV — Backing Services: https://12factor.net/backing-services

---

## 5. 원칙 4 — 새 엔드포인트는 인가 규칙과 한도 표에 등록한다

**규칙.** `@*Mapping` 을 하나 추가하면 두 곳을 같이 봅니다.

1. **`config/SecurityConfig.java` 의 `authorizeHttpRequests`** — 이 경로가 누구에게 열려 있어야 하는가. 관리자용이면 `anyRequest().authenticated()` 로는 부족합니다
2. **`security/ApiRateLimitFilter.java:72-119` 의 `resolveRule`** — 여기에 없는 경로는 **무제한**입니다

### 이 저장소에서 실제로 있었던 일 — 두 번

**① `POST /auth/signup` 이 무제한이었습니다(고침).** 컨트롤러의 모든 매핑을 `resolveRule` 의 11개 분기와 대조했습니다. `POST /auth/login` 은 `login` 버킷 10회/분인데(`:76`), `signup` 은 어느 분기에도 안 걸려 `null` 을 반환합니다. `SecurityConfig.java:74` 에서 `permitAll` 이고 `UserService.signup` 은 BCrypt 를 돕니다 — 의도적으로 느린 함수를 비인증·무제한으로 열어 둔 상태였습니다. **지금은 `login` 버킷을 함께 씁니다**(분기를 지우면 `ApiRateLimitFilterTest.signupEndpoint_isRateLimited` 가 빨간불).

**② `role` 이 흐르기만 하고 아무것도 막지 않았습니다(부분 고침).** `User.role` 컬럼이 있고 `JWTProvider.java:89` 가 클레임에 싣고 `JWTAuthenticationFilter.java:56` 이 `SimpleGrantedAuthority` 로 심는데, 저장소 전체에 `hasRole`·`hasAuthority`·`@PreAuthorize`·`@Secured`·`@EnableMethodSecurity` 가 **0건**입니다. 부품을 다 만들고 스위치를 안 꽂았습니다. 그래서 `.requestMatchers("/api/curation/**").authenticated()` 하나에 관리자 배치 엔드포인트가 함께 걸려 있었고, **로그인한 아무나 외부 LLM 배치를 반복 호출할 수 있었습니다.** 지금은 그 앞에 `.requestMatchers("/api/curation/admin/**").hasRole("ADMIN")` 이 있습니다 — 순서를 뒤집으면 `AuthEndpointAuthorizationTest.adminBatch_withPlainUserToken_isForbidden` 이 빨간불입니다(실제로 뒤집어 확인했습니다). 다만 `ROLE_ADMIN` 을 부여하는 경로는 아직 없어 운영자가 `users.role` 을 직접 바꿔야 하고, **메서드 수준 인가(`@PreAuthorize`)는 여전히 0건**입니다 — 이 원칙은 아직 절반만 지켜집니다.

### 순서가 중요합니다

`authorizeHttpRequests` 의 matcher 는 **먼저 선언한 것이 이깁니다.** `/api/curation/admin/**` 을 `/api/curation/**` 뒤에 두면 안 걸립니다.

필터 순서도 같습니다 — [#14](https://github.com/sanghyunbang/pawloop/issues/14) 가 `ApiRateLimitFilter` 를 체인 맨 앞으로 옮긴 이유가 `SecurityConfig.java:124-140` 에 실측과 함께 적혀 있습니다. 예전에는 `OAuth2AuthorizationRequestRedirectFilter` 뒤라, 한도 2 로 소셜 진입을 6번 쳐도 **카운터에 한 건도 안 들어갔습니다.** 단위 테스트는 필터를 직접 태우므로 체인 위치를 정의상 볼 수 없습니다.

### 잡는 장치

- ✅ `ApiRateLimitFilterChainOrderIntegrationTest` — 필터 순서를 되돌리면 빨간불
- ✅ `ApiRateLimitFilterTest.refreshEndpoint_isRateLimited` 등 — 개별 분기를 지우면 빨간불
- ❌ **새 경로가 표에 없다는 것을 잡는 장치는 없습니다.** 사람이 봐야 합니다

### 원전

- OWASP API Security Top 10 (2023) — API5 Broken Function Level Authorization / API4 Unrestricted Resource Consumption: https://owasp.org/API-Security/editions/2023/en/0x11-t10/

---

## 6. 원칙 5 — 동시성 방어는 DB 제약으로 받친다. 락은 마지막 수단이다

**규칙.** 순서대로 시도합니다.

1. **DB 유니크 제약** — "이미 있으면 만들지 않는다" 는 전부 여기로
2. **조건부 UPDATE 의 영향 행 수** — "정확히 한 명만 이긴다" 는 여기로
3. **비관적 락** — 위 둘로 안 되는 것만

### 왜 이 순서인가

`RefreshTokenService.rotate`(`:139-178`)는 회전 권한을 인메모리 락이나 `@Transactional` 로 정하지 않고 `revokeIfLive` 의 **영향 행 수**로 정합니다. `where id=:id and revokedAt is null` 이 InnoDB 행 잠금 위에서 원자적 CAS 가 되므로 별도 락 테이블도 유예 창도 필요 없고, 인스턴스가 몇 대든 맞습니다.

확인-후-쓰기 경로도 전부 유니크 제약으로 받쳐져 있습니다. `backend/mysql/init/01_schema.sql` 의 실제 DDL 로 대조했습니다 — `users(provider, social_id)`, `users.email`, `bookmarks(user_id, content_id)`, `collections(user_id, name)`, `collection_items(user_id, collection_id, content_id)`, `card_reaction(card_id, user_id, reaction_type)`, `refresh_token.token_hash`, `media_objects.media_key`. 그래서 `BookmarkService.add`·`CollectionService.create`·`SocialService.toggleReaction`·`UserService.signup`·`CustomOAuth2UserService.createUser` 의 경합은 데이터 오염이 아니라 오류 하나로 끝납니다.

### 이 저장소에는 명시적 락이 아직 0건입니다

`FOR UPDATE`·`@Lock`·`LockModeType`·`@Version`·`PESSIMISTIC`·`OPTIMISTIC`·`Isolation.` 전수 grep **0건**(main·test 모두). **채팅의 `room_seq` 가 첫 도입이 됩니다.** 처음 쓰는 도구이므로 규칙을 미리 정합니다:

- 락 범위는 **한 문장**으로 한정합니다. 가능하면 `SELECT ... FOR UPDATE` 2문 대신 `UPDATE ... SET seq = LAST_INSERT_ID(seq + 1)` 1문(MySQL 이 문서화한 시퀀스 에뮬레이션 — https://dev.mysql.com/doc/refman/8.0/en/information-functions.html#function_last-insert-id)
- **락을 잡은 트랜잭션 안에서 외부 호출을 하지 않습니다.** `innodb_lock_wait_timeout` 기본 50초 때문에 느린 호출 하나가 그 방의 모든 쓰기를 최대 50초 막습니다
- **락 순서를 문서에 못 박습니다.** 두 트랜잭션이 같은 두 테이블을 다른 순서로 잠그는 순간 데드락이 가능해집니다(https://dev.mysql.com/doc/refman/8.0/en/innodb-deadlocks.html)
- 락으로 만든 결과를 **유니크 제약으로 한 번 더 받칩니다**(예: `UNIQUE (room_id, seq)`). 발급 로직이 틀렸을 때 조용한 중복 대신 즉시 오류가 납니다

### 잡는 장치

- ✅ `RefreshTokenRepositoryTest.revokeIfLive_returnsOneThenZero` — 실제 MySQL Testcontainers 위에서, 실패 메시지가 `"이 계약이 깨지면 같은 RT 로 두 세션이 동시에 발급된다"`
- ✅ `SchemaDdlDriftTest` — 엔티티와 `01_schema.sql` 을 `information_schema` 로 대조. 텍스트 비교를 피한 이유(Hibernate 가 실행마다 순서·공백을 바꿔 며칠이면 아무도 안 믿게 된다)까지 적혀 있습니다

### 원전

- MySQL — Locking Reads: https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html
- MySQL — Deadlocks in InnoDB: https://dev.mysql.com/doc/refman/8.0/en/innodb-deadlocks.html

---

## 7. 원칙 6 — 규칙은 코드로 지킨다

**규칙.** "앞으로 이렇게 하자" 가 나오면 **그것을 잡는 테스트나 스크립트를 같은 PR 에 넣습니다.** 못 넣으면 왜 못 넣는지를 적습니다.

### 이 저장소는 이미 이 습관이 있습니다

| 규칙 | 잡는 장치 |
|:---|:---|
| 엔티티 ↔ 운영 DDL 정합 | `SchemaDdlDriftTest` |
| compose ↔ 테스트 MySQL 패리티 | `MySqlComposeParityTest` |
| 필터 체인 순서 | `ApiRateLimitFilterChainOrderIntegrationTest` |
| ADR 앵커 | `DecisionLogTest` |
| 문서의 낡은 서술 — 예전 앱 `.env` · 죽은 주소 · 옛 딥링크 스킴 | `.github/scripts/check-docs-drift.sh` |
| 계약 문서만 바뀌었을 때 test 가 UP-TO-DATE 로 건너뛰는 것 | `build.gradle:138-177` 이 스펙 테스트가 읽는 파일을 Gradle 태스크 입력으로 선언 |
| 인증 커버리지 | `jacocoTestCoverageVerification`, `OAuth/**`+`user/**` 하한 0.80 ([테스트 정책](../quality/testing.md) §3) |

### 그런데 안 걸린 곳이 있습니다

- **모듈 경계.** `docs/archive/backend-docs/architecture/ModularMonolithMigrationPlan.md` 가 "한 모듈이 다른 모듈의 repository 를 직접 호출하지 않는다" 를 정했는데 강제 장치가 0건입니다(`archunit`·`modulith` 의존성 없음, `settings.gradle` 은 루트 하나). 규칙이 리뷰어의 기억력에 의존합니다.
  **채팅이 새 경계를 만드는 중입니다.** "chat 경계 밖 FK 0개" 가 코드로 지켜지지 않으면 몇 달 뒤 누군가 `chat_message` 에서 `users` 를 조인하고, 설계가 조용히 사라집니다.
- **드리프트 게이트의 범위.** `check-docs-drift.sh` 는 예전에 규칙이 앱 `.env`/flutter_dotenv **하나뿐**이었고 `backend/docs` 를 안 봤습니다. 지금은 죽은 주소 · 옛 딥링크 스킴 · README 그림까지 보고, 옛 `backend/docs` 는 보관함(`docs/archive/`)으로 옮겨 기록으로 통과시킵니다(2026-12-10).
- **커버리지 게이트의 범위.** `OAuth/**`+`user/**` 둘뿐입니다. 그 이유는 `build.gradle:196-207` 에 잘 적혀 있는데, **범위를 넓히는 계획은 그 주석에 없습니다.**

### 원전

- Fowler, Practical Test Pyramid: https://martinfowler.com/articles/practical-test-pyramid.html

> 참고: 테스트 **분포**는 건강합니다. `@Test`+`@ParameterizedTest` 약 384건 중 스프링 컨텍스트를 안 띄우는 순수 단위가 약 74%, `@SpringBootTest` 21%, `@DataJpaTest` 5%. "통합이 과다한가" 의 답은 **아니오** 입니다. 문제는 분포가 아니라 **폭**입니다 — `bookmark`·`feedback`·`social`·`kakao`·`llm`·`login`·`observability` 는 테스트 파일 0개입니다.

---

## 8. 원칙 7 — 문서는 자기 유효범위를 스스로 밝힌다

**규칙.** 새 `.md` 를 쓰면 첫 3줄 안에 둘 중 하나를 적습니다.

- **이 문서가 무엇의 정본인지**, 또는
- **정본이 어디인지**

### 이 저장소에서 실제로 있었던 일 — 잘 된 쪽과 아닌 쪽

**`docs/` 는 이 원칙을 지킵니다.** `docs/domain/schema.md:19` 는 "§1 users 와 §2 refresh_token 만 지금 DB 에 있다 — 정본은 `backend/mysql/init/01_schema.sql`" 이라고 밝히고, `app_user` 라는 이름이 왜 한 번도 존재하지 않았는지까지 각주로 남겼습니다(`:26`). 청사진 문서들도 첫 3줄 안에 "⚠️ 이 문서는 구현 청사진이다" 를 답니다.

> [!IMPORTANT]
> 최근 감사 두 건이 "`docs/03-database` 가 다른 제품을 설명한다, 지금 폐기하거나 다시 써라" 를 top5 상위로 올렸습니다. **이번 감사의 가장 큰 오판입니다.** 실행했다면 잘 관리된 문서를 지우고, 진짜 낡은 쪽은 그대로 남았을 겁니다.

**`docs/archive/backend-docs/` 에는 그 규약이 없습니다.** 그 결과가 `docs/archive/backend-docs/database/DBschema.md` 입니다 — `users.user_id INT AUTO_INCREMENT`, `travel_schedules`, `attractions`, `hashtags`, `emotions`, `traveler_types` 를 정의하는데, 정본의 `users` 는 `id BIGINT` 이고 나머지 이름은 정본 어디에도 없습니다. **정본 포인터도 유효범위 문단도 없습니다.** 저장소에서 유일하게 **라벨 없이 거짓인** 스키마 문서입니다.

### 잡는 장치

- ✅ `DocDriftTest` — `docs/domain/schema.md`·`erd.md` 의 `users`·`refresh_token` 절을 검사합니다. **검사 범위가 문서의 자기 선언과 정확히 일치합니다** — 그게 이 게이트가 제대로 설계됐다는 뜻입니다
- ❌ `backend/docs` 는 아무 게이트도 안 봅니다

---

## 9. 원칙 8 — 손대지 않기로 한 것과 잔해를 구분한다

**규칙.** 옛 코드를 만나면 셋 중 하나로 분류하고, **분류한 결과를 그 자리에 적습니다.**

| 분류 | 무엇 | 무엇을 |
|:---|:---|:---|
| **살아 있다** | 지금 트래픽이 지나간다 | 그대로 |
| **손대지 않기로 했다** | 옛 제품이지만 지우면 되살릴 수 없다 | 파일 상단에 한 줄 — "이건 감정여행 시절 것이고 M3 에서 대체된다" |
| **잔해다** | 빈 클래스, 전부 주석 처리된 파일, 아무도 import 하지 않는 클래스 | **지운다.** 빌드가 즉시 검증한다 |

### 왜 지금인가

**지금은 이 코드를 쓴 기억이 남아 있어서 판단할 수 있습니다.** 반년 뒤에는 아무도 확신하지 못해서 지우는 것 자체가 무서워지고, 결국 전부 안고 갑니다.

### 지금 잔해인 것

`login/loginController.java`(빈 클래스, 소문자 클래스명) · `tour/web/PlaceImportController.java`(빈 클래스 — 이것 때문에 `PlaceImportService.fullImportAllAreas` 에 호출자가 없습니다) · `S3/S3Service.java`(전부 주석) · `schedules/controller/JourneyController.java`(144줄 전체 주석) · `tour/domain/StringListJsonConverter.java`(아무도 import 안 함) · `tour/domain/PlaceTrait.java:13`(`@Entity @Table` 이 주석)

여기에 `JourneyController_v2.java:104` 의 `System.out.println(... + body.get(0))` 이 있습니다. 빈 리스트에 `get(0)` 이라 다이어리가 0건인 사용자에게 500 입니다. **지금 사용자에게 도달하지 않습니다** — 앱의 정식 진입은 `app_router.dart:31` `/home` = `v2/screens/main_shell.dart` 이고 그 셸의 4탭은 전부 `v2/screens/` 이라 `features/journey` 로 가는 내비게이션이 없습니다. 그래도 남겨 둘 이유가 없습니다 — 되살리는 사람이 이 함정을 밟고, 그때 원인이 **디버그 출력문**이라는 걸 아무도 예상하지 않습니다.

### 앱은 이 원칙을 지키고 있습니다

`app_router.dart:31` 이 `/home` 을 정식 진입으로 승격하고, 구 셸은 `:84-96` 에 보존하며 이유를 `:30` 에 적었습니다("구 /start 셸은 아래에 보존 — 로그인/구화면 참조용"). `docs/archive/build-2026-09/implementation-status.md` 도 "소스 오브 트루스는 `app/lib/v2/`" 와 "백엔드 반려 API ❌ 미구현" 을 정직하게 적었습니다.

### 원전

- Fowler, StranglerFigApplication: https://martinfowler.com/bliki/StranglerFigApplication.html

---

## 10. 알고 있고 지금은 안 고치는 것 — 기록만

같은 지적이 또 나오면 여기를 가리킵니다. **"봐준 것" 이 아니라 "근거를 대고 지금은 아니라고 판정한 것" 입니다.** 조건이 오면 그때 이슈를 만듭니다.

| 무엇 | 어디 | 왜 지금은 아닌가 | 언제 다시 보나 |
|:---|:---|:---|:---|
| 다중 인스턴스 지역 상태 14곳 | §2 표 | ADR-0010 이 Redis 를 보류한 근거가 단일 인스턴스이고, `docker-compose.yml:4` 의 `container_name` 이 그 전제를 물리적으로 강제합니다. 코드를 고칠 이유가 없습니다 | **인스턴스를 2대로 늘리기로 결정하는 날.** 그때 §2 표 전체를 한 번에 봅니다 |
| `ScoringService.rank` 의 `findAll()` | `curation/service/ScoringService.java:76-78` | 요청마다가 아닙니다 — `/recommend` 는 LLM 라벨을 `cat3Dict.resolveCat3Codes` 로 코드화해 `findByCat3In` 을 탑니다(`CurationRecommendService:95-97`). `findAll()` 은 **사전이 라벨을 하나도 못 풀 때** 발동합니다. **그런데 그 사전은 부팅 스냅샷이고 소스 CSV 가 `.gitignore` 대상입니다 — 즉 사전이 빈 환경이 새 환경의 기본값입니다.** 이 조건을 아는 것이 지금 할 일의 전부입니다 | `/api/curation/**` 가 앱의 정식 경로로 들어올 때 |
| `places`·`place_features` 에 JPA 엔티티가 둘씩 | `tour/domain/Place.java:25` ↔ `curation/entity/Place.java:22`, `explore/entity/PlaceFeaturesEntity.java:15` ↔ `curation/entity/PlaceFeatures.java:13` | 조용한 last-write-wins 가 실제로 일어나려면 두 경로가 같은 행을 쓰는 트래픽이 있어야 하고, 지금은 없습니다. `TourFetchScheduler` 의 `@Scheduled`·`@PostConstruct` 가 둘 다 주석이고 `PlaceImportController` 는 빈 클래스라 임포트 실행 경로가 0입니다 | **`TourFetchScheduler` 의 주석을 푸는 커밋에서 반드시.** 푸는 순간 `PlaceMapper.toEntity` 가 `seed_emotion`·`ugc_emotion`·`ugc_count` 를 NULL 로 덮습니다(할당식 ID → `em.merge()` → 매핑된 전 컬럼 쓰기) |
| `JourneyRepository_v2` 의 ID 타입 어긋남 | `schedules/repository/JourneyRepository_v2.java:16` (`@Primary`, `JpaRepository<Journey, Long>`) vs `Journey.id` 가 `Integer` | 지금 도는 이유는 Hibernate 6 가 식별자 숫자 타입을 강제 변환하기 때문(`jpaCompliance.loadById` 기본 비활성). 앱의 정식 경로 밖입니다 | JPA 준수 모드를 켜거나 `schedules/**` 를 되살릴 때 |
| `AlertOrchestrator.java:61` 의 깨진 문자 | `"- ?? ??: "` — `cat -A` 로 확인한 결과 실제 파일 바이트가 `0x3F` 이고 표시 문제가 아닙니다 | 이 폴백은 Slack(`application.properties:56` 기본 false)과 OpenAI 요약(`:61` 기본 false)이 둘 다 꺼져 있어 지금 아무 데도 안 나갑니다 | **경보를 켜는 커밋에서 함께.** 그때 4xx 필터링·`@Async`·싱크 활성 검사 순서도 같이 |
| `SensitiveDataMasker` 의 JSON 형태 미매치 | `observability/logging/SensitiveDataMasker.java:11` — SECRET 정규식이 `(token\|secret\|...)\s*[:=]` 를 요구해 `"refreshToken":"..."` 형태가 안 잡힙니다 | 쓰는 곳이 `observability/error/ErrorEventFactory.java:39-40` 하나이고 그 경로가 꺼져 있습니다 | 위와 같은 커밋. **다만 이건 대체되지 않는 보안 통제이므로 테스트 5~6건을 그때 함께** |
| `ApiRateLimitFilter`·`AlertRateLimiter` 가 `Clock` 미주입 | `ApiRateLimitFilter.java:51`, `AlertRateLimiter.java:22` | `ClockConfig` 빈이 있고 `AuthCodeStore`·`RefreshTokenService` 는 주입받는데 이 둘만 `Instant.now()` 직접 호출입니다. **다중 인스턴스 문제는 아닙니다** — 두 인스턴스의 카운터가 어차피 독립이라 시계 차이가 한도에 유의미하지 않습니다. 남는 것은 창 경계를 벽시계 없이 테스트할 수 없다는 것 하나 | 창 경계 동작("창이 넘어가면 카운터가 리셋된다")을 테스트로 고정하기로 할 때 함께 |
| Flyway·Liquibase 미도입 | `build.gradle` 에 0건. `mysql/post-start/*.sql` 을 `mysql/README.md:27-33` 의 명령으로 손으로 실행 | **문제를 알고 우회로를 만들어 놨습니다** — 04·05 는 사전점검과 사후검증을 스크립트 안에 심었고, 그 이유(`ddl-auto=validate` 가 UNIQUE 도 인덱스도 검사하지 않는다)까지 적혀 있습니다. 지금 스크립트가 멱등이라 옮기기 좋은 상태입니다 | **채팅 3테이블 + 반려 도메인이 들어오는 M2.5~M4.** 손으로 실행할 SQL 이 늘고 각각에 검증을 다시 짜야 할 때 |
| 패키지 명명 규칙 통일 / `resolveRule` if 체인 분해 / `Notifier` 인터페이스 추출 / `GlobalExceptionHandler` 위치 이동 | — | 의존 2-사이클 셋 중 둘(`config↔OAuth`·`config↔security`)은 스프링 설정 클래스의 정상적인 모양이라 이름을 통일해도 안 사라집니다. `resolveRule` 은 합치지 않은 이유가 `ApiRateLimitFilter.java:74-79` 에 적혀 있고 옳습니다. 알림 채널은 하나이고 그마저 꺼져 있습니다. **219개 파일의 import 를 흔들어 리뷰를 불가능하게 만들 이유가 지금 없습니다** | 알림 채널이 둘이 될 때(그때만 `Notifier`), 모듈 분리를 실제로 할 때 |
| S3 정적 액세스 키 | `S3/AmazonS3Config.java:32` `BasicAWSCredentials` | 값은 환경변수로 들어오고 커밋돼 있지 않아 12-Factor III 위반은 아닙니다. 운영이 Mac mini 라 IAM 인스턴스 롤을 못 씁니다 | `backend/infra/terraform/` 의 EC2 스택으로 옮기는 시점에 `DefaultCredentialsProvider` 로 |

---

## 11. 레퍼런스

### 원전

| 주제 | 링크 |
|:---|:---|
| 12-Factor App (VI Processes / IX Disposability / IV Backing Services / XI Logs) | https://12factor.net/ |
| Nygard, *Release It!* — Integration Points, Slow Responses, Steady State, Fail Fast | https://pragprog.com/titles/mnee2/release-it-second-edition/ |
| Fowler — CircuitBreaker | https://martinfowler.com/bliki/CircuitBreaker.html |
| Fowler — Evolutionary Database Design | https://martinfowler.com/articles/evodb.html |
| Fowler — StranglerFigApplication | https://martinfowler.com/bliki/StranglerFigApplication.html |
| Fowler — Practical Test Pyramid | https://martinfowler.com/articles/practical-test-pyramid.html |
| Google SRE Book — Monitoring Distributed Systems (4 Golden Signals) | https://sre.google/sre-book/monitoring-distributed-systems/ |
| Google SRE Book — Service Level Objectives | https://sre.google/sre-book/service-level-objectives/ |
| OWASP API Security Top 10 (2023) | https://owasp.org/API-Security/editions/2023/en/0x11-t10/ |
| DDD Crew — Context Mapping (ACL 이 무엇이고 무엇이 아닌지) | https://github.com/ddd-crew/context-mapping |
| DORA Metrics | https://dora.dev/guides/dora-metrics/ |

### 기술 문서

| 주제 | 링크 |
|:---|:---|
| MySQL — Locking Reads (`SELECT ... FOR UPDATE`) | https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html |
| MySQL — Deadlocks in InnoDB | https://dev.mysql.com/doc/refman/8.0/en/innodb-deadlocks.html |
| MySQL — `innodb_lock_wait_timeout` | https://dev.mysql.com/doc/refman/8.0/en/innodb-parameters.html#sysvar_innodb_lock_wait_timeout |
| MySQL — `LAST_INSERT_ID()` 시퀀스 에뮬레이션 | https://dev.mysql.com/doc/refman/8.0/en/information-functions.html#function_last-insert-id |
| Spring Security — OAuth2 Login Advanced Configuration | https://docs.spring.io/spring-security/reference/servlet/oauth2/login/advanced.html |
| Spring Boot — Graceful Shutdown | https://docs.spring.io/spring-boot/reference/web/graceful-shutdown.html |
| Docker Compose — `container_name` (스케일 불가) | https://docs.docker.com/reference/compose-file/services/#container_name |
| nginx — upstream module (`max_fails`/`fail_timeout`) | https://nginx.org/en/docs/http/ngx_http_upstream_module.html |
| Prometheus — `rate()` 와 카운터 리셋 | https://prometheus.io/docs/prometheus/latest/querying/functions/#rate |
| Dart — `Future.timeout` (원본을 취소하지 않는다) | https://api.dart.dev/stable/dart-async/Future/timeout.html |
| AWS SDK for Java v1 지원 종료 공지 | https://aws.amazon.com/blogs/developer/announcing-end-of-support-for-aws-sdk-for-java-v1-x-on-december-31-2025/ |

### 이 저장소의 결정

- **ADR-0003** RDB 중심, NoSQL 보류. "캐시(Redis)는 규모 확장 시 옵션"
- **ADR-0010** Redis 보류. 근거는 단일 인스턴스. 되돌리기 목록 소유자는 `docs/architecture/refresh-token-redis.md`
- **[#9](https://github.com/sanghyunbang/pawloop/issues/9)** `refresh_token.user_id` 에 FK 미설정 + 정리 스케줄러를 함께 만듦
- **[#14](https://github.com/sanghyunbang/pawloop/issues/14)** `ApiRateLimitFilter` 를 체인 맨 앞으로. 한도를 세는 시점에 사용자가 누구인지 모름
- **[테스트 정책](../quality/testing.md)** 테스트 정책 · **[얕게 검증한 항목](../quality/shallow-verification.md)** 얕게 검증한 항목 · **[#4](https://github.com/sanghyunbang/pawloop/issues/4)** 우선순위·라벨 규약
