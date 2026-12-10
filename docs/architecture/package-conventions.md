# 패키지 구조 규약 — 무엇을 어디에 두는가 (백엔드 패키지 · 앱 디렉터리 · 공개 표면)

> 2026-12-10 에 깃헙 이슈 [#95](https://github.com/sanghyunbang/pawloop/issues/95) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 구조 규칙이 바뀌거나 새 예외가 생기면 이 본문을 고칩니다.
> 규약: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · 아키텍처 원칙: [아키텍처 원칙](principles.md) · 테스트 정책: [테스트 정책](../quality/testing.md) · 도달성 표: [도달성 표](app-backend-reachability.md) · 작업 루틴: [작업 루틴](../quality/work-routine.md)

새 도메인을 만들거나 파일을 어디 둘지 고민할 때 여는 문서입니다. 지금까지 이 판단의 기준이 저장소에 흩어져 있었습니다 — `docs/architecture/backend-implementation-guide.md:64` 에 한 줄 있고, `backend-structure.md` 244줄은 **규칙이 아니라 현재 상태 서술**이고, `docs/archive/backend-docs/architecture/ModularMonolithMigrationPlan.md` 는 "초기에 반드시 둘 가드레일: 패키지 네이밍 규칙" 이라고 적어 놓고 그 규칙을 안 썼습니다.

**[아키텍처 원칙](principles.md) 과 같은 방식으로 씁니다.** 원칙마다 (a) 이 저장소에서 실제로 있었던 일, (b) 원전 링크, (c) **위반을 잡는 장치가 있는지**. 없으면 "지금은 사람이 봐야 합니다" 라고 그대로 적었습니다.

## 무엇이 들어 있나

| | 장 | 언제 여나 |
|:---:|:---|:---|
| 0 | 이 문서를 여는 순간들 | 아래 표의 작업을 시작할 때 |
| 1 | 원칙 1 — 최상위는 도메인, 하위는 계층 | 새 패키지를 만들 때 |
| 2 | 표준 하위 구조 5종 + 현재 준수표 | 도메인 패키지 안에 파일을 놓을 때 |
| 3 | 기술 패키지는 이 규약의 대상이 아니다 | `config`·`security`·`observability` 를 건드릴 때 |
| 4 | 원칙 2 — 공개 표면은 디렉터리 한 층으로 정의한다 | 밖에서 부를 타입을 만들 때 |
| 5 | 원칙 3 — 명명 | 패키지·클래스 이름을 지을 때 |
| 6 | 정당한 예외 — 헥사고날과 계층 없는 패키지 | "왜 얘만 다르지?" 싶을 때 |
| 7 | 앱(Flutter) 디렉터리 규약 | `app/lib` 에 파일을 더할 때 |
| 8 | 작업 시점 체크리스트 | 새 도메인 / 공개 표면 추가 |
| 9 | 잡는 장치 — 있는 것과 없는 것 | |
| 10 | 알고 있고 지금은 안 고치는 것 (기록만) | 같은 지적이 또 나올 때 |
| 11 | 레퍼런스 | |

> [!NOTE]
> GitHub 이슈 본문은 제목에 앵커를 만들지 않습니다. 브라우저 검색(<kbd>Ctrl</kbd>+<kbd>F</kbd>)으로 장 번호를 찾으세요.

---

## 0. 이 문서를 여는 순간들

| 지금 하려는 것 | 볼 장 |
|:---|:---|
| 최상위 패키지를 하나 새로 만든다 | **1 · 5** |
| 도메인 패키지 안에 파일을 놓는데 어느 하위인지 모르겠다 | **2** |
| 다른 도메인에서 부를 타입을 만든다 | **4 · 8** |
| `port/`·`adapter/` 를 쓸까 고민한다 | **6** |
| `app/lib` 에 디렉터리를 하나 더한다 | **7** |
| 같은 단순명의 클래스를 두 곳에 만든다 | **5 · 9** |
| `.md` 를 소스 트리 안에 두려고 한다 | **5** |

---

## 1. 원칙 1 — 최상위는 도메인, 하위는 계층

**규칙.** 최상위 패키지 이름은 **이 서비스가 무엇을 하는가**를 말합니다. 계층 이름(`controller`·`service`·`repository`)은 **최상위에 오지 않습니다** — 도메인 패키지 안에서만 씁니다.

지금 이 규칙은 지켜지고 있습니다. 최상위 20개가 `user`·`care`·`group`·`chat`·`bookmark`·`social`·`explore`·`curation`·`tour`·`schedules`·`feedback`·`kakao` 처럼 전부 도메인이거나 기술 관심사입니다. **이 장은 유지하기 위해 적는 것이지 고치기 위해 적는 것이 아닙니다.**

### 왜 이 방향인가

- Uncle Bob, *Screaming Architecture* — 최상위 디렉터리를 봤을 때 "회계 시스템"이 아니라 "Spring 앱"이 보이면 실패입니다. 그리고 "웹은 배달 방식이고 **세부사항**이라 구조를 지배하면 안 된다"고 못 박습니다.
- Spring Boot 공식 레퍼런스의 유일한 예시 트리도 도메인별(`customer/`)입니다.

### 예외 하나만 인정합니다 — 기술 패키지

`config`·`security`·`observability`·`llm` 은 도메인이 아닙니다. §3 을 보세요.

### 잡는 장치

**지금은 사람이 봐야 합니다.**

---

## 2. 표준 하위 구조 — 도메인 성숙도로 2단

> **2026-08-31 결정.** 5종을 편집증적으로 전부에 강제하지 않습니다. 대신 **도메인 성숙도로 두 단을 둡니다.** 무식하게 한 폴더에 다 넣는 것은 어느 단에서도 안 됩니다.

| 단 | 대상 | 하위 구조 | 왜 |
|:---|:---|:---|:---|
| **1단 — 단순 CRUD** | `bookmark` · `feedback` · `social` · `user` · `group` | `controller/ service/ repository/ entity/ dto/` (5종) | 도메인 로직이 얇습니다. 계층만 갈라도 구조가 읽힙니다. 이미 이 모양이라 옮길 것이 없습니다 |
| **2단 — 핵심 도메인** | `chat` · `care` · `curation` · `explore` | `api/ application/ domain/ infrastructure/` (4종) | 도메인 계층이 인프라에서 분리됩니다. **DDD·CQRS·모듈 분리로 그대로 이어집니다** — 나중에 뒤집지 않으려면 여기서 갈라 둬야 합니다 |

**어느 단인지는 도메인이 정하는 게 아니라 상태가 정합니다.** 1단이 자라서 서비스가 조건 분기로 뒤덮이거나, 읽기와 쓰기 모델이 갈리기 시작하면 2단으로 올립니다. **올릴 때 이슈를 하나 파고 근거를 적습니다** — 조용히 올리지 않습니다.

**2단의 각 층이 무엇인가:**

```
<domain>/
├── api/              밖에서 부르는 것. 공개 표면(§4). 인터페이스와 값 타입
├── application/      유스케이스. 트랜잭션 경계. CQRS 를 도입하면 command/ query/ 로 나뉘는 자리
├── domain/           엔티티·값객체·도메인 서비스. 프레임워크를 모릅니다
└── infrastructure/   JPA 리포지토리 구현·외부 API 클라이언트·메시징. 도메인이 정의한 포트를 구현
```

`explore` 와 `curation` 이 이미 `port/ adapter/` 로 이 방향을 반쯤 가 있습니다. 이름만 위로 맞추면 됩니다.

> **2단의 정확한 층 이름은 Spring Modulith ADR 에서 확정합니다.** 모듈 경계를 Modulith 로 강제하기로 정했고(2026-08-31), Modulith 의 공개 표면 규칙과 `api/` 가 어떻게 맞물리는지에 따라 이름이 한 번 더 조정될 수 있습니다. 그전까지 **새 도메인은 1단으로 시작합니다.**

### 1단의 다섯 층

`backend-implementation-guide.md:64` 가 이미 정한 것을 여기로 옮기고 정본으로 삼습니다.

```
<domain>/
├── controller/   @RestController. HTTP 표면
├── service/      도메인 로직. 트랜잭션 경계
├── repository/   Spring Data 인터페이스
├── entity/       JPA @Entity
└── dto/          HTTP 요청·응답 형태
```

**필요 없는 층은 만들지 않습니다.** HTTP 표면이 없는 배치 패키지에 빈 `controller/` 를 만드는 것은 규칙을 위한 규칙입니다(§6).

### 어디에 무엇을 두는가 — 헷갈리는 셋

| 종류 | 어디 | 근거 |
|:---|:---|:---|
| **HTTP 계약 형태**(`*Request`·`*Response`) | `dto/` | `openapi.yaml` 이 계약이므로 계약의 모양은 컨트롤러 옆 |
| **도메인이 돌려주는 값**(`*View`·`*Result`) | 도메인 루트 또는 `service/` 옆 | 서비스가 엔티티를 밖으로 흘리지 않기 위한 것. HTTP 를 모릅니다 |
| **매퍼**(엔티티↔DTO, View↔Response) | `mapper/` | 컨트롤러도 서비스도 아닌 변환 코드 |

**이 저장소는 이 구분을 이미 잘 하고 있습니다.** `chat/Chat*View` 9개(도메인 반환값)와 `chatweb/Chat*Response` 4개(HTTP 계약)가 갈려 있습니다. Spring 공식 문서에도 PetClinic 에도 `dto` 패키지가 없어서 이 자리는 각 팀이 정해야 하는데, 갈라 놓은 쪽이 맞습니다.

### 현재 준수표 (2026-08-31 실측 — `find` 로 패키지별 코드 파일 / 루트 평평 파일 / 하위 디렉터리 수)

| 패키지 | 코드 | 루트 | 하위 | 판정 |
|:---|---:|---:|:---|:---|
| `user` `care` `group` `social` `bookmark` `feedback` | 5~17 | **0** | 5종 | ✅ 규약대로 |
| `kakao` | 7 | 0 | client/dto/entity/repository/runner/service | ✅ 정당(§6) |
| `observability` | 13 | 0 | ai/alert/config/error/logging | ✅ 정당(§3) |
| `explore` | 28 | 0 | `web/` + port/adapter/mapper | △ `web/` 이름만 어긋남 |
| `curation` | 34 | 0 | controller/service + port/adapter/mood/seed/ugc | ✅ 정당(§6) |
| `tour` | 25 | 0 | `domain/` `web/` + support/util/bootstrap/schedules | △ 이름 + `support`/`util` 중복 |
| `schedules` | 14 | 0 | **`DTO/` `Service/`** + controller/entity/repository | ❌ 대문자(§5) |
| `chat` | 25 | **16** | entity/repository | △ 12개는 공개 표면이라 정당(§4), 4개는 정리 안 된 것 |
| `chatweb` | 12 | **12** | 없음 | ❌ 하위가 하나도 없음 |
| `S3` | 19 | **12** | media/ | ❌ 설정·포트·구현·값이 한 층 |
| `login` | 1 | 1 | 없음 | ❌ 빈 클래스 하나([아키텍처 원칙](principles.md) §9 의 잔해) |

### 패키지가 몇 개까지 커도 되나

**근거 있는 숫자는 Rule of 30 하나입니다**(Lippert & Roock, *Refactoring in Large Software Projects*): 패키지당 클래스 30개, 서브시스템당 패키지 30개. 그리고 그 규칙을 소개한 글이 직접 "모든 코드에 이걸 기계적으로 강제하는 것은 어리석다"고 적습니다.

**"패키지당 10개"는 근거가 없는 통념입니다.** 그러니 `chat` 루트 16개는 이 축으로는 문제가 아닙니다 — Spring PetClinic 의 `owner/` 가 12개 평평입니다.

### 잡는 장치

**지금은 사람이 봐야 합니다.** 다만 §9 에 만들 수 있는 형태를 적어 뒀습니다.

---

## 3. 기술 패키지는 이 규약의 대상이 아니다

**규칙.** §2 의 5종은 **리소스(도메인) 패키지**에 대한 것입니다. 다음은 대상이 아닙니다.

| 패키지 | 무엇이 들었나 | 왜 5종이 안 맞나 |
|:---|:---|:---|
| `config` | 9개 전부 `@Configuration`/`@ConfigurationProperties` | 나눌 층이 없습니다 |
| `security` | 필터 1 + 값 객체 1 | 위와 같음 |
| `observability` | 필터·AOP·알림 | 3계층 개념이 없어 관심사별(`ai`/`alert`/`error`/`logging`)이 맞습니다 |
| `llm` | 기동 시 헬스체크 1개 | — |

**대신 기술 패키지에는 다른 규칙이 붙습니다: 같은 관심사를 두 패키지로 쪼개지 않습니다.** 지금 `config/SecurityConfig`·`PublicSecurityConfig`·`*SecurityProperties` 4개와 `security/ApiRateLimitFilter`·`TrustedProxies` 2개가 갈려 있고, 그 근거가 코드에도 문서에도 없습니다. 어느 쪽으로 합칠지는 §10 에 기록만 해 뒀습니다.

---

## 4. 원칙 2 — 공개 표면은 디렉터리 한 층으로 정의한다

**규칙.** 모듈 경계를 가진 패키지는 **패키지 바로 아래의 타입만 밖에서 부를 수 있습니다.** 하위 패키지(`entity/`·`repository/`)는 내부입니다.

### 이 규칙은 우리가 지어낸 것이 아닙니다

Spring Modulith 의 advanced arrangement 가 글자 그대로 이것입니다 — 베이스 패키지가 API, 그 아래 하위 패키지는 전부 internal 이고 다른 모듈이 참조하면 안 됩니다. 우리는 Modulith 의존성을 안 들이고 손으로 같은 규칙을 만들었을 뿐입니다.

`ChatBoundaryArchitectureTest.java:580` 이 그 정의입니다.

```java
try (Stream<Path> files = Files.list(root)) {   // walk 가 아니라 list
```

그리고 `:443`·`:475` 두 검사가 "밖의 소스는 `com.heattrip.heat_trip_backend.chat.<X>` 의 `<X>` 가 이 집합에 있을 때만 쓸 수 있다"를 강제합니다. `chat.repository.ChatRoomMemberRepository` 를 부르면 `<X>` 가 `repository` 라 걸립니다. **완전수식명 우회도 막힙니다.**

### 그래서 chat 이 평평해진 것인가 — 세어 봤습니다

제가 처음에 "경계 테스트가 패키지를 뭉갰다"고 판단했는데 **틀렸습니다.** 주석을 걷어내고(`perl -0777 -pe 's{/\*.*?\*/}{}gs; s{//[^\n]*}{}g'`) chat 밖 main 소스에서 `com.heattrip.heat_trip_backend.chat.X` 를 센 결과입니다.

| 밖에서 실제로 부르는 것 (12) | 아무도 안 부르는 것 (4) |
|:---|:---|
| `ChatRoomService`(6) · `ChatRoomView`(4) · `ChatMessageView`(3) · `ChatRoomSummaryView`(2) · `ChatMessagePageView`(2) · `ChatMemberView`(2) · `ChatLimitViolationException`(2) · `ChatReadView` · `ChatMessageSender` · `ChatMessageSendResult` · `ChatJoinResult` · `ChatInviteView` | `ChatErrorCode` · `ChatLimits` · `FixedChatLimits` · `InviteCodeGenerator` |

**16개 중 12개는 진짜 공개 API 라서 위에 있는 것이 맞습니다.** 밑으로 내려도 되는 것은 4개이고, 그건 게이트 탓이 아니라 정리를 안 한 것입니다.

### 이 규칙의 비용은 하나입니다 — 그리고 그건 `chatweb` 입니다

같은 테스트의 **§B**(`:54` javadoc)는 "chat 의 main 소스 어디에도 다른 도메인 패키지 이름이 나오면 안 된다"입니다. 컨트롤러는 `OAuth.principal.CurrentUser` 가 필요해서 chat 안에 못 들어갔고, `chatweb/package-info.java` 가 "§B 에 예외를 하나 여는 대신 얇은 층을 얹었다"고 이유를 적어 놨습니다.

**그 판단 과정은 흠잡을 데가 없고 결론에도 지금은 손대지 않습니다.** 다만 대가를 정직하게 적습니다 — Modulith 기준으로 `chat` 과 `chatweb` 은 **서로 다른 모듈**이고, chat 을 떼어낼 때 옮길 디렉터리가 둘입니다. §10 에 조건과 함께 기록했습니다.

### 규칙

- 밖에서 부를 타입은 **패키지 루트에 둡니다.** 하위로 내리면 그 순간 부를 수 없습니다 — 그게 의도입니다.
- **밖에서 안 부르는 것은 루트에 두지 않습니다.** 루트에 있다는 것은 "공개하겠다"는 선언입니다.
- 공개 표면에 타입을 더할 때는 §8 체크리스트를 봅니다.

### 잡는 장치

- ✅ `ChatBoundaryArchitectureTest.outsideSources_nameOnlyThePublishedSurfaceOfChat` — 하위 패키지를 직접 부르면 빨간불
- ✅ 같은 파일의 자기검사 테스트 — 공개 표면 집합이 비거나 `entity`/`repository` 가 섞이면 빨간불
- ❌ **`chat` 말고 다른 패키지에는 이 게이트가 없습니다.** `care`·`group` 은 규약을 지키고 있지만 지키는 이유가 사람의 기억입니다

---

## 5. 원칙 3 — 명명

**규칙.** Google Java Style 5.2.1 — 패키지 이름은 **소문자와 숫자만, 밑줄 없이, 단어는 그냥 붙여 씁니다.**

| 지금 어긋난 것 | 어디 | 되어야 할 것 | 위험 |
|:---|:---|:---|:---|
| `OAuth` | 최상위 | `oauth` | import 다수 변경 |
| `S3` | 최상위 | `s3` 또는 `storage` | 14개 import |
| `schedules/DTO` | 하위 | `dto` | 낮음 |
| `schedules/Service` | 하위 | `service` | 낮음 |
| `loginController` | 클래스명 소문자 | — | **빈 클래스라 삭제가 답**([아키텍처 원칙](principles.md) §9) |
| `heat_trip_backend` | 베이스 패키지 | `heattrip` | **높음.** `@SpringBootApplication` 스캔 기준점 |

**`chatweb` 은 명명 위반이 아닙니다.** "연속된 단어는 그냥 이어 붙인다"가 정확히 이 경우입니다. `chatweb` 과 `chat.web` 의 차이는 스타일이 아니라 **경계**입니다(§4).

### 클래스 이름 — 같은 단순명을 두 곳에 만들지 않습니다

이건 취향이 아니라 실제로 조용한 사고를 냈습니다. `AuthSubjectContractSpecTest.java:70-77` 이 그 기록입니다 — 소스 스캔의 키가 basename 이던 시절 **같은 이름의 파일이 서로를 덮어써서 5개가 검사에서 조용히 사라졌습니다**(`Place`·`PlaceMapper`·`PlaceSearchCond`·`PlaceTrait`·`StringListJsonConverter`). 가드가 `hasSizeGreaterThan(50)` 이라 아무도 못 알아챘습니다.

- **다른 도메인의 같은 이름은 허용합니다** — `tour/mapper/PlaceMapper` ↔ `explore/mapper/PlaceMapper`. 패키지가 이름공간 역할을 하는 정상 동작입니다.
- **같은 도메인 안의 같은 이름은 금지합니다** — `explore/dto/PlaceSearchCond`(Lombok 클래스) ↔ `explore/dto/search/PlaceSearchCond`(record). 지금 `ExploreService.java:19`·`:204` 가 같은 파일에서 완전수식명으로 둘을 병용합니다. import 충돌을 우회한 흔적입니다.
- **같은 물리 테이블에 엔티티 둘도 금지합니다** — 이미 있는 두 건은 [아키텍처 원칙](principles.md) §10 이 조건과 함께 기록해 뒀습니다.

### `.md` 는 소스 트리에 두지 않습니다

`src/main/java` 안에 `.md` 가 8개 있습니다(`config/SpringSecurity.md`, `OAuth/docs/` 2, `OAuth/jwt/` 2, `OAuth/user/docs/` 1, `S3/S3module_Explain.md`, `tour/place_folder_explained.md`). 앱에도 `lib/docs/package_change.md`·`lib/structure__description.md` 가 있습니다.

빌드에는 무해합니다(Gradle `java` sourceSet 은 `**/*.java` 만 봅니다). 문제는 **`docs/` 와 두 벌이 되고 게이트는 `docs/` 만 본다**는 것입니다. `docs/archive/backend-docs/`·`app/docs/` 가 이미 있습니다.

### 잡는 장치

**지금은 사람이 봐야 합니다.** §9 참조.

---

## 6. 정당한 예외 — 지적하지 않기로 한 것

**없는 문제를 만들지 않기 위해 근거를 대고 적습니다.**

**① `explore`·`curation` 의 `port/`+`adapter/` 는 유지합니다.**
`explore/port/ExploreSearchPort` ← `explore/adapter/jpa/ExploreSearchJpaAdapter`, `curation/port/RecommendationPort.kt` ← `curation/adapter/out/OpenAiRecommendationAdapter.kt`. 인터페이스와 구현이 실제로 갈려 있고 구현이 갈아끼울 대상(검색 저장소, LLM 공급자)입니다. `backend-structure.md` §3.2 가 이유를 이미 적었습니다.

**포트/어댑터를 언제 쓰는가 — 기준을 여기 못 박습니다.** 다음 둘이 모두 참일 때만 씁니다.

1. 우리 프로세스 **밖**을 부른다(외부 API·LLM·다른 저장소)
2. 그 밖의 것이 **갈아끼울 후보가 실제로 있다**

하나만 참이면 `service/` + `client/` 로 충분합니다. `kakao/client/` 가 그 예입니다.

**② `kakao`·`observability`·`llm` 에 5종이 없는 것은 정상입니다.** HTTP 표면이 없는 배치·횡단 관심사·기동 헬스체크입니다.

**③ `tour/domain` 이 혼자 `entity` 가 아닌 것은 이미 문서화된 예외입니다.** `backend-structure.md` §3.1 이 알고 남긴 차이라고 적었습니다. 이름만 다르고 위험이 0입니다.

**④ `.kt` 5개가 `src/main/java` 안에 있는 것은 깨져 있지 않습니다.** Kotlin JVM 플러그인이 기본으로 `src/main/java` 를 kotlin sourceSet 에 넣습니다. `backend/build/classes/kotlin/main/.../curation/port/RecommendationPort.class` 가 실제로 생성돼 있는 것을 확인했습니다. 관례는 `src/main/kotlin` 이지만 고쳐서 얻는 게 없습니다.

**⑤ ArchUnit·Modulith 를 안 들인 판단은 옳습니다.** `ChatBoundaryArchitectureTest` javadoc `:100` 이 이유를 적었는데 마지막 것이 결정적입니다 — ArchUnit 은 바이트코드만 봐서 §C 의 쿼리 문자열도 §D 의 `01_schema.sql` 도 못 봅니다.

---

## 7. 앱(Flutter) 디렉터리 규약

**Flutter 공식 아키텍처 가이드는 폴더 구조를 규정하지 않습니다.** 공식 케이스스터디(Compass)가 쓰는 형태와 커뮤니티 표준(feature-first)을 합쳐 이렇게 정합니다.

```
lib/
├── main.dart          진입점. 하나뿐입니다
├── app/               라우터·리다이렉트·앱 셸
├── core/              진짜로 모든 feature 가 쓰는 것 (net·config·theme)
├── shared/            여러 feature 가 쓰는 위젯·유틸
└── features/<name>/   data/ · domain/ · presentation/
```

**규칙 셋.**

1. **feature 는 화면이 아니라 사용자가 끝내는 일입니다.** 화면 하나당 feature 하나로 쪼개지 않습니다.
2. **최상위 공유 폴더에는 "정말로" 공유되는 것만 둡니다.** 지금 `core/`·`shared/`·`features/common/`·`theme/` 넷이 공유 자리를 나눠 갖고 있습니다.
3. **feature 이름과 디렉터리 이름에 버전을 붙이지 않습니다.** `lib/v2/`·`features/foryou_v2/` 가 그 예입니다.

### 지금 어긋난 것 — 판정만 하고 순서는 §10

| 무엇 | 실측 |
|:---|:---|
| **`lib/v2/` 가 최상위** | dart 28개. feature 도 layer 도 아니고 **버전**입니다. 그런데 `main_shell.dart` 가 실제 진입 셸이라 지금 살아 있는 것은 이쪽입니다([도달성 표](app-backend-reachability.md)) |
| 공유 자리 4개 | `core/` · `shared/` · `features/common/` · `theme/` |
| 테마 4벌 | `core/theme/theme.dart` · `theme/app_style.dart` · `v2/theme/app_tokens.dart`+`themes.dart` · `shared/design/tokens.dart` |
| 진입점 2개 | `main.dart`(정본) · `main_v2.dart`(아무 데서도 import 안 됨) |
| 접미사 폴더 | `features/explore/` 안에 `data_detail/`·`data_search/`·`domain_detail/`·`widgets_detail/` — **27개 파일**이 제3의 축에 있습니다 |
| 소스 안의 문서 | `lib/docs/package_change.md` · `lib/structure__description.md` · `lib/features/explore/docs/` 2개 |

**앱은 백엔드와 순서가 다릅니다.** 앱의 문제는 명명이 아니라 `lib/v2/` 와 `lib/features/` 가 둘 다 살아 있는 것이고, 그건 폴더 정리가 아니라 **"레거시 셸을 어떻게 할 것인가"라는 제품 결정**입니다([도달성 표](app-backend-reachability.md)). 그걸 정하기 전에 폴더를 옮기면 옮긴 것을 다시 옮깁니다.

---

## 8. 작업 시점 체크리스트

### 새 도메인 패키지를 만들 때

- [ ] 이름이 **소문자·밑줄 없음**인가 (§5)
- [ ] 최상위 이름이 **도메인**인가, 계층 이름이 아닌가 (§1)
- [ ] `controller/service/repository/entity/dto` 중 **필요한 것만** 만들었는가. 빈 층을 만들지 않았는가 (§2)
- [ ] `port/`+`adapter/` 를 썼다면 §6 의 조건 **둘 다** 참인가
- [ ] 같은 단순명의 클래스가 다른 곳에 이미 있지 않은가 (§5)
- [ ] 같은 물리 테이블에 엔티티가 이미 있지 않은가 (§5·[아키텍처 원칙](principles.md) §10)
- [ ] `.md` 를 소스 트리에 두지 않았는가 (§5)
- [ ] 새 엔드포인트를 만들었다면 **[아키텍처 원칙](principles.md) §5** 도 함께 (인가 규칙·한도 표)

### 공개 표면에 타입을 더할 때 (`chat` 처럼 경계가 있는 패키지)

- [ ] 이 타입을 **밖에서 정말 부르는가**. 안 부르면 하위 패키지로
- [ ] 엔티티나 리포지토리를 공개하려는 것은 아닌가 — 그건 메서드를 하나 더하는 것이 답입니다
- [ ] 옮긴 뒤 **되돌려서 확인했는가** — 밖에서 그 타입을 부르는 줄을 한 줄 넣어 빨간불을 봤는가 ([작업 루틴](../quality/work-routine.md))

---

## 9. 잡는 장치 — 있는 것과 없는 것

| 규칙 | 잡는 장치 |
|:---|:---|
| chat 의 공개 표면 | ✅ `ChatBoundaryArchitectureTest:443,475` + 자기검사 |
| chat 이 밖을 안 본다 | ✅ 같은 파일 §A~§D (리플렉션·소스·쿼리 문자열·실제 DDL 적용) |
| 소스 파일이 검사에서 조용히 사라지는 것 | ✅ `AuthSubjectContractSpecTest` 가 키를 상대 경로로 바꾸고 가드를 실제 파일 수에 붙임 |
| §2 의 5종 준수 | ❌ **없습니다** |
| 대문자 패키지·밑줄 | ❌ **없습니다** |
| 같은 도메인 안 중복 단순명 | ❌ **없습니다** |
| 소스 트리 안의 `.md` | ❌ **없습니다** |
| `backend-structure.md` 의 표류 | ❌ **없습니다.** `DocDriftTest.java:60-66` 이 잠그는 문서는 `05-build/roadmap.md`·`implementation-status.md`·`03-database/schema.md`·`erd.md`·`04-api/openapi.yaml` **다섯 개뿐**입니다. 그래서 `care`·`group`·`chat`·`chatweb`·`llm` 다섯 패키지가 그 문서에 한 글자도 없는데 아무도 빨간불을 못 봤습니다 |

### 만들 수 있는 형태 — 새 의존성 없이

`AuthSubjectContractSpecTest` 가 이미 `src/main/java` 전체를 상대 경로 키로 훑습니다. 같은 패턴으로 소스 스캔 테스트 하나면 다음 넷을 잡습니다.

1. 디렉터리 이름이 `[a-z][a-z0-9]*` 인가
2. 도메인 패키지(허용 목록 밖)의 하위 디렉터리가 5종 + 허용 예외(`port`·`adapter`·`mapper`·`web`·`domain`·`support`) 안에 있는가
3. 같은 도메인 안에 같은 basename 이 둘 있는가
4. `src/main/java` 아래에 `.md` 가 있는가

**[아키텍처 원칙](principles.md) 원칙 6("규칙은 코드로 지킨다")이 요구하는 것이 이것입니다.** 다만 지금 켜면 아래 §10 항목들 때문에 즉시 빨간불이라, **예외 목록을 명시적으로 들고 시작해서 목록이 줄어드는 것으로 진척을 봅니다.**

---

## 10. 알고 있고 지금은 안 고치는 것 — 기록만

**"봐준 것"이 아니라 "근거를 대고 지금은 아니라고 판정한 것"입니다.** 같은 지적이 또 나오면 여기를 가리킵니다.

| 무엇 | 어디 | 왜 지금은 아닌가 | 언제 다시 보나 |
|:---|:---|:---|:---|
| `OAuth`→`oauth`, `S3`→`s3` | 최상위 2개 | IDE 리네임이지만 `import ...S3` 가 14곳, `OAuth` 는 더 많습니다. **M2.6 채팅이 진행 중이라 리뷰를 불가능하게 만드는 diff 를 지금 낼 이유가 없습니다.** [아키텍처 원칙](principles.md) §10 이 같은 판정을 이미 내렸습니다 | M2.6 이 닫히고 열린 PR 이 0일 때 |
| `heat_trip_backend` 베이스 패키지 | 전체 | `@SpringBootApplication` 의 컴포넌트 스캔 기준점입니다. 위험 대비 얻는 것이 이름 하나 | 하지 않는 쪽으로 기웁니다 |
| `chatweb` → `chat.web` | §4 | 되돌리려면 §B 를 좁혀야 하고, 그건 게이트 수정이라 "왜 좁혀도 안전한가"를 §A·§C·§D 로 증명해야 합니다. ADR 감입니다 | chat 을 실제로 분리하기로 결정하는 날, 또는 §B 가 다른 자리에서 또 막을 때 |
| `GlobalExceptionHandler` 가 `S3/media/error/` 밑 | `S3/media/error/GlobalExceptionHandler.java:27` | 전 애플리케이션의 4xx/5xx 본문을 정하는 클래스가 외부 서비스 패키지 3단 아래입니다. **다만 `:130` 이 "이 핸들러들은 반드시 한 클래스 안에 있어야 한다"고 실측 근거와 함께 적었습니다** — 쪼개면 advice 빈 순서로 승자가 정해져 500 이 나갑니다. **쪼개는 것과 통째로 옮기는 것은 다릅니다.** 옮기려면 `S3/media/MediaController.java:7`·`security/ApiRateLimitFilter.java:4`·`ChatErrorCodeTest` 세 곳의 import 를 함께 고칩니다 | 이슈 [#44](https://github.com/sanghyunbang/pawloop/issues/44)(`ResponseStatusException` 삼킴)를 손볼 때 함께 |
| `explore/dto/PlaceSearchCond` 둘 | `ExploreService.java:19,204` | 완전수식명 병용으로 지금 돕니다. 합치려면 어느 쪽이 정본인지 판단이 필요합니다 | `explore` 를 손대는 이슈에서 함께 |
| `explore/web`→`controller`, `tour/domain`→`entity` | §2 표 | 이름만 다르고 위험 0. 취향입니다 | 해당 패키지를 크게 손댈 때 |
| `config` ↔ `security` 분열 | §3 | 어느 쪽으로 합칠지 근거가 없습니다. 나눠 있어서 지금 깨지는 것도 없습니다 | 보안 설정을 크게 손댈 때 |
| 앱 `lib/v2` ↔ `lib/features` | §7 | **제품 결정이 먼저입니다.** 레거시 셸을 언제 어떻게 할지 정하기 전에 폴더를 옮기면 두 번 옮깁니다([도달성 표](app-backend-reachability.md)) | 레거시 셸 처리를 정하는 날 |
| 앱 `features/explore` 접미사 폴더 27개 | §7 | 위와 같은 이유. explore 는 레거시 셸에서만 도달합니다([도달성 표](app-backend-reachability.md) B) | 위와 같음 |

---

## 11. 레퍼런스

| 주제 | 링크 |
|:---|:---|
| Spring Boot — Structuring Your Code (도메인별 평평 예시) | https://docs.spring.io/spring-boot/reference/using/structuring-your-code.html |
| Spring Modulith — Fundamentals (베이스=API, 하위=internal) | https://docs.spring.io/spring-modulith/reference/fundamentals.html |
| Spring Modulith — `@NamedInterface` (하위를 추가 공개하는 공식 방법) | https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/NamedInterface.html |
| Spring PetClinic (`owner/` 12개 평평) | https://github.com/spring-projects/spring-petclinic |
| Uncle Bob — Screaming Architecture | https://blog.cleancoder.com/uncle-bob/2011/09/30/Screaming-Architecture.html |
| Simon Brown — Modular Monolith / package by component | https://simonbrown.je/modular-monolith/ |
| Google Java Style 5.2.1 — 패키지 명명 | https://google.github.io/styleguide/javaguide.html |
| Rule of 30 (패키지당 클래스 30, 서브시스템당 패키지 30) | http://swreflections.blogspot.com/2012/12/rule-of-30-when-is-method-class-or.html |
| Flutter — App Architecture Guide / Case Study | https://docs.flutter.dev/app-architecture/guide |
| Flutter 프로젝트 구조 — feature-first (feature 는 화면이 아니다) | https://codewithandrea.com/articles/flutter-project-structure/ |

### 이 저장소 안의 관련 문서

- `docs/architecture/backend-implementation-guide.md:64` — 5종 규약의 원래 한 줄
- `docs/architecture/backend-structure.md` — **현재 상태 서술**(규칙 아님). `care`·`group`·`chat`·`chatweb`·`llm` 이 빠져 있습니다
- `docs/archive/backend-docs/architecture/ModularMonolithMigrationPlan.md` — "가드레일 1번: 패키지 네이밍 규칙"
- `backend/src/test/.../chat/ChatBoundaryArchitectureTest.java` — §A~§E 와 공개 표면 정의
- `backend/src/main/.../chatweb/package-info.java` — 이 패키지가 왜 chat 밖인가
