# Spring Modulith — 개념편

> 2026-12-10 에 깃헙 이슈 [#97](https://github.com/sanghyunbang/pawloop/issues/97) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 저도 이번에 처음 제대로 읽었습니다. `@ApplicationModule` 이나 `@NamedInterface` 라는 애노테이션을 이번 조사 전에는 본 적이 없었습니다. 그래서 이 글은 **"모듈이 뭔데"** 부터 시작합니다.
> 이 글만 읽고도 인수인계가 되는 것이 목표라 개념을 줄이지 않았습니다. 주장에는 공식 문서 URL을 달았고, 우리 저장소 얘기는 `파일:줄` 로 적었습니다. **확인 못 한 것은 확인 못 했다고 적습니다.**

---

## 1. 이 문서를 왜 읽는가

우리 백엔드는 최상위 패키지가 20개입니다. 실제로 세어 봤습니다 — `OAuth S3 bookmark care chat chatweb config curation explore feedback group kakao llm login observability schedules security social tour user` (`backend/src/main/java/com/heattrip/heat_trip_backend/` 바로 아래. 그 자리에 있는 `.java` 는 `HeatTripBackendApplication.java` 와 `BootstrapRunner.java` 둘뿐입니다). 이름만 보면 스무 개의 경계가 그어져 있는 것 같지만, **자바는 그 경계를 하나도 지켜 주지 않습니다.** `bookmark` 안의 클래스가 `curation` 안의 아무 `public` 클래스나 갖다 써도 컴파일러는 아무 말도 하지 않습니다. Spring Modulith 는 그 경계를 **빌드 시점의 테스트로** 지키게 해 주는 라이브러리이고, 이 문서는 그 라이브러리가 무엇을 어떤 원리로 하는지를 처음 보는 사람 기준으로 풀어 쓴 것입니다. 우리 저장소에 넣을지 말지의 판단과 실측 숫자는 이 글 뒤쪽(적용편·반론편)에 있습니다. 여기서는 **개념만** 다룹니다.

---

## 2. 모듈이란 무엇인가, 그리고 자바 패키지는 왜 모듈이 못 되는가

### 2-1. 먼저 용어부터

| 단어 | 뜻 |
|---|---|
| **모놀리식(monolith)** | 서비스 하나를 프로세스 하나로 배포하는 방식. 우리 `backend/` 가 이겁니다. |
| **모듈러 모놀리식(modular monolith)** | 배포는 여전히 하나인데, **코드 안쪽에 서로 못 넘어가는 경계선**을 그어 둔 것. |
| **애플리케이션 모듈(application module)** | Spring Modulith 가 정의하는 경계 단위. 우리로 치면 `chat`, `care`, `group` 같은 최상위 패키지 하나. |
| **공개 표면 / API** | 그 모듈이 바깥에 내주기로 한 타입들. |
| **내부(internal)** | 그 모듈 안에서만 쓰라고 정한 타입들. |
| **package-private** | 자바에서 `public`·`protected`·`private` 을 **아무것도 안 붙인** 접근 제어. 같은 패키지 안에서만 보입니다. |
| **ArchUnit** | 자바 바이트코드를 읽어 "이 패키지가 저 패키지를 부르면 안 된다" 같은 규칙을 테스트로 검사하는 라이브러리. Spring Modulith 가 내부적으로 이걸 씁니다. |
| **`package-info.java`** | 클래스가 아니라 **패키지 자체**에 애노테이션과 Javadoc 을 다는 특수 파일. 자바에서 패키지에 애노테이션을 붙이는 유일한 방법입니다. |

### 2-2. 모듈이 되려면 두 가지가 있어야 합니다

코드 덩어리 하나가 **모듈**이 되려면 이 둘이 필요합니다.

1. **경계** — 어디부터 어디까지가 이 덩어리인가.
2. **공개 표면** — 그중 바깥에 내놓는 것은 무엇이고, 안쪽에만 두는 것은 무엇인가.

2번이 없으면 그건 모듈이 아니라 **폴더**입니다. 폴더는 "여기 파일들이 모여 있다" 만 말하고, "이건 바깥이 써도 되고 저건 안 된다" 는 말하지 않습니다.

공식 문서는 애플리케이션 모듈을 셋으로 쪼개서 정의합니다 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)).

1. **Provided interface** — 다른 모듈에 내주는 것. 스프링 빈, 그리고 이 모듈이 발행하는 애플리케이션 이벤트.
2. **Internal implementation** — 다른 모듈이 접근하면 안 되는 것.
3. **Required interface** — 이 모듈이 다른 모듈에게서 받아 쓰는 것. 빈 의존, 구독하는 이벤트, 설정 프로퍼티.

### 2-3. 자바 접근 제어는 딱 한 겹만 막습니다 — 코드로 보이겠습니다

자바의 접근 제어자는 넷입니다: `private`, package-private, `protected`, `public`. 이 중 **패키지 경계를 지키는 것은 package-private 하나뿐**인데, 이것은 **정확히 그 패키지 하나**만 통과시킵니다. **하위 패키지도 남입니다.**

자바에서 `com.acme.order` 와 `com.acme.order.internal` 은 이름이 이어져 있을 뿐, 접근 제어 관점에서는 **완전히 남남인 두 패키지**입니다. 포함 관계도 상속 관계도 아닙니다. 이걸 코드로 보이면 이렇습니다.

```java
// 파일: com/acme/order/internal/OrderRepository.java
package com.acme.order.internal;

class OrderRepository {          // ← package-private. 밖에 숨기고 싶어서 이렇게 뒀다
    void save(Object order) { }
}
```

```java
// 파일: com/acme/order/OrderManagement.java
package com.acme.order;

import com.acme.order.internal.OrderRepository;   // ❌ 컴파일 에러
//     OrderRepository is not public in com.acme.order.internal;
//     cannot be accessed from outside package

public class OrderManagement {
    private final OrderRepository repository = new OrderRepository();   // ❌ 같은 에러
}
```

`order` 는 `order.internal` 의 **부모가 아니라 남**이므로, package-private 이면 자기 하위 패키지의 타입조차 못 씁니다. 그래서 실제로는 이렇게 고칩니다.

```java
// 파일: com/acme/order/internal/OrderRepository.java
package com.acme.order.internal;

public class OrderRepository {   // ← public 으로 올렸다. order 에서 쓰려고
    public void save(Object order) { }
}
```

그런데 `public` 은 **온 세상에 여는 것**입니다. 이 한 글자를 붙이는 순간 이렇게 됩니다.

```java
// 파일: com/acme/inventory/InventoryManagement.java
package com.acme.inventory;

import com.acme.order.internal.OrderRepository;   // ✅ 컴파일 통과. 그런데 이건 불법이어야 한다

public class InventoryManagement {
    private final OrderRepository repository = new OrderRepository();
}
```

공식 문서가 이 상황을 이렇게 적어 뒀습니다 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)).

> "Note how `SomethingOrderInternal` is a public type, likely because `OrderManagement` depends on it. This unfortunately means that it can also be referred to from other packages such as the `inventory` one. In this case, **the Java compiler is not of much use to prevent these illegal references.**"

마지막 문장이 전부입니다 — **자바 컴파일러는 여기서 도움이 안 됩니다.**

### 2-4. 그래서 딜레마가 생깁니다

"하위 패키지를 아예 안 만들면 되지 않나" 라고 할 수 있습니다. 됩니다. 모듈 패키지 하나에 다 넣으면 package-private 이 제대로 작동합니다. 그런데 도메인이 커지면 파일 40개짜리 평면 패키지가 되고, 우리가 [패키지 구조 규약](package-conventions.md) 에서 `api/application/domain/infrastructure` 로 나누기로 한 것과 정면으로 충돌합니다.

정리하면 이렇습니다.

> **구조를 나누면 경계가 새고, 경계를 지키면 구조를 못 나눈다.**

자바에는 **"내 패키지 트리 안에서는 공개, 트리 밖에서는 비공개"** 라는 중간 단계가 없습니다. 이 빈칸이 모든 모듈러 모놀리식 도구가 존재하는 이유입니다.

```mermaid
flowchart TB
    subgraph J["자바가 줄 수 있는 것"]
      direction TB
      A1["private<br/>클래스 안에서만"]
      A2["package-private<br/>정확히 그 패키지 한 겹"]
      A3["public<br/><b>온 세상</b>"]
      A1 --> A2 --> A3
    end

    subgraph W["우리가 원하는 것"]
      direction TB
      B1["모듈 안쪽<br/>chat.entity · chat.repository"]
      B2["모듈 공개 표면<br/>chat 패키지 바로 아래"]
      B3["다른 모듈<br/>care · bookmark · schedules"]
      B1 -->|"자유롭게"| B2
      B2 -->|"허용"| B3
      B1 -.->|"<b>막고 싶다</b>"| B3
    end

    A2 -.->|"너무 좁다<br/>하위 패키지를 못 쓴다"| B1
    A3 -.->|"너무 넓다<br/>그래서 전부 public 이 되고<br/>막을 방법이 사라진다"| B3

    B1 ==>|"언어에 없으니<br/><b>테스트로 만든다</b>"| C["Spring Modulith"]

    style A3 fill:#7f1d1d,color:#fff
    style B3 fill:#7f1d1d,color:#fff
    style C fill:#1e40af,color:#fff
```

> 참고: Java 9 의 JPMS(`module-info.java`)가 언어 차원의 답이긴 한데, 스프링 부트 실행 가능 JAR 과 잘 맞지 않아 현실에서 거의 쓰이지 않습니다. **이 부분은 제가 문서로 확인한 것이 아니라 통념으로 알고 있는 것이라, 근거를 대지 못합니다.**

**출처**
- Spring Modulith — Fundamentals: <https://docs.spring.io/spring-modulith/reference/fundamentals.html>

---

## 3. Spring Modulith 가 하는 일 — 한눈에

Spring Modulith 는 **패키지 구조를 읽어서 "모듈 모델" 이라는 자료구조를 만들고, 그 모델에서 네 가지를 파생시키는** 라이브러리입니다.

```mermaid
flowchart TB
    SRC["backend/src/main/java<br/>최상위 패키지 20개"]
    SRC --> MODEL["<b>모듈 모델</b><br/>ApplicationModules.of App.class<br/><br/>· 모듈이 몇 개인가<br/>· 각 모듈의 공개 표면은 무엇인가<br/>· 누가 누구를 부르는가"]

    MODEL --> V["<b>① 경계 검사</b><br/>verify<br/>테스트에서 위반을 잡는다"]
    MODEL --> D["<b>② 문서 생성</b><br/>Documenter<br/>다이어그램·표를 뽑는다"]
    MODEL --> T["<b>③ 모듈 단위 테스트</b><br/>ApplicationModuleTest<br/>모듈 하나만 부트한다"]
    MODEL --> E["<b>④ 모듈 간 통신</b><br/>ApplicationModuleListener<br/>Event Publication Registry"]

    V --> VN["런타임 영향 <b>없음</b><br/>테스트만 는다"]
    D --> DN["런타임 영향 <b>없음</b><br/>test 스코프"]
    T --> TN["테스트 컨텍스트가 <b>는다</b>"]
    E --> EN["<b>런타임에 들어간다</b><br/>DB 테이블이 생긴다"]

    style V fill:#2d6a4f,color:#fff
    style D fill:#2d6a4f,color:#fff
    style T fill:#b45309,color:#fff
    style E fill:#7f1d1d,color:#fff
```

여기서 색을 나눈 것이 중요합니다. **①②는 애플리케이션 동작을 하나도 바꾸지 않습니다.** 클래스패스의 바이트코드를 읽는 정적 분석이라, 넣어도 운영에서 달라지는 게 없습니다. 반면 **④는 런타임에 실제로 들어가고 DB 테이블까지 생깁니다.** 그래서 "Spring Modulith 를 넣는다" 는 말은 하나의 결정이 아니라 **네 개의 서로 다른 결정**입니다. 이 구분을 흐리면 안 됩니다.

**출처**
- Spring Modulith 레퍼런스 목차: <https://docs.spring.io/spring-modulith/reference/index.html>

---

## 4. 모듈의 기본 규칙 — 루트가 공개, 하위가 internal

### 4-1. 모듈은 자동으로 인식됩니다

공식 문서를 그대로 인용합니다 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)).

> "The application's *main package* is the one that the main application class resides in. That is the class, that is annotated with `@SpringBootApplication` … **By default, each direct sub-package of the main package is considered an *application module package*.**"

우리 저장소로 옮기면 이렇습니다.

- 메인 패키지 = `com.heattrip.heat_trip_backend` (`HeatTripBackendApplication.java` 에 `@SpringBootApplication` 이 있습니다)
- 그 **바로 아래 20개 패키지가 각각 모듈 하나**입니다. **애노테이션을 한 글자도 안 붙여도 그렇습니다.**

### 4-2. simple 과 advanced — 용어를 정확히 쓰겠습니다

여기서 헷갈리기 쉬운 지점이 있어 문서 용어를 그대로 짚습니다.

**Simple application module** — 문서 원문:

> "If this package does not contain any sub-packages, it is considered a simple one. It allows to hide code inside it by using Java's package scope … Thus, naturally, the module's API consists of all public types in the package."

→ **하위 패키지가 하나도 없는** 모듈입니다. 이때는 package-private 만으로 은닉이 되므로, 자바 언어가 그대로 경계를 지켜 줍니다.

**Advanced application module** — 문서 원문:

> "If an application module package contains sub-packages, types in those might need to be made public so that it can be referred to from code of the very same module. … `order` package is considered an **API package**. Code from other application modules is allowed to refer to types within that. `order.internal`, just as **any other sub-package** of the application module base package, is considered an ***internal*** one."

→ **하위 패키지가 하나라도 있으면 advanced** 입니다. 그리고 규칙이 자동으로 이렇게 정해집니다.

| | 다른 모듈이 부를 수 있나 |
|---|---|
| 모듈 패키지 **바로 아래**의 `public` 타입 | **된다** (= 공개 표면 = API 패키지) |
| 모듈의 **하위 패키지** 안에 있는 모든 것 | **안 된다** (= internal) |

즉 **"베이스 패키지 바로 아래 = 공개 API, 하위 = internal"** 은 문서 용어로 **advanced arrangement** 입니다. `simple` 이 아닙니다. 우리 도메인 패키지는 전부 하위 패키지를 갖고 있으니 **우리는 전부 advanced** 입니다.

### 4-3. 우리가 이미 손으로 만든 규칙과 같습니다

`chat` 에 이 규칙이 이미 있습니다. `backend/src/test/java/com/heattrip/heat_trip_backend/chat/ChatBoundaryArchitectureTest.java:575` 의 주석이 이렇게 적혀 있습니다.

> `/** chat 패키지 <b>바로 아래</b>의 타입 이름 — 밖에서 부를 수 있는 것은 이것뿐이다. */`

그리고 바로 아래 `:578` 이 `Files.list(root)` 입니다. **`Files.walk` 가 아니라 `Files.list` 라서 하위 패키지로 내려가지 않습니다.** 이게 정확히 Modulith 의 advanced 규칙입니다. 라이브러리 없이 손으로 같은 정의를 써 둔 셈입니다.

```mermaid
graph TD
    MAIN["com.heattrip.heat_trip_backend<br/><b>메인 패키지</b><br/>HeatTripBackendApplication"]

    MAIN --> CHAT["chat<br/>모듈"]
    MAIN --> CARE["care<br/>모듈"]
    MAIN --> CW["chatweb<br/>모듈"]

    CHAT --> CR["<b>chat 바로 아래 = 공개 표면</b><br/>ChatRoomService · ChatMessageSender<br/>ChatRoomView · ChatMessageView · …"]
    CHAT --> CE["chat.entity<br/><b>= internal</b>"]
    CHAT --> CQ["chat.repository<br/><b>= internal</b>"]

    CW -->|"허용 — 루트만 부른다"| CR
    CW -.->|"금지 — verify 가 실패시킨다"| CE
    CARE -.->|"금지"| CQ

    style CR fill:#2d6a4f,color:#fff
    style CE fill:#7f1d1d,color:#fff
    style CQ fill:#7f1d1d,color:#fff
```

### 4-4. 기본 의존 규칙은 "허용" 입니다 — 여기가 제일 오해하기 쉽습니다

`@ApplicationModule` 을 아무 데도 안 붙이면, **모듈끼리는 서로 자유롭게 부를 수 있습니다.** 기본으로 막히는 것은 오직 **다른 모듈의 하위(internal) 패키지** 뿐입니다.

"A 는 B 만 부를 수 있다" 를 강제하려면 `allowedDependencies` 를 **명시적으로 적어야** 합니다. 5장에서 다룹니다.

**출처**
- Spring Modulith — Fundamentals: <https://docs.spring.io/spring-modulith/reference/fundamentals.html>
- 우리 저장소: `backend/src/test/java/com/heattrip/heat_trip_backend/chat/ChatBoundaryArchitectureTest.java:575`, `:578`

---

## 5. `@ApplicationModule` — 무엇이고 어디에 붙이고 속성이 무엇인가

### 5-1. 좌표

- **FQN:** `org.springframework.modulith.ApplicationModule`
- **아티팩트:** `spring-modulith-api` (스타터 `spring-modulith-starter-core` 에 포함)
- **`@Target`:** `PACKAGE`, `TYPE`
- **`@Retention`:** `RUNTIME`
- **Javadoc:** <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/ApplicationModule.html>

### 5-2. 어디에 붙이나

자바에서는 **`package-info.java`** 에 붙입니다. 우리 저장소에 이미 하나 있습니다 — `backend/src/main/java/com/heattrip/heat_trip_backend/chatweb/package-info.java`. 지금은 애노테이션 없이 Javadoc 만 있지만, 파일의 형태는 똑같습니다.

코틀린에는 패키지 애노테이션이 없어서, 아무 타입 하나에 `@org.springframework.modulith.PackageInfo` 를 같이 붙여 대신합니다.

### 5-3. 속성 전부

Javadoc 기준입니다.

| 속성 | 타입 | 기본값 | 뜻 |
|---|---|---|---|
| `id` | `String` | `""` | 모듈의 식별자. 안 적으면 패키지 이름의 마지막 조각이 논리 이름이 됩니다. **`::` 를 포함하면 안 됩니다** (6장의 문법과 충돌하니까요). |
| `displayName` | `String` | `""` | 사람이 읽을 이름. 다이어그램·문서에만 쓰입니다. 검사에는 영향이 없습니다. |
| `allowedDependencies` | `String[]` | `{"¯\\_(ツ)_/¯"}` | 이 모듈이 의존해도 되는 모듈 목록. |
| `type` | `ApplicationModule.Type` | `CLOSED` | `CLOSED` 또는 `OPEN`. |

### 5-4. `allowedDependencies` 의 기본값이 이모티콘인 이유

농담 같지만 의미가 있습니다. 자바 애노테이션은 "값이 없음" 을 표현할 방법이 없어서, **아무도 안 쓸 문자열을 "설정 안 함" 이라는 표식으로 박아 둔 것**입니다. 그래서 셋이 서로 다릅니다.

- **속성을 안 씀** → 의존 제한 없음. 다른 모듈을 아무거나 부를 수 있습니다.
- **`allowedDependencies = {}`** (빈 배열) → **아무 모듈도 못 부릅니다.**
- **`allowedDependencies = {"order"}`** → `order` 만.

Javadoc 에 한 줄 더 있습니다 — **shared module 은 자동으로 허용됩니다.** shared module 은 메인 클래스의 `@Modulithic(sharedModules = …)` 로 지정합니다.

### 5-5. `CLOSED` 와 `OPEN`

`type = Type.OPEN` 을 붙이면 그 모듈은 **internal 패키지까지 전부 공개**됩니다. 기본값은 `CLOSED` 입니다. 문서 원문:

> "Access to application module internal types from other modules is **generally allowed**."

그리고 문서가 이 기능의 용도를 못 박습니다 — **"targets legacy codebases gradually adopting modular structures"**. 즉 이미 있는 코드를 한 번에 못 고칠 때 쓰는 **탈출구**입니다. 스무 개 패키지에 규칙을 한 번에 걸면 빨간불이 수백 개 뜰 텐데, 아직 정리 안 된 모듈을 `OPEN` 으로 표시해 두고 하나씩 `CLOSED` 로 닫으라는 것입니다.

**중요:** OPEN 은 "남의 내부를 찌르지 마라" 검사만 끕니다. **순환 의존 검사는 그대로 돕니다.** 문서 어디에도 OPEN 이 순환을 면제한다는 말은 없습니다.

### 5-6. 코드 — 컴파일 가능한 형태로

가장 흔한 형태입니다. `chatweb` 이 `chat` 만 부르도록 못 박기.

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/chatweb/package-info.java
/**
 * chat 모듈의 HTTP 어댑터 — 이슈 #75.
 */
@org.springframework.modulith.ApplicationModule(
        displayName = "Chat Web Adapter",
        allowedDependencies = { "chat" }
)
package com.heattrip.heat_trip_backend.chatweb;
```

`import` 를 써서 짧게 적고 싶다면 **자바 문법 순서를 지켜야 합니다.** 애노테이션이 `package` 선언보다 **위**, `import` 는 `package` 선언보다 **아래**입니다. 이 순서를 바꾸면 컴파일이 안 됩니다.

```java
// package-info.java — 이 순서가 자바 문법입니다
@ApplicationModule(allowedDependencies = "chat")
package com.heattrip.heat_trip_backend.chatweb;

import org.springframework.modulith.ApplicationModule;
```

아무것도 의존하면 안 되는 순수 도메인 모듈:

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/chat/package-info.java
@org.springframework.modulith.ApplicationModule(
        displayName = "Chat",
        allowedDependencies = {}   // 빈 배열 = 어떤 모듈도 못 부른다
)
package com.heattrip.heat_trip_backend.chat;
```

아직 정리 못 한 모듈을 잠깐 열어 두기:

```java
@org.springframework.modulith.ApplicationModule(
        type = org.springframework.modulith.ApplicationModule.Type.OPEN
)
package com.heattrip.heat_trip_backend.tour;
```

### 5-7. 메인 클래스 쪽 — `@Modulithic`

- **FQN:** `org.springframework.modulith.Modulithic`

```java
package com.heattrip.heat_trip_backend;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.modulith.Modulithic;

@Modulithic(
        systemName = "HeatTrip Backend",
        sharedModules = { "config", "security", "observability" }
)
@SpringBootApplication
public class HeatTripBackendApplication {
    public static void main(String... args) {
        SpringApplication.run(HeatTripBackendApplication.class, args);
    }
}
```

속성 셋입니다.

- `systemName` — 문서에 찍힐 시스템 이름
- `sharedModules` — 어느 모듈이나 부를 수 있는 공용 모듈. Javadoc 원문은 *"which should always be included in the bootstrap"* 이라 **모듈 단위 테스트를 띄울 때 항상 같이 올린다**는 뜻이 본래 의미입니다. 다만 `allowedDependencies` Javadoc 에 *"Shared modules defined in `Modulith`/`Modulithic` will be allowed, too"* 라고 있으므로, 허용 목록을 쓰기 시작하면 검사에도 효과가 있습니다.
- `additionalPackages` — 메인 패키지 밖에도 모듈이 있을 때 추가로 스캔할 루트

> 위 예시에서 `config` / `security` / `observability` 를 shared 로 볼지는 **제가 아직 판단하지 않았습니다.** "이런 자리에 쓰는 속성" 을 보이려고 적은 것이지 우리 결론이 아닙니다.

### 5-8. 모듈 검출 방식을 바꾸는 프로퍼티

기본은 "메인 패키지의 직속 하위 패키지 전부가 모듈" 인데, 이걸 바꿀 수 있습니다.

```properties
# 명시적으로 @ApplicationModule 을 붙인 패키지만 모듈로 본다
spring.modulith.detection-strategy=explicitly-annotated
```

스무 개를 한 번에 모듈로 승격시키면 검사가 폭탄처럼 터지는데, 이걸로 두면 **준비된 패키지부터 하나씩** 올릴 수 있습니다.

**출처**
- Fundamentals: <https://docs.spring.io/spring-modulith/reference/fundamentals.html>
- Javadoc `@ApplicationModule`: <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/ApplicationModule.html>
- Javadoc `@Modulithic`: <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/Modulithic.html>
- 우리 저장소: `backend/src/main/java/com/heattrip/heat_trip_backend/chatweb/package-info.java`

---

## 6. `@NamedInterface` — 공개 표면을 하나 더 여는 장치

### 6-1. 왜 필요한가

4장 규칙대로면 **모듈의 공개 표면은 베이스 패키지 딱 하나**입니다. 그런데 현실에서는 늘 이런 게 생깁니다.

`chat` 이 다른 모듈에게 "이 인터페이스를 구현해서 넘겨 줘" 라고 요구하는 확장 지점(SPI, Service Provider Interface)이 있다고 칩시다. 이걸 `chat` 루트에 두면 루트가 계속 불어나고, `chat.spi` 하위 패키지에 두면 internal 로 잡혀서 아무도 못 씁니다.

**`@NamedInterface` 는 특정 하위 패키지(혹은 타입)를 "이것도 공개 표면이다" 라고 이름 붙여 여는 장치입니다.**

문서 원문 ([Fundamentals](https://docs.spring.io/spring-modulith/reference/fundamentals.html)):

> "By default … an application module's base package is considered the API package and thus is the only package to allow incoming dependencies from other modules. In case you would like to expose additional packages to other modules, you need to use *named interfaces*. You achieve that by annotating the `package-info.java` file of those packages with `@NamedInterface` or a type explicitly annotated with `@org.springframework.modulith.PackageInfo`."

### 6-2. 좌표와 속성

- **FQN:** `org.springframework.modulith.NamedInterface`
- **`@Target`:** `PACKAGE`, `TYPE` — 패키지 전체를 열 수도 있고, **타입 하나만** 골라 열 수도 있습니다
- **Javadoc:** <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/NamedInterface.html>

| 속성 | 타입 | 기본값 | 뜻 |
|---|---|---|---|
| `value` | `String[]` | `{}` | 이름. 패키지에 붙이면 기본값은 그 패키지 이름의 마지막 조각. `name` 의 별칭. |
| `name` | `String[]` | `{}` | 위와 같음. `value` 의 별칭. |

배열인 이유는 **한 타입/패키지를 여러 named interface 에 동시에 소속시키기 위해서**입니다(Javadoc). 애노테이션 자체는 `@Repeatable` 이 아닙니다.

### 6-3. 코드 — 패키지 통째로 열기

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/chat/spi/package-info.java
@org.springframework.modulith.NamedInterface("spi")
package com.heattrip.heat_trip_backend.chat.spi;
```

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/chat/spi/ChatNotificationPort.java
package com.heattrip.heat_trip_backend.chat.spi;

public interface ChatNotificationPort {
    void notifyNewMessage(long roomId, long recipientUserId, String preview);
}
```

이 상태의 `chat` 은 공개 표면이 **둘**입니다.

- 이름 없는 기본 표면(unnamed named interface) = `chat` 루트
- `"spi"` = `chat.spi`
- `chat.entity`, `chat.repository` 는 여전히 internal

### 6-4. 코드 — 타입 하나만 열기

패키지를 통째로 열기 싫을 때는 타입에 직접 붙입니다.

```java
package com.heattrip.heat_trip_backend.chat.internal;

import org.springframework.modulith.NamedInterface;

@NamedInterface("spi")
public interface ChatNotificationPort {
    void notifyNewMessage(long roomId, long recipientUserId, String preview);
}
```

### 6-5. `모듈 :: 인터페이스명` 문법

부르는 쪽에서는 **더블 콜론 `::`** 로 표면을 콕 집습니다.

```java
// backend/src/main/java/com/heattrip/heat_trip_backend/care/package-info.java
@org.springframework.modulith.ApplicationModule(
        allowedDependencies = "chat :: spi"
)
package com.heattrip.heat_trip_backend.care;
```

문서 원문:

> "Note how we concatenate the named interface's name `spi` via the double colon `::`. In this setup, code in *inventory* would be allowed to depend on `SomeSpiInterface` and other code residing in the `order.spi` interface, **but not on `OrderManagement`** for example."

즉 위 예시에서 `care` 는 `chat.spi` 는 쓸 수 있지만 **`chat` 루트의 `ChatRoomService` 는 못 씁니다.** 이게 `::` 의 핵심입니다 — **표면을 지정하면 나머지 표면은 닫힙니다.**

전부 열려면 `*` 를 씁니다.

```java
@org.springframework.modulith.ApplicationModule(
        allowedDependencies = "chat :: *"
)
package com.heattrip.heat_trip_backend.group;
```

`::` 를 아예 안 쓰면(`allowedDependencies = "chat"`) 문서 원문은 이렇습니다 — *"For modules without explicitly described dependencies, both the application module root package **and** the SPI one are accessible."* 즉 루트와 named interface 양쪽 다 접근 가능합니다.

> **확인 못 한 것:** 공식 문서 예시는 항상 `"order :: spi"` 처럼 `::` 양옆에 공백을 넣습니다. 공백 없는 `"order::spi"` 도 되는지는 문서에 명시가 없어 **확인하지 못했습니다.** 문서 표기대로 공백을 넣는 편이 안전합니다.

```mermaid
graph LR
    subgraph CHAT["chat 모듈"]
      ROOT["<b>chat</b><br/>기본 표면 · 이름 없음<br/>ChatRoomService …"]
      SPI["<b>chat.spi</b><br/>NamedInterface 'spi'<br/>ChatNotificationPort"]
      INT["<b>chat.entity · chat.repository</b><br/>internal"]
    end

    CW["chatweb<br/>allowedDependencies = 'chat'"]
    CARE["care<br/>allowedDependencies = 'chat :: spi'"]
    GRP["group<br/>allowedDependencies = 'chat :: *'"]

    CW -->|"OK — 루트도 spi 도"| ROOT
    CW -.->|"차단"| INT
    CARE -->|"OK"| SPI
    CARE -.->|"차단 — spi 만 열었으므로<br/>루트가 닫힌다"| ROOT
    GRP -->|"OK"| ROOT
    GRP -->|"OK"| SPI
    GRP -.->|"차단"| INT

    style INT fill:#7f1d1d,color:#fff
    style ROOT fill:#2d6a4f,color:#fff
    style SPI fill:#1e40af,color:#fff
```

**출처**
- Fundamentals — Named Interfaces: <https://docs.spring.io/spring-modulith/reference/fundamentals.html>
- Javadoc `@NamedInterface`: <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/NamedInterface.html>

---

## 7. `ApplicationModules.of(...).verify()` — 무엇을 잡고 무엇을 못 잡는가

### 7-1. 어떻게 부르나

테스트 하나면 끝입니다. **스프링 컨텍스트를 띄우지 않습니다** — `@SpringBootTest` 가 아닙니다. 클래스패스의 `.class` 파일만 읽으므로 빠릅니다.

```java
// backend/src/test/java/com/heattrip/heat_trip_backend/ModularityTest.java
package com.heattrip.heat_trip_backend;

import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;

class ModularityTest {

    static final ApplicationModules MODULES =
            ApplicationModules.of(HeatTripBackendApplication.class);

    @Test
    void 모듈_경계가_지켜진다() {
        MODULES.verify();
    }

    @Test
    void 모듈_구조를_찍어_본다() {
        MODULES.forEach(System.out::println);
    }
}
```

FQN 을 헷갈리기 쉽습니다. 애노테이션은 `org.springframework.modulith` 바로 아래인데, 모델 API 는 **`org.springframework.modulith.core.ApplicationModules`** 입니다.

`forEach` 출력은 이런 모양입니다(문서 예시).

```
## example.order ##
> Logical name: order
> Base package: example.order
> Spring beans:
  + ….OrderManagement
  o ….internal.SomeInternalComponent
```

`+` 가 public, `o` 가 package-private 입니다.

### 7-2. 검사하는 것 — 딱 셋

문서가 나열하는 규칙 전부입니다 ([Verifying Application Module Structure](https://docs.spring.io/spring-modulith/reference/verification.html)).

1. **모듈 수준에 순환이 없을 것** — *"No cycles on the application module level — the dependencies between modules have to form a directed acyclic graph."* **모듈(최상위 패키지) 단위**의 순환입니다. 한 모듈 안쪽 클래스들의 순환은 대상이 아닙니다.
2. **다른 모듈은 API 패키지를 통해서만** — *"all references to types that reside in application module internal packages are rejected."* `Type.OPEN` 모듈의 내부는 예외입니다.
3. **(선택) 명시한 의존만** — `allowedDependencies` 를 적어 뒀다면 거기 없는 의존은 거부됩니다.

```mermaid
sequenceDiagram
    participant T as ModularityTest (평범한 JUnit)
    participant AM as ApplicationModules
    participant AU as ArchUnit (바이트코드 스캔)
    participant CP as build/classes/java/main

    T->>AM: of(HeatTripBackendApplication.class)
    Note over AM: SpringBootApplication 이 붙은 클래스의<br/>패키지를 메인 패키지로 잡는다
    AM->>AU: 그 패키지 아래 .class 를 전부 읽어라
    AU->>CP: 바이트코드 스캔
    CP-->>AU: JavaClasses
    AU-->>AM: 타입 · 참조 그래프
    Note over AM: 직속 하위 패키지 20개를 모듈 20개로 분해<br/>package-info 의 애노테이션을 반영
    T->>AM: verify()
    AM->>AM: 규칙 1 — 모듈 그래프에 순환이 있는가
    AM->>AM: 규칙 2 — 남의 internal 패키지를 찔렀는가
    AM->>AM: 규칙 3 — allowedDependencies 밖을 불렀는가
    AM-->>T: Violations 를 모아 한 번에 예외
    Note over T,CP: 여기 어디에도 ApplicationContext 가 없습니다
```

### 7-3. 위반을 걸러 내며 점진 도입하기

`verify()` 는 위반이 있으면 예외를 던집니다. 한 번에 다 못 고칠 때는 `detectViolations()` 로 목록을 받아 거릅니다.

```java
@Test
void 아직_정리_못_한_모듈은_빼고_검사한다() {
    ApplicationModules.of(HeatTripBackendApplication.class)
            .detectViolations()
            .filter(violation -> !violation.getMessage().contains("tour"))
            .throwIfPresent();
}
```

특정 패키지를 아예 그래프에서 빼는 방법도 있습니다.

```java
ApplicationModules.of(
        HeatTripBackendApplication.class,
        com.tngtech.archunit.core.domain.JavaClass.Predicates
                .resideInAPackage("com.heattrip.heat_trip_backend.config"))
    .verify();
```

패턴 문법은 `com.example.db` 는 그 패키지만, `com.example.db..` 는 하위 포함, `..example..` 은 이름에 `example` 이 들어간 모든 위치입니다. 여기서 **ArchUnit 타입이 API 시그니처에 그대로 드러납니다** — Spring Modulith 가 ArchUnit 위에 얹힌 층이라는 증거입니다.

### 7-4. 못 잡는 것 — 여기가 제일 중요합니다

문서에 "이건 못 잡는다" 라는 목록은 없습니다. **아래는 도구의 동작 방식에서 따라 나오는 제 결론이지 문서 인용이 아닙니다.**

**(가) 타입 참조가 아닌 결합은 안 보입니다.**
ArchUnit 은 바이트코드의 **타입 참조 그래프**를 봅니다. 그래서 이런 것은 그래프에 나타나지 않습니다.
- 리플렉션, 문자열 빈 이름, SpEL
- **DB 테이블 공유** — `bookmark` 가 `curation` 의 테이블을 네이티브 쿼리로 직접 읽어도 자바 타입 참조가 없으니 통과합니다. MySQL 하나를 스무 개 패키지가 나눠 쓰는 우리 저장소에서는 **이게 가장 큰 구멍**입니다.
- HTTP 로 자기 자신을 호출해 우회하는 경우

**(나) 모듈 안쪽 층 규약은 안 봅니다.**
[패키지 구조 규약](package-conventions.md) 가 정한 `controller → service → repository` 방향이나 `api/application/domain/infrastructure` 순서를 기본 규칙은 검사하지 않습니다. `VerificationOptions` 에 jMolecules 규칙을 얹거나 ArchUnit 테스트를 따로 써야 합니다.

**(다) "죽은 공개 표면" 은 안 봅니다.**
Modulith 는 "루트 타입은 공개다" 라고 정의할 뿐, **그 공개 타입을 실제로 아무도 안 부르는지**는 묻지 않습니다.

**(라) 우리 `ChatBoundaryArchitectureTest` 를 대체하지 않습니다.**
그 테스트의 Javadoc 이 ArchUnit 을 넣지 않은 이유를 이렇게 적어 뒀습니다 — *"ArchUnit 은 **바이트코드**만 본다. §C 의 쿼리 문자열도 §D 의 `mysql/init/01_schema.sql` 도 바이트코드에 없다."* Modulith 도 바이트코드를 보므로 **같은 한계를 그대로 물려받습니다.** 쿼리 문자열 안의 JOIN 과 정본 SQL 스키마의 FK·UNIQUE 는 Modulith 로 못 잡습니다.

정리하면 이렇습니다. **Modulith 는 스무 개 모듈 전체에 얇게 깔리는 그물이고, 우리 chat 테스트는 한 모듈에 두껍게 걸린 그물입니다.** 하나가 다른 하나를 대신하지 않습니다.

**출처**
- Verifying Application Module Structure: <https://docs.spring.io/spring-modulith/reference/verification.html>
- Javadoc `ApplicationModules`: <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/core/ApplicationModules.html>
- 우리 저장소: `backend/src/test/java/com/heattrip/heat_trip_backend/chat/ChatBoundaryArchitectureTest.java` — "ArchUnit 을 넣지 않은 이유" 절

---

## 8. `Documenter` — 모듈 문서를 자동으로 뽑기

### 8-1. 무엇이 나오나

7장과 **같은 모듈 모델**에서 다이어그램과 표를 뽑습니다. 아티팩트는 `spring-modulith-docs` 이고 스코프가 `test` 라 **운영 클래스패스에 안 올라갑니다.**

```java
// backend/src/test/java/com/heattrip/heat_trip_backend/DocumentationTest.java
package com.heattrip.heat_trip_backend;

import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;
import org.springframework.modulith.docs.Documenter;

class DocumentationTest {

    static final ApplicationModules MODULES =
            ApplicationModules.of(HeatTripBackendApplication.class);

    @Test
    void 문서를_뽑는다() {
        new Documenter(MODULES)
                .writeModulesAsPlantUml()            // 전체 모듈 다이어그램
                .writeIndividualModulesAsPlantUml()  // 모듈별 다이어그램
                .writeModuleCanvases()               // 모듈 캔버스 표
                .writeAggregatingDocument();         // 위를 묶는 문서
    }

    @Test
    void 한_번에_다_뽑기() {
        new Documenter(MODULES).writeDocumentation();   // 위 넷을 한 번에
    }
}
```

FQN 은 `org.springframework.modulith.docs.Documenter` 입니다.

### 8-2. 어디에 무슨 파일이 생기나

기본 출력 폴더는 **빌드 폴더 아래 `spring-modulith-docs`** 입니다. Gradle 이면 `backend/build/spring-modulith-docs/` 가 됩니다.

| 파일 | 내용 |
|---|---|
| `components.puml` | 전체 모듈 C4 컴포넌트 다이어그램 (PlantUML) |
| `module-{모듈명}.puml` | 모듈별 다이어그램. 우리면 `module-chat.puml` 같은 것 |
| `module-{모듈명}.adoc` | 모듈 캔버스 (Asciidoc 표) |
| `all-docs.adoc` | 위를 전부 링크하는 묶음 문서 |

`.puml` 은 [PlantUML](https://plantuml.com) 소스입니다 — 그림이 아니라 텍스트라서 git diff 가 읽힙니다. **C4** 는 소프트웨어 구조를 System / Container / Component / Code 4단계로 그리는 표기법이고, Modulith 는 그중 **Component** 레벨을 그립니다. 순수 UML 컴포넌트 다이어그램으로 바꾸려면:

```java
new Documenter(MODULES)
        .writeModulesAsPlantUml(
                Documenter.DiagramOptions.defaults()
                        .withStyle(Documenter.DiagramOptions.DiagramStyle.UML));
```

### 8-3. 모듈 캔버스가 무엇인가

**모듈 하나를 한 장짜리 표로 요약한 것**입니다. 행 구성은 이렇습니다.

| 행 | 내용 |
|---|---|
| Base package | 그 모듈의 베이스 패키지 |
| Spring components | 빈들을 성격별로 묶어 나열 (Services, Repositories, Event listeners, Configuration properties, Others) |
| Aggregate roots | 리포지토리를 가진 엔티티, 또는 jMolecules 로 명시한 것 |
| Published events | `@DomainEvent` 이거나 `DomainEvent` 를 구현한 타입 |
| Events listened to | `@EventListener`, `@TransactionalEventListener`, `@DomainEventHandler`, `ApplicationListener` 빈에서 수집 |
| Properties | 그 모듈이 노출하는 스프링 설정 프로퍼티 |

여기에 Javadoc 설명까지 넣으려면 `spring-modulith-apt` 라는 애노테이션 프로세서가 필요합니다 — `spring-modulith-starter-core` 에 이미 들어 있습니다.

> **주의:** 저 파일들은 `build/` 아래에 생기므로 기본적으로 git 에 안 올라갑니다. 저장소에 커밋해 두고 싶으면 출력 폴더를 옮겨야 합니다. 문서가 출력 폴더를 바꾸는 API 의 존재를 언급하는데, **정확한 메서드 시그니처는 제가 확인하지 못했습니다.** 쓰기 전에 Javadoc 을 직접 보셔야 합니다.

**출처**
- Documenting Application Modules: <https://docs.spring.io/spring-modulith/reference/documentation.html>
- Javadoc `Documenter`: <https://docs.spring.io/spring-modulith/docs/current/api/org/springframework/modulith/docs/Documenter.html>

---
