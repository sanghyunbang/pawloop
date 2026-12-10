# Spring Modulith — 우리 저장소 적용편

> 2026-12-10 에 깃헙 이슈 [#98](https://github.com/sanghyunbang/pawloop/issues/98) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 앞의 개념편에서 `@ApplicationModule`, `@NamedInterface`, `verify()` 가 무엇인지를 봤습니다. 여기서는 **그걸 오늘 우리 `backend/` 에 켜면 정확히 무슨 일이 벌어지는가** 를 씁니다.
>
> 이 글의 숫자는 전부 `backend/src/main/java/com/heattrip/heat_trip_backend` 아래 파일 280개(`.java` 275 + `.kt` 5 + 메인 패키지 직속 2)를 실제로 읽어 센 값입니다. **코드는 한 줄도 고치지 않았습니다.** 그리고 `verify()` 를 **실제로 돌려 보지는 않았습니다** — 의존성을 추가해야 하는 일이라 이번 범위 밖으로 뒀습니다. 그래서 아래 숫자는 "소스에서 계산한 그래프 사실" 이지 "Modulith 가 인쇄한 위반 메시지 수" 가 아닙니다. 그 구분을 계속 지키면서 쓰겠습니다.

---

## 0. 이 글을 읽기 전에 — 규칙 두 줄만 다시 짚습니다

개념편을 안 읽고 여기부터 보는 사람을 위해, 이 글 전체가 기대는 규칙 두 줄만 다시 적습니다. 이것만 알면 아래 숫자가 전부 읽힙니다.

공식 문서 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)) 의 정의입니다.

> "The application's *main package* is the one that the main application class resides in. That is the class, that is annotated with `@SpringBootApplication` … **By default, each direct sub-package of the main package is considered an *application module package*.**"

> "In such an arrangement, the `order` package is considered an **API package**. Code from other application modules is allowed to refer to types within that. `order.internal`, just as **any other sub-package** of the application module base package, is considered an ***internal*** one. **Code within those must not be referred to from other modules.**"

우리 저장소로 번역하면 이렇습니다.

- `@SpringBootApplication` 은 `com.heattrip.heat_trip_backend.HeatTripBackendApplication` 에 있습니다. 그러니 메인 패키지는 `com.heattrip.heat_trip_backend` 입니다.
- 그 **바로 아래 20개 폴더가 자동으로 모듈 20개**가 됩니다. 애노테이션을 하나도 안 붙여도 그렇습니다.

| | 다른 모듈이 부를 수 있나 |
|---|---|
| 모듈 패키지 **바로 아래**의 `public` 타입 | 된다 (= 공개 표면, API 패키지) |
| 모듈의 **하위 패키지** 안에 있는 모든 것 | 안 된다 (= internal) |

`chat.ChatRoomService` 는 `chat` 바로 아래이므로 공개 표면입니다. `user.entity.User` 는 `entity` 라는 하위 패키지에 있으므로 internal 입니다. **이 두 줄이 이 글의 모든 숫자를 만듭니다.**

---

## 1. 우리 저장소의 지금 모습 — 패키지 20개, 의존 실측

### 1.1 최상위 패키지 20개

`ls` 해서 그대로 옮깁니다.

```
OAuth  S3  bookmark  care  chat  chatweb  config  curation  explore  feedback
group  kakao  llm  login  observability  schedules  security  social  tour  user
```

그리고 메인 패키지 직속에 `.java` 두 개가 더 있습니다 — `HeatTripBackendApplication.java`, `BootstrapRunner.java`. 이 둘은 **어느 모듈에도 속하지 않는 자리**에 있습니다. 2장에서 다시 나옵니다.

패키지별 모양을 재 봤습니다. **여기서 이미 답이 반쯤 나옵니다.**

| 모듈 | 루트 타입 수 | 하위 패키지 수 | 전체 파일 |
|---|---|---|---|
| **OAuth** | **0** | 9 | 18 |
| **user** | **0** | 5 | 16 |
| **tour** | **0** | 10 | 25 |
| **curation** | **0** | 11 | 34 (java 29 + kt 5) |
| **group** | **0** | 5 | 7 |
| **observability** | **0** | 5 | 13 |
| **schedules** | **0** | 5 | 14 |
| bookmark / care / explore / feedback / kakao / social | **0** | — | — |
| **chat** | **16** | 2 (`entity`, `repository`) | 25 |
| **chatweb** | **12** | 0 | 12 |
| **S3** | **12** | 3 | 19 |
| **config** | **9** | 0 | 9 |
| **security** | **2** | 0 | 2 |
| llm / login | 1 | 0 | 1 |

**20개 중 13개는 공개 표면이 비어 있습니다.** 모듈 패키지 바로 아래에 `.java` 가 한 개도 없다는 뜻입니다. 그런 모듈은 Modulith 관점에서 **"밖에 내주기로 한 것이 아무것도 없는 모듈"** 입니다. 그런데 실제로는 밖에서 부릅니다. 그 어긋남이 곧 2장의 위반 건수입니다.

곁다리로 하나 — `login/loginController.java` 는 클래스 본문이 비어 있습니다. 파일 하나짜리 빈 껍데기입니다. `llm` 도 파일 하나(`RecommenderHealthChecker.java`)입니다. 둘 다 아무도 안 부르고 아무것도 안 부릅니다.

### 1.2 의존 행렬 — `총참조(그중 Modulith 위반)`

세는 방법을 먼저 밝힙니다.

- 20개 패키지 아래 `.java` / `.kt` 전부를 읽었습니다.
- **주석을 상태 기계로 제거**했습니다(`/* */`, `//`, 그리고 문자열 리터럴 안의 `//` 를 주석으로 오인하지 않도록 `"…"`/`'…'` 상태를 따로 뒀습니다).
- `import com.heattrip.heat_trip_backend.…` 와, import 를 지운 본문에 남은 완전수식명을 둘 다 셌습니다.
- 셈의 단위는 **(소스 파일, 대상 타입) 쌍**입니다. 같은 파일이 같은 타입을 여러 번 가리키면 1로 셉니다.
- 자기 패키지 안의 참조는 제외했습니다.

가로가 **부르는 쪽**, 세로가 **불리는 쪽**입니다. 빈 칸은 0. `llm`·`login` 은 행·열 모두 비어 있어 뺐습니다.

| ↓불림 \ 부름→ | OAuth | S3 | bookmark | care | chatweb | config | curation | explore | feedback | group | kakao | schedules | security | social | tour | user | *(메인pkg)* | **합** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **OAuth** | | 2(2) | 2(2) | 1(1) | 2(2) | 6(6) | | | 1(1) | 1(1) | | 2(2) | | 1(1) | | 7(7) | | **25(25)** |
| **S3** | | | | | | | | | | | | 3(2) | 1(1) | | | | | **4(3)** |
| **chat** | | 1(0) | | 2(0) | 19(0) | | | | | 3(0) | | | | | | | | **25(0)** |
| **config** | 3(0) | | | | | | | | | | | | 1(0) | | | | | **4(0)** |
| **curation** | | | | | | | | | | | | | | | 6(6) | | | **6(6)** |
| **group** | | | | 5(5) | | | | | | | | | | | | | | **5(5)** |
| **observability** | | 2(2) | | | | | | | | | | | 1(1) | | | | | **3(3)** |
| **schedules** | | | | | | | 2(2) | | | | | | | | | | | **2(2)** |
| **security** | | | | | | 1(0) | | | | | | | | | | | | **1(0)** |
| **tour** | | | 2(2) | | | | | 4(4) | | | 2(2) | | | | | | 2(2) | **10(10)** |
| **user** | 10(10) | 1(1) | 10(10) | 5(5) | 4(4) | | | | 3(3) | 3(3) | | 13(13) | | 1(1) | | | | **50(50)** |
| **합(나감)** | 13(10) | 6(5) | 14(14) | 13(11) | 25(6) | 7(6) | 2(2) | 4(4) | 4(4) | 7(4) | 2(2) | 18(17) | 3(2) | 2(2) | 6(6) | 7(7) | 2(2) | **135(104)** |

**모듈 간 타입 참조 총 135건 중 104건(77%)이 Modulith 기준 위반입니다.**

몇 가지를 표에서 바로 읽을 수 있습니다.

- **아무것도 내보내지 않는 모듈 9개** (행이 빔): `bookmark`, `care`, `chatweb`, `explore`, `feedback`, `kakao`, `llm`, `login`, `social`. 이것들은 잎(leaf)입니다.
- **아무것도 안 부르는 모듈 4개** (열이 빔): `chat`, `llm`, `login`, `observability`.
- **`chat` 열이 통째로 비어 있습니다.** 나가는 화살표가 0개입니다. 20개 중 유일하게 다른 도메인을 하나도 모르는 도메인입니다. 이건 `ChatBoundaryArchitectureTest` §B 가 지켜 낸 결과입니다.
- **`chat` 행 25건 중 위반이 0건입니다.** 밖에서 25번 불리는데 전부 루트 타입입니다. 5장에서 자세히 봅니다.

### 1.3 순환 의존 — 있습니다. 5개 모듈이 한 덩어리입니다

2-순환(A→B 이면서 B→A) 셋을 파일:줄로 찾았습니다.

| 순환 | 근거 |
|---|---|
| `OAuth` ↔ `user` | `OAuth/code/OAuthCodeExchangeService.java:5-9`, `OAuth/principal/CurrentUserArgumentResolver.java:11-12`, `OAuth/service/CustomOAuth2UserService.java:25-26` ↔ `user/controller/AuthController.java:3,9,10`, `user/service/RefreshTokenService.java:3-4`, `user/service/UserService.java:11-12` |
| `OAuth` ↔ `config` | `OAuth/code/AuthCodeStore.java:3`, `OAuth/handler/OAuth2FailureHandler.java:15`, `OAuth/handler/OAuth2SuccessHandler.java:13` ↔ `config/SecurityConfig.java:25-30` |
| `config` ↔ `security` | `config/SecurityConfig.java:31` ↔ `security/ApiRateLimitFilter.java:5` |

그런데 강결합 성분(서로 오갈 수 있는 최대 집합)을 계산하면 실제로는 더 나쁩니다.

> **강결합 성분: `{OAuth, S3, config, security, user}` — 5개 모듈이 한 덩어리.**

기본 순환(같은 노드를 두 번 안 밟는 순환)은 정확히 **5개**입니다.

```
OAuth → config → OAuth
OAuth → user   → OAuth
config → security → config
OAuth → config → security → S3 → OAuth
OAuth → config → security → S3 → user → OAuth
```

```mermaid
graph LR
    subgraph SCC["강결합 성분 — 이 5개는 서로 얽혀 있습니다"]
        OAuth
        config
        security
        S3
        user
    end
    OAuth -->|"3"| config
    config -->|"6"| OAuth
    OAuth -->|"10"| user
    user -->|"7"| OAuth
    config -->|"1"| security
    security -->|"1"| config
    security -->|"1"| S3
    S3 -->|"2"| OAuth
    S3 -->|"1"| user

    chatweb --> chat
    chatweb --> OAuth
    chatweb --> user
    tour --> curation
    curation --> schedules
    schedules --> user
    schedules --> OAuth
    schedules --> S3
    bookmark --> user
    bookmark --> tour
    bookmark --> OAuth
    care --> user
    care --> group
    care --> chat
    care --> OAuth
    explore --> tour
    kakao --> tour
    feedback --> user
    feedback --> OAuth
    group --> user
    group --> chat
    group --> OAuth
    social --> user
    social --> OAuth
    S3 --> chat
    S3 --> observability
    security --> observability

    style OAuth fill:#ffd6d6,stroke:#c00,stroke-width:3px
    style config fill:#ffd6d6,stroke:#c00,stroke-width:3px
    style security fill:#ffd6d6,stroke:#c00,stroke-width:3px
    style S3 fill:#ffd6d6,stroke:#c00,stroke-width:3px
    style user fill:#ffd6d6,stroke:#c00,stroke-width:3px
    style chat fill:#d6ffd6,stroke:#080
```

빨간 덩어리 하나와 초록 `chat` 하나. 이 그림이 지금 우리 백엔드의 구조를 한 장으로 요약합니다.

### 1.4 조사 중 서로 어긋난 숫자 하나 — `curation ↔ tour`

정직하게 남깁니다. 이번 조사에서 순환 개수가 **두 가지로 나왔습니다.**

- 주석을 제거하고 센 쪽: 강결합 성분 **1개** (`{OAuth, S3, config, security, user}`)
- 주석을 제거하지 않고 정규식으로 센 쪽: 강결합 성분 **2개** (위의 것 + `{curation, tour}`)

어느 쪽이 맞는지 직접 확인했습니다.

```
curation/entity/EmotionWeightMapJsonConverter.java:16:
 * <p>{@link com.heattrip.heat_trip_backend.tour.domain.StringListJsonConverter}의 패턴을 따른다.
```

`curation → tour` 참조는 **javadoc 주석 안의 `{@link}` 하나가 전부**입니다. 실제 코드 참조가 아닙니다. 그러니 `curation ↔ tour` 순환은 **없습니다.** 강결합 성분은 1개가 맞습니다.

이 사소한 사건이 중요한 이유가 있습니다. **Modulith 는 바이트코드를 봅니다.** javadoc 의 `{@link}` 는 바이트코드에 남지 않으므로 Modulith 도 이 참조를 안 봅니다. 반대로 우리 `ChatBoundaryArchitectureTest` §B 는 **소스 텍스트**를 보므로 이런 것도 잡습니다. 같은 코드를 두 도구가 다르게 판정하는 실제 사례가 우리 저장소에 이미 있다는 뜻입니다. 6장에서 다시 씁니다.

### 1.5 이 숫자가 왜 "하한" 인가

두 가지 이유로 **실제 Modulith 숫자는 이보다 크거나 같습니다.**

1. **와일드카드 import.** `import …user.entity.*;` 를 저는 1건으로 셌지만 ArchUnit 은 실제로 쓰인 타입마다 셉니다. 도메인을 넘는 와일드카드가 6건 있습니다 — `schedules/controller/ScheduleController.java`, `schedules/repository/JourneyRepository.java`, `schedules/repository/ScheduleRepository.java`, `schedules/Service/ScheduleService.java`(×2). 전부 `schedules → user` 입니다.
2. **Modulith 는 바이트코드를 봅니다.** 필드 타입, 메서드 반환형, 제네릭 인자, 애노테이션 값, 예외 선언까지 전부 의존으로 셉니다. 소스에 import 로 드러나지 않는 경로가 더 있을 수 있습니다. 저는 소스만 읽었으므로 그건 확인 못 했습니다.

---

## 2. 지금 `verify()` 를 켜면 무엇이 빨간불인가

### 2.1 예측: 위반 104건 + 순환 1덩어리(기본 순환 5개)

`verify()` 는 첫 위반에서 멈추지 않고 `Violations` 에 모아 한 번에 던집니다. 그래서 리포트 한 장에 저 목록이 통째로 나옵니다.

다시 못 박습니다 — **저는 실행하지 않았습니다.** 104 와 5 는 그래프에서 나오는 사실이고, Modulith 가 그것을 몇 줄의 메시지로 인쇄하는지는 별개입니다.

### 2.2 대표 사례 — 부르는 쪽 순위

| 순위 | 모듈 | 위반 건수 | 어디로 |
|---|---|---|---|
| 1 | `schedules` | **17** | user.entity 8, user.repository 3, OAuth.principal 2, S3.media 2, … |
| 2 | `bookmark` | **14** | user.entity 10, tour.domain 2, OAuth.principal 2 |
| 3 | `care` | **11** | user.entity 5, group.entity 3, group.repository/service 2, OAuth.principal 1 |
| 4 | `OAuth` | **10** | user.entity 3, user.repository 4, user.dto 2, user.service 1 |
| 5 | `user` | **7** | OAuth.principal 3, OAuth.jwt 2, OAuth.code 1, OAuth.state 1 |
| 6 | `chatweb` / `config` / `tour` | **6** 씩 | 6장 / OAuth.handler·jwt·service·state / curation.entity·repository |
| 8 | `S3` | **5** | OAuth.principal 2, observability.logging 2, user.entity 1 |
| 9 | `explore` / `feedback` / `group` | **4** 씩 | tour.domain / user.* / user.*·OAuth |
| 12 | `curation`·`kakao`·`security`·`social` | **2** 씩 | |
| — | *(메인 패키지 `BootstrapRunner.java`)* | **2** | tour.repository, tour.service |

### 2.3 대표 사례 — 불리는 쪽 순위

| 순위 | 대상 패키지 | 건수 |
|---|---|---|
| 1 | **`user.entity`** | **38** |
| 2 | **`OAuth.principal`** | **15** |
| 3 | `user.repository` | 9 |
| 4 | `tour.domain` | 7 |
| 5 | `OAuth.jwt` / `curation.entity` | 4 |
| 7 | `group.entity` / `observability.logging` | 3 |
| 9 | `user.dto`, `tour.repository`, `OAuth.handler`, `OAuth.state`, `S3.media`, `curation.repository` | 2 |
| 15 | `user.service`, `tour.service`, `group.service`, `group.repository`, `OAuth.service`, `OAuth.code`, `schedules.entity`, `schedules.repository`, `S3.media.error` | 1 |

**한 문장으로 줄이면 이렇습니다. `user.entity.User` 와 `OAuth.principal.CurrentUser` 두 타입이 전체 위반의 절반(53/104)을 만듭니다.** 이 둘은 사실상 이 애플리케이션의 공용 어휘인데, 위치가 하위 패키지라서 Modulith 기준으로는 전부 불법입니다.

이게 중요한 이유는 **"104건" 이 104개의 서로 다른 문제가 아니라는 것**입니다. 두 타입의 위치 문제 하나와, 나머지 51건입니다. 그래서 10장의 판단이 갈립니다.

### 2.4 확인 못 한 것 하나 — 메인 패키지 직속 2건

`BootstrapRunner.java` 가 `tour.repository` 와 `tour.service` 를 부릅니다. 이 파일은 `com.heattrip.heat_trip_backend` 바로 아래, 즉 어느 모듈에도 속하지 않는 자리에 있습니다. **문서에서 "메인 패키지 직속 타입이 검사 대상인가" 를 명시한 문장을 찾지 못했습니다.** 위 104건에 포함해 뒀지만 실제로는 102건일 수 있습니다.

### 2.5 순환은 위반 건수보다 훨씬 어렵습니다

내부 접근 위반 104건은 `@ApplicationModule(type = Type.OPEN)` 한 줄씩으로 **전부 끌 수 있습니다.** 그런데 **순환은 OPEN 으로 안 꺼집니다.** 문서의 OPEN 설명에 순환 면제가 없습니다.

문서가 OPEN 에 대해 적은 것은 이 둘입니다 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)).

> "Access to application module internal types from other modules is **generally allowed**."
> "All types, also ones residing in sub-packages of the application module base package are added to the unnamed named interface, unless explicitly assigned to a named interface."

내부 접근 얘기뿐입니다. 그리고 문서가 이 기능의 용도를 명시합니다 — **"targets legacy codebases gradually adopting modular structures"**.

즉 순환을 없애려면 **코드를 실제로 옮겨야 합니다.** `config/SecurityConfig.java` 가 `OAuth.jwt.JWTAuthenticationFilter` 를 알고, `OAuth` 가 다시 `config` 를 아는 구조를 풀어야 합니다. 이건 설정 한 줄로 되는 일이 아닙니다.

### 2.6 `OAuth`·`S3` 처럼 대문자로 시작하는 패키지 이름은 문제인가 — 아니라고 봅니다

확인한 근거 셋입니다.

- 모듈 식별자에 대한 **유일하게 문서화된 제약**은 `@ApplicationModule#id` javadoc 한 문장입니다: *"The identifier of the module. **Must not contain a double colon (`::`)**."* ([javadoc](https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/ApplicationModule.html)) 대소문자 얘기는 없습니다.
- 모듈 이름은 패키지의 마지막 이름 조각에서 옵니다. `OAuth`·`S3` 는 자바 패키지 이름 관례를 어길 뿐 문법적으로 합법이고, ArchUnit 은 패키지 이름을 문자열로 읽습니다.
- 따라서 모듈 이름은 그냥 `"OAuth"`, `"S3"` 가 됩니다. `allowedDependencies = "OAuth"` 처럼 대소문자를 그대로 적으면 됩니다. 바꾸고 싶으면 `@ApplicationModule(id = "oauth")` 가 있습니다.

**다만 사람이 헷갈릴 자리는 하나 있습니다.** `OAuth` 안에 `OAuth/user/` 라는 하위 패키지가 있습니다. 도구는 이걸 `OAuth` 모듈의 internal 패키지로 정확히 처리하지만, 리포트를 읽는 사람은 `user` 모듈과 헷갈립니다. 이건 도구 문제가 아니라 우리 이름 문제입니다.

---

## 3. 모듈 경계를 어떻게 그을 것인가 — 20개 패키지 분류표

### 3.1 분류표

먼저 요구하신 다섯 개를 포함해 20개 전부를 놓습니다. "성격" 은 제 판단이고, "루트/하위" 와 "받는 참조" 는 실측입니다.

| 패키지 | 성격 | 루트 타입 | 밖에서 받는 참조(위반) | 제안 |
|---|---|---|---|---|
| `user` | 도메인 (공용 어휘) | 0 | 50(50) | `@NamedInterface("entity")` 를 `user.entity` 에. 최우선 |
| `chat` | 도메인 | 16 | 25(0) | **손댈 것 없음.** 이미 통과 |
| `tour` | 도메인 | 0 | 10(10) | 공개 표면을 만들어야 함 |
| `curation` | 도메인 | 0 | 6(6) | 공개 표면을 만들어야 함 |
| `group` | 도메인 | 0 | 5(5) | `care` 가 5건 찌름. 공개 표면 필요 |
| `schedules` | 도메인 | 0 | 2(2) | 부르는 쪽 위반 17건이 더 큰 문제 |
| `bookmark` | 도메인 (단순 CRUD) | 0 | 0 | 잎. 부르는 쪽 14건만 정리 |
| `feedback` | 도메인 (단순 CRUD) | 0 | 0 | 잎 |
| `social` | 도메인 (단순 CRUD) | 0 | 0 | 잎 |
| `care` | 도메인 | 0 | 0 | 잎. 부르는 쪽 11건 |
| `explore` | 도메인 | 0 | 0 | 잎 |
| **`chatweb`** | **어댑터 (도메인 아님)** | 12 | 0 | **`chat` 모듈의 HTTP 어댑터. 별개 모듈로 두되 `allowedDependencies` 로 방향 고정.** 6장 |
| **`OAuth`** | **외부연동 + 기술 겸업** | **0** | 25(25) | **가장 큰 문제. `OAuth.principal` 에 `@NamedInterface("principal")`. 순환의 중심** |
| **`S3`** | **외부연동** | 12 | 4(3) | 루트 표면이 이미 있음. `S3.media` 만 정리 |
| `kakao` | 외부연동 | 0 | 0 | 잎. `tour` 를 2번 부름 |
| `llm` | 외부연동 | 1 | 0 | 파일 1개. 고립 |
| `login` | — | 1 | 0 | **빈 클래스 하나.** 도메인이 아니라 잔해 |
| **`config`** | **기술 (횡단)** | 9 | 4(0) | **하위 패키지가 0개라 Modulith 기준 이미 깨끗.** 7장 |
| **`security`** | **기술 (횡단)** | 2 | 1(0) | **이미 깨끗** |
| **`observability`** | **기술 (횡단)** | **0** | 3(3) | **루트가 비어 3건 전부 위반.** 7장 |

### 3.2 목표 그림

지금 그림(1.3의 빨간 덩어리)이 아니라, **모듈로 나눴을 때 도달하고 싶은 그림**을 그립니다. 층을 셋으로 나눈 것입니다.

```mermaid
graph TB
    subgraph ADAPT["어댑터 층 — 나가는 화살표만 있는 잎"]
        chatweb
    end

    subgraph DOM["도메인 층"]
        direction LR
        chat["chat<br/>루트 16 · 나가는 화살표 0"]
        care
        group
        bookmark
        feedback
        social
        explore
        schedules
        curation
        tour
        user["user<br/>:: entity 를 연다"]
    end

    subgraph EXT["외부연동 층"]
        direction LR
        OAuthM["OAuth<br/>:: principal 을 연다"]
        S3M["S3"]
        kakao
        llm
    end

    subgraph TECH["기술 층 — shared 후보"]
        direction LR
        config
        security
        observability
    end

    chatweb --> chat
    chatweb --> OAuthM
    chatweb --> user

    care --> chat
    care --> group
    care --> user
    group --> chat
    group --> user
    bookmark --> user
    bookmark --> tour
    feedback --> user
    social --> user
    explore --> tour
    schedules --> user
    schedules --> curation
    tour --> curation
    kakao --> tour

    DOM --> TECH
    EXT --> TECH

    OAuthM -.->|"<b>이 화살표를 끊어야<br/>순환이 풀립니다</b>"| user
    config -.->|"<b>끊어야 할 화살표</b>"| OAuthM

    style chat fill:#d6ffd6,stroke:#080,stroke-width:2px
    style OAuthM fill:#fff4d6,stroke:#d97706,stroke-width:2px
    style user fill:#fff4d6,stroke:#d97706,stroke-width:2px
    style TECH fill:#eef,stroke:#66a
```

목표 그림의 핵심은 셋입니다.

1. **`chatweb` 은 잎이다.** 나가는 화살표만 있고 들어오는 화살표가 없습니다. 지금도 이미 그렇습니다.
2. **`user` 와 `OAuth` 는 표면을 연다.** 통째로 여는 게 아니라 `entity`, `principal` 하나씩만 이름 붙여 엽니다.
3. **점선 두 개를 끊는 것이 순환 해소다.** `OAuth → user` 와 `config → OAuth`. 이 둘이 5노드 덩어리의 실제 뿌리입니다.

---

## 4. [패키지 구조 규약](package-conventions.md) 의 2단 규약과 Modulith 가 어떻게 맞물리는가

### 4.1 먼저 충돌 지점부터 말합니다

[패키지 구조 규약](package-conventions.md) 가 정한 것은 이렇습니다.

- **단순 CRUD** (`bookmark`·`feedback`·`social`) → `controller/ service/ repository/ entity/ dto/` 5종
- **핵심 도메인** (`chat`·`care`·`group`·`curation`·`explore`) → `api/ application/ domain/ infrastructure/` 4종

Modulith 의 기본 규칙에서 **저 5종도 4종도 전부 하위 패키지 = 전부 internal 입니다.** 즉 `care.api.CareController` 를 밖에서 부르면 위반입니다.

그러니 [패키지 구조 규약](package-conventions.md) 를 그대로 따르면 **모든 도메인 모듈의 공개 표면이 0이 됩니다.** 지금 13개 모듈이 그런 상태인 이유가 정확히 이겁니다 — 우리는 이미 층 이름 폴더를 만들었고, 그 순간 루트가 비었습니다.

### 4.2 그런데 이건 충돌이 아니라 **짝**입니다

Modulith 가 이 상황을 위해 준비해 둔 것이 `@NamedInterface` 입니다. 공식 문서 원문:

> "By default … an application module's base package is considered the API package and thus is the only package to allow incoming dependencies from other modules. In case you would like to expose additional packages to other modules, you need to use *named interfaces*."

그러니 규약 두 종에 대한 짝은 이렇게 정해집니다.

| [패키지 구조 규약](package-conventions.md) 규약 | Modulith 에서의 짝 | 그러면 공개 표면이 되는 것 |
|---|---|---|
| 단순 CRUD 5종<br/>`controller service repository entity dto` | `dto` 에 `@NamedInterface("dto")` (필요할 때만) | `dto` 만. `entity`·`repository`·`service` 는 계속 internal |
| 핵심 도메인 4종<br/>`api application domain infrastructure` | `api` 에 `@NamedInterface("api")` | `api` 만. `domain`·`infrastructure` 는 계속 internal |

그리고 부르는 쪽은 `::` 로 그 표면만 집습니다.

```java
// care/package-info.java
@org.springframework.modulith.ApplicationModule(
        allowedDependencies = { "group :: api", "user :: entity", "chat" }
)
package com.heattrip.heat_trip_backend.care;
```

공식 문서가 `::` 의 의미를 이렇게 못 박습니다.

> "Note how we concatenate the named interface's name `spi` via the double colon `::`. In this setup, code in *inventory* would be allowed to depend on `SomeSpiInterface` and other code residing in the `order.spi` interface, **but not on `OrderManagement`** for example."

즉 **표면을 지정하면 나머지 표면은 닫힙니다.** 위 예에서 `care` 는 `group.api` 는 쓸 수 있지만 `group` 루트나 `group.domain` 은 못 씁니다.

### 4.3 `chat` 이 규약에서 튀는 이유

여기가 재미있는 대목입니다.

`chat` 은 지금 **[패키지 구조 규약](package-conventions.md) 의 4종 규약을 안 따릅니다.** 루트에 타입 16개, 하위 패키지는 `entity/` `repository/` 둘뿐입니다. `api/`도 `application/`도 `domain/`도 `infrastructure/`도 없습니다.

그런데 **그 모양이 Modulith 기본형과 정확히 일치합니다.** 루트 = 공개 표면, 하위 = internal. 그래서 `chat` 은 위반 0건입니다.

이건 규약 위반이 아니라 **두 규약이 서로 다른 답을 낸 것**이고, 어느 쪽이 옳은지는 여기서 정하지 않겠습니다. 다만 사실 하나는 분명합니다 — **`chat` 에 [패키지 구조 규약](package-conventions.md) 의 4종 규약을 적용하는 순간, `chat` 의 공개 표면 16개가 전부 `api/` 하위로 내려가고 `@NamedInterface("api")` 가 필요해집니다.** [패키지 구조 규약](package-conventions.md) 를 `chat` 에 적용할 때 이 점을 같이 봐야 합니다. 지금은 애노테이션 0개로 통과하는데, 규약을 적용하면 애노테이션이 필요해집니다.

```mermaid
flowchart LR
    subgraph A["#95 단순 CRUD 5종 — bookmark"]
        direction TB
        A1["bookmark/<br/>(루트 비어 있음)"]
        A2["controller/ service/ repository/<br/>entity/ dto/<br/><b>전부 internal</b>"]
        A1 --- A2
    end
    subgraph B["#95 핵심 도메인 4종 — care"]
        direction TB
        B1["care/<br/>(루트 비어 있음)"]
        B2["api/ ← @NamedInterface('api')"]
        B3["application/ domain/ infrastructure/<br/><b>internal</b>"]
        B1 --- B2
        B1 --- B3
    end
    subgraph C["chat — 규약 밖. Modulith 기본형"]
        direction TB
        C1["chat/<br/><b>루트 16개 = 공개 표면</b><br/>애노테이션 0개로 통과"]
        C2["entity/ repository/<br/><b>internal</b>"]
        C1 --- C2
    end

    style A2 fill:#f0f0f0,stroke:#888
    style B2 fill:#d6ffd6,stroke:#080
    style B3 fill:#f0f0f0,stroke:#888
    style C1 fill:#d6ffd6,stroke:#080,stroke-width:2px
    style C2 fill:#f0f0f0,stroke:#888
```

---

## 5. `chat` 의 기존 경계 테스트를 어떻게 할 것인가

### 5.1 결론부터 — **공존입니다. 대체가 아닙니다.**

`ChatBoundaryArchitectureTest` 는 지우면 안 됩니다. 근거를 검사 항목별로 대조해서 대겠습니다.

| 검사 | 우리 테스트 | Modulith `verify()` | 판정 |
|---|---|---|---|
| §A JPA 연관 매핑이 경계를 넘는가 | 리플렉션으로 필드 타입 검사 | 모듈 규칙에 없음 | **우리 것만** |
| §B chat 소스에 다른 도메인 이름 금지 | **소스 텍스트** 스캔 | 바이트코드 타입 참조 | **결이 다름.** 5.2 |
| §C JPQL / 네이티브 쿼리 문자열의 JOIN | 쿼리 문자열 검사 | **불가능** — 바이트코드에 없음 | **우리 것만** |
| §D 정본 `01_schema.sql` 의 FK·UNIQUE·인덱스 | 빈 DB 에 적용 후 `information_schema` 조회 | **불가능** | **우리 것만** |
| §E 공개 표면 = 패키지 바로 아래 타입 | `Files.list(root)` (`:578`) | **기본 규칙과 동일** | **겹침** |
| 모듈 간 순환 | **없음** | 있음 | **Modulith 만** |
| 나머지 19개 모듈 | **안 봄** | 봄 | **Modulith 만** |

겹치는 것은 **§E 하나**입니다. 그리고 §E 가 겹친다는 건 좋은 소식입니다 — 우리가 손으로 정의한 규칙과 라이브러리의 기본 규칙이 같다는 증거니까요.

`ChatBoundaryArchitectureTest.java:575` 의 주석이 그 정의를 이렇게 적어 뒀습니다.

> `/** chat 패키지 <b>바로 아래</b>의 타입 이름 — 밖에서 부를 수 있는 것은 이것뿐이다. */`

그리고 `:578` 이 `Files.walk` 가 아니라 `Files.list` 를 씁니다. 재귀하지 않으므로 하위 패키지를 안 내려갑니다. **Modulith 의 advanced application module 규칙과 글자 그대로 같습니다.**

### 5.2 §B 와 Modulith 는 서로를 대체하지 못합니다 — 실제 사례로 보였습니다

§B 는 *"chat 의 main 소스 어디에도 다른 도메인 패키지 이름이 나오면 안 된다 — import 든 완전수식명이든"* 입니다. Modulith 로 이걸 가장 가깝게 옮기면 `chat` 의 `package-info.java` 에 `allowedDependencies = {}` (빈 배열, "아무 모듈도 못 부름") 를 다는 것입니다.

**그런데 같지 않습니다.** 1.4 절에서 실제 사례를 이미 봤습니다.

```
curation/entity/EmotionWeightMapJsonConverter.java:16:
 * <p>{@link com.heattrip.heat_trip_backend.tour.domain.StringListJsonConverter}의 패턴을 따른다.
```

javadoc 주석 안의 완전수식명입니다. **§B 는 이걸 잡고, Modulith 는 안 잡습니다.** 바이트코드에 남지 않으니까요. `curation` 이 아니라 `chat` 안에 이런 줄이 있었다면 §B 는 빨간불, `verify()` 는 초록불입니다.

반대 방향은 확인 못 했습니다. 제네릭 소거로 소스에는 있는데 바이트코드에는 남는 참조 같은 경우 두 도구가 어떻게 갈리는지 **케이스별로 대조하지 않았습니다.**

### 5.3 그래서 이렇게 씁니다

- **`ChatBoundaryArchitectureTest` 는 그대로 둡니다.** 811줄 전부.
- **Modulith 는 그 위에 얇게 깔립니다.** 20개 모듈 전체에 걸리는 그물이고, chat 에 대해서는 새로 알려 주는 것이 0입니다(chat 은 이미 위반 0건).
- **한 도메인에 두꺼운 그물 하나 + 스무 도메인에 얇은 그물 하나.** 이게 제가 생각하는 올바른 배치입니다.

한 가지 덤으로 얻는 게 있습니다. `chat` 이 이미 Modulith 기준으로 100% 통과한다는 사실은, **"이 저장소가 그 규칙을 지킬 수 있다" 는 증거**입니다. 20개 중 1개가 이미 해냈으니 나머지도 불가능하지 않습니다.

---

## 6. `chatweb` 을 어떻게 볼 것인가

### 6.1 실측 — `chatweb` → `chat` 은 위반 0건

`chatweb/package-info.java` 가 이 패키지의 존재 이유를 적어 뒀습니다. 요지는 이렇습니다. 컨트롤러는 `OAuth.principal.CurrentUser` 를 써야 하는데 §B 가 chat 소스에 다른 도메인 이름을 금지하므로, **예외를 다는 대신 얇은 HTTP 층을 chat 밖으로 뺐다**는 것입니다.

그 문서의 문장을 하나만 옮기면, 예외를 여는 대신 층을 얹은 이유를 이렇게 적어 뒀습니다 — "게이트가 무디기 때문에 값을 하는 자리다."

Modulith 를 켜면 `chat` 과 `chatweb` 은 **별개 모듈 두 개**가 됩니다. 메인 패키지 직속이 곧 모듈이기 때문입니다. 그리고 실측 결과는 이렇습니다.

> **`chatweb` → `chat` 참조 19건, 파일 8개, 위반 0건.** 19건 전부가 `chat` 패키지 바로 아래 타입입니다.

부르는 타입 12종입니다.

```
chat.ChatRoomService          chat.ChatMessageSender
chat.ChatRoomView             chat.ChatRoomSummaryView
chat.ChatMemberView           chat.ChatMessageView
chat.ChatMessagePageView      chat.ChatMessageSendResult
chat.ChatReadView             chat.ChatInviteView
chat.ChatJoinResult           chat.ChatLimitViolationException
```

`chat.entity.*` / `chat.repository.*` 를 부르는 건 **0건**입니다. `chatweb` 은 `chat` 의 내부를 한 번도 건드리지 않습니다.

`chat` 루트 16개 중 밖에서 안 쓰이는 4개는 `ChatErrorCode`, `ChatLimits`, `FixedChatLimits`, `InviteCodeGenerator` 입니다. Modulith 기준으로는 "공개 표면인데 아무도 안 쓰는 것" 이라 위반이 아닙니다. **`verify()` 는 죽은 공개 표면을 안 봅니다** — 그건 우리 손수 만든 테스트가 잡는 영역입니다.

### 6.2 그런데 `chatweb` 은 빨간불 6건을 받습니다

`chat` 쪽이 아니라 나머지 쪽입니다. 전부 찾아서 파일:줄로 옮깁니다.

| 파일:줄 | 대상 | 왜 위반인가 |
|---|---|---|
| `chatweb/ChatInviteController.java:3` | `OAuth.principal.CurrentUser` | `principal` 은 `OAuth` 의 internal 하위 패키지 |
| `chatweb/ChatRoomController.java:3` | `OAuth.principal.CurrentUser` | 같음 |
| `chatweb/ChatInviteController.java:7` | `user.entity.User` | `entity` 는 `user` 의 internal 하위 패키지 |
| `chatweb/ChatRoomController.java:8` | `user.entity.User` | 같음 |
| `chatweb/ChatSenderNames.java:3` | `user.entity.User` | 같음 |
| `chatweb/ChatSenderNames.java:4` | `user.repository.UserRepository` | `repository` 는 `user` 의 internal 하위 패키지 |

**이건 `chatweb` 의 잘못이 아닙니다.** `OAuth` 는 루트 타입이 0개고 하위 패키지가 9개입니다. 그래서 `OAuth` 모듈의 공개 표면이 텅 비어 있고, `OAuth` 로 들어가는 25건이 예외 없이 전부 위반이 됩니다. `chatweb` 은 그 25건 중 2건일 뿐입니다. `user` 도 같습니다 — 50건 전부 위반.

정리하면 **`chatweb` → `chat` (19건) = 전부 합법. `chatweb` → 그 외 (6건) = 전부 위반.** `chatweb` 을 만들 때의 판단은 Modulith 관점에서도 옳았고, 남는 문제는 `OAuth` 와 `user` 가 공개 표면을 안 갖고 있다는 것입니다.

### 6.3 `chatweb` 을 어떤 모듈로 볼 것인가

**별개 모듈로 두고, `allowedDependencies` 로 방향을 못 박습니다.** `chat` 안으로 다시 넣으면 §B 가 다시 걸리고, 그건 `chatweb` 을 만든 이유를 되돌리는 것입니다.

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/chatweb/package-info.java
// (기존 javadoc 아래에 애노테이션을 붙이는 형태입니다)
@org.springframework.modulith.ApplicationModule(
        displayName = "Chat Web Adapter",
        allowedDependencies = { "chat", "OAuth :: principal", "user :: entity" }
)
package com.heattrip.heat_trip_backend.chatweb;
```

이 한 덩어리가 하는 말은 이렇습니다 — **"이 패키지는 `chat` 루트, `OAuth` 의 principal 표면, `user` 의 entity 표면 딱 셋만 안다. 그 밖은 전부 컴파일은 되지만 테스트가 막는다."** 지금 javadoc 으로 적혀 있는 규칙이 기계가 읽는 형태가 되는 것입니다.

```mermaid
graph TB
    subgraph CW["모듈: chatweb — 파일 12개, 하위 패키지 0개"]
        CWC["ChatRoomController · ChatInviteController"]
        CWM["ChatMessages · ChatRooms · ChatSenderNames"]
        CWD["ChatRoomResponse · ChatMessageResponse · ChatSendRequest …"]
    end

    subgraph CH["모듈: chat"]
        CHR["<b>chat 루트 16개 = 공개 표면</b><br/>ChatRoomService · ChatMessageSender<br/>ChatRoomView · ChatMessageView …"]
        CHI["chat.entity · chat.repository<br/><b>internal</b>"]
        CHR --> CHI
    end

    subgraph OA["모듈: OAuth — 루트 0개"]
        OAP["OAuth.principal.CurrentUser<br/><b>지금은 internal</b><br/>→ @NamedInterface('principal') 필요"]
    end

    subgraph US["모듈: user — 루트 0개"]
        USE["user.entity.User<br/>user.repository.UserRepository<br/><b>지금은 internal</b><br/>→ @NamedInterface('entity') 필요"]
    end

    CW ==>|"19건 · 8파일 · <b>위반 0</b>"| CHR
    CW -.->|"2건 · <b>위반 2</b>"| OAP
    CW -.->|"4건 · <b>위반 4</b>"| USE
    CW -->|"0건"| CHI

    style CHR fill:#d6ffd6,stroke:#080,stroke-width:2px
    style CHI fill:#f0f0f0,stroke:#888
    style OAP fill:#ffd6d6,stroke:#c00,stroke-width:2px
    style USE fill:#ffd6d6,stroke:#c00,stroke-width:2px
```

---

## 7. 기술 패키지(`config`·`security`·`observability`)를 어떻게 다룰 것인가

### 7.1 먼저 실측 — 제가 예상한 것과 달랐습니다

"기술 패키지는 모두가 부르니까 특별 취급이 필요하다" 고 짐작하고 시작했는데, **실측은 그렇지 않았습니다.**

| 기술 패키지 | 루트 타입 | 하위 패키지 | 밖에서 받는 참조 | 부르는 모듈 |
|---|---|---|---|---|
| `config` | 9 (전부 루트) | **0** | 4 (**위반 0**) | `OAuth`(3), `security`(1) |
| `security` | 2 (전부 루트) | **0** | 1 (**위반 0**) | `config`(1) |
| `observability` | **0** | 5 | 3 (**위반 3**) | `S3`(2), `security`(1) |

`config` 와 `security` 는 **하위 패키지가 아예 없어서 Modulith 기준으로 이미 깨끗합니다.** 받는 쪽 위반이 0건입니다. 이 둘에서 나오는 위반은 전부 **부르는 쪽**입니다 — `config` → `OAuth` 6건, `security` → `S3`/`observability` 2건.

`observability` 는 반대입니다. 루트가 비어 있어서 받는 3건이 전부 위반입니다.

**그리고 셋 다 "모두가 부르는 것" 이 아닙니다.** 20개 모듈 중 이 셋을 부르는 것은 넷뿐입니다(`OAuth`, `security`, `config`, `S3`). 나머지 16개 모듈은 아예 안 부릅니다. 왜냐하면 이것들은 스프링이 알아서 배선하는 필터·설정이라 다른 코드가 이름으로 부를 일이 없기 때문입니다.

**진짜로 "모두가 부르는 것" 은 `user.entity.User`(38건)와 `OAuth.principal.CurrentUser`(15건) 입니다.** 기술 패키지가 아니라 도메인 타입 둘입니다. 이 발견이 이번 조사에서 제일 뜻밖이었습니다.

### 7.2 Modulith 가 주는 장치 넷

그래도 질문에 답하면, 이런 상황을 위한 장치는 넷입니다. 넷 다 문서로 확인했습니다.

| # | 장치 | 무엇을 하는가 | 순환 검사는? |
|---|---|---|---|
| 1 | `@ApplicationModule(type = Type.OPEN)` | 그 모듈의 **내부 접근 검사만** 끔 | **계속 검사함** |
| 2 | `@NamedInterface("x")` | **고른 하위 패키지만** 공개 표면으로 승격 | 계속 검사함 |
| 3 | `ApplicationModules.of(App.class, resideInAPackage("…"))` | 그 패키지를 **그래프에서 아예 제거** | 빠지므로 검사 안 됨 |
| 4 | `@Modulithic(sharedModules = {"…"})` | **검사 장치가 아님** | 무관 |

**4번은 이름 때문에 오해하기 쉬워서 짚어 둡니다.** javadoc 원문입니다.

> "The names of modules considered to be shared, i.e. **which should always be included in the bootstrap**, no matter what. Useful for code to contain global Spring configuration and components."

**부트스트랩** 얘기지 `verify()` 얘기가 아닙니다. 다만 `@ApplicationModule#allowedDependencies` javadoc 에 *"Shared modules defined in `Modulith`/`Modulithic` will be allowed, too"* 라고 있으므로, **3번 규칙(명시적 허용 목록)을 쓰기 시작하면 그때는 효과가 있습니다.** `allowedDependencies` 를 20개 모듈에 적을 때 `config`·`security`·`observability` 를 매번 안 적어도 되게 해 주는 장치입니다.

### 7.3 제안

- **`config`·`security` — 아무것도 안 합니다.** 이미 깨끗합니다. 다만 `@Modulithic(sharedModules = {"config", "security"})` 에 이름을 올려 두면 나중에 `allowedDependencies` 를 쓸 때 편합니다.
- **`observability` — 루트에 표면을 만들거나 `observability.logging` 에 `@NamedInterface("logging")` 을 붙입니다.** 위반 3건짜리라 가장 싼 정리입니다.
- **`OAuth` 는 기술 패키지가 아닙니다.** 성격상 외부연동인데 `principal`·`jwt` 때문에 기술 층 역할까지 겸하고 있고, 그래서 5노드 순환의 중심에 있습니다. 이건 애노테이션으로 푸는 문제가 아니라 코드를 옮겨야 하는 문제입니다. 11장에서 순서를 정합니다.

---
