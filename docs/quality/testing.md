# 테스트 정책 — 무엇을 어디까지 테스트하는가

> 2026-12-10 에 깃헙 이슈 [#21](https://github.com/sanghyunbang/pawloop/issues/21) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 테스트 방침이 바뀌면 이 본문을 고칩니다.
> 규약: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · 로드맵: [#20](https://github.com/sanghyunbang/pawloop/issues/20) · CI 구축: [#22](https://github.com/sanghyunbang/pawloop/issues/22)

무엇을 테스트하고, 무엇을 **테스트하지 않고**, 커버리지를 어디까지 요구하는지를 정합니다. 새 이슈의 완료 조건에 테스트 항목을 쓸 때 여기를 기준으로 씁니다.

---

## 1. 지금 상태 — 2026-08-29 갱신

| | 처음(2026-08 초) | 지금 |
|:---|:---|:---|
| 백엔드 JaCoCo | ✅ 설정됨 | ✅ 설정됨 |
| 백엔드 커버리지 **하한선** | ❌ 없음. 0%여도 통과 | ✅ `OAuth/**`·`user/**` 에 **0.80** (CI 강제) |
| 백엔드 테스트 | 11개 파일. **OAuth 경로 0건** | **130건 · skipped 0.** `OAuth`·`user` 라인 **83.3%** |
| 프론트 테스트 | **1개 — 그리고 실패합니다** | **60건 전부 통과** |
| CI | ❌ 워크플로 자체가 없음 | ✅ [#22](https://github.com/sanghyunbang/pawloop/issues/22) · PR마다 자동. `main` 브랜치 보호 |
| MySQL 전용 테스트 | ❌ `@Tag("mysql")` 로 제외 | ✅ [#26](https://github.com/sanghyunbang/pawloop/issues/26) · Testcontainers 로 실제 MySQL 8.0 |

> [!IMPORTANT]
> **하한을 0.80 으로 올렸습니다** ([PR #43](https://github.com/sanghyunbang/heattrip/pull/43), 2026-08-29). 3장이 정한 목표치와 게이트가 이제 같은 값입니다.
>
> 게이트가 실제로 무는지 확인했습니다 — `CustomOAuth2UserServiceTest` 를 통째로 지우자 `lines covered ratio is 0.70, but expected minimum is 0.80` 으로 `BUILD FAILED` 입니다. 하한이 0.17 이었다면 그대로 통과했을 상태입니다.

<details>
<summary>처음에 무엇이 마이너스였나 (해소됨 — 이력)</summary>

`app/test/widget_test.dart` 는 Flutter 가 프로젝트 생성 시 넣어주는 **카운터 앱 템플릿**이 그대로 남은 것이었습니다. `HeatTrip()` 을 띄우고 `find.text('0')` 을 찾는데 이 앱에는 그런 화면이 없어서, 프론트의 유일한 테스트가 항상 실패했습니다.

```
00:00 +0 -1: Counter increments smoke test [E]
Test failed.
```

그래서 첫 할 일은 "테스트를 늘리는 것"이 아니라 **"`flutter test` 를 초록으로 만드는 것"** 이었습니다. [#22](https://github.com/sanghyunbang/pawloop/issues/22) 에서 이 템플릿을 지우고 `v2/domain/pet.dart` 의 실제 도메인 테스트로 대체했습니다.

</details>

---

## 2. 무엇을 테스트하는가

### 반드시 테스트하는 것

| 대상 | 왜 |
|:---|:---|
| **되돌아오면 치명적인 버그** | 한 번 고친 버그는 테스트로 고정합니다. 예: 소셜 토큰으로 `/auth/me`가 200인가 |
| **분기가 있는 도메인 로직** | 조건이 둘 이상이면 각 갈래를 테스트합니다 |
| **보안 경계** | 인증·인가·토큰 수명·폐기. **정상 경로보다 실패 경로를 더 촘촘히** |
| **계약과의 정합** | 응답이 [`openapi.yaml`](https://github.com/sanghyunbang/heattrip/blob/main/docs/api/openapi.yaml)의 스키마와 같은 모양인가 |
| **경계값** | null·빈 문자열·0·만료 직전/직후 |
| **외부 응답의 변형** | 카카오가 이메일을 안 줄 때처럼, 공급자 응답이 다를 수 있는 경우 |

### 테스트하지 않는 것

| 대상 | 왜 |
|:---|:---|
| 프레임워크 동작 | Spring이 `@Autowired`를 하는지, `go_router`가 라우팅하는지는 그쪽의 책임입니다 |
| Lombok·getter/setter | 값을 넣고 빼는 것만 확인하는 테스트는 가치가 없습니다 |
| 순수 레이아웃 | 위젯의 픽셀 위치·색상. 바뀌면 테스트만 깨지고 버그는 못 잡습니다 |
| 외부 서비스 실호출 | 카카오·구글·KTO 실서버. **테스트는 네트워크 없이 돌아야 합니다** |
| 실기기 동작 | 딥링크 복귀, 카메라, GPS. 자동화 불가 — **수동 체크리스트**로 관리합니다 |

> [!NOTE]
> 자동화할 수 없는 것은 이슈의 완료 조건에 **"실기기에서 수동 확인"** 이라고 명시합니다. 숨기지 않습니다. [`docs/quality/test-checklist.md`](https://github.com/sanghyunbang/heattrip/blob/main/docs/quality/test-checklist.md)에 수동 항목이 있습니다.

---

## 3. 커버리지 — 전역 숫자를 쓰지 않습니다

**전역 80% 같은 목표는 이 저장소에서 첫날부터 실패합니다.** 레거시 코드가 많고, 그걸 다 덮으려다 의미 없는 테스트만 늘어납니다.

대신 **범위를 좁혀서** 겁니다.

| 범위 | 라인 커버리지 하한 | 근거 |
|:---|:---:|:---|
| `OAuth/**` · `user/**` (백엔드 인증) | **80%** | 보안 경계. 회귀가 치명적 |
| 이번 마일스톤에서 **새로 만든** 클래스 | **80%** | 새 코드는 처음부터 덮습니다 |
| 나머지 백엔드 | 하한 없음 | 손대면서 올립니다 |
| 프론트 전체 | 하한 없음 (측정만) | 위젯 테스트의 비용/효용이 낮아 강제하지 않습니다 |

측정은 백엔드 `jacocoTestCoverageVerification`, 프론트 `flutter test --coverage`(lcov).

**커버리지 숫자보다 중요한 것**: 그 테스트가 **회귀를 실제로 막는가**. 아래 4장을 보세요.

---

## 3.5 검증 깊이 — 위험한 것에만 깊게 (2026-08-29 신설)

**기능 구현이 먼저입니다.** M4까지 실기능을 다 올리는 것이 목표이고, 일부 기능에 매몰돼서 전체가 늦어지는 것이 지금 가장 큰 위험입니다. 그래서 **검증의 깊이를 위험도에 맞춰 나눕니다.**

### 절대 양보하지 않는 것

깊이와 **무관하게** 모든 작업이 지켜야 합니다. 아래는 "얕게"의 대상이 아닙니다.

| | |
|:---|:---|
| **테스트 코드** | 새 코드는 테스트와 함께 들어옵니다. 커버리지 게이트(3장)가 강제합니다 |
| **회귀 증명** | 되돌려서 빨간불을 본 증거(4장). 이게 없으면 테스트가 아무것도 보장하지 않습니다 |
| **CI 초록** | 예외 없습니다 |
| **SOLID·유연성** | 단일 책임, 확장 지점. "나중에 리팩터링"은 오지 않습니다 |
| **에러 가능성** | null·경계값·실패 경로. 500이 나오는 경로를 남기지 않습니다 |

### 깊게 — 적대적 검증 3렌즈 + 수정 + 재검증

**대상**: 보안 경계 · 인증/인가 · 토큰 · 결제 · 개인정보 · 마이그레이션 · 임계 경로

현재 해당: **[#9](https://github.com/sanghyunbang/pawloop/issues/9)**(Refresh Token) · **[#14](https://github.com/sanghyunbang/pawloop/issues/14)**(OAuth 하드닝) · 그 외 `type/security` 라벨이 붙은 것

절차: 설계(필요시 복수안) → 구현 → 적대적 검증(정확성/보안경계/완결성) → 수정 → 재검증

이 깊이를 쓴 근거: #7에서 **사후 검증 블록을 통째로 지워도 6건이 전부 초록불이던 가짜 잠금**을 재검증이 잡았고, [#5](https://github.com/sanghyunbang/pawloop/issues/5) 설계에서 **이슈 본문의 사실 오류 3건**(소비처 개수, 죽은 코드, 401이 실제로는 500)이 나왔습니다. 얕게 갔으면 전부 놓쳤습니다.

### 얕게 — 구현 + 자체 검증

**대상**: 문서 · 설정 · UI · 기능 추가 · 리팩터링 (위 목록에 없는 전부)

절차: 구현 → 자체 회귀 증명 → CI. 적대적 검증 단계를 건너뜁니다.

**대신 반드시 기록합니다.** → **[얕게 검증한 항목](shallow-verification.md)**

### 기록 없는 생략은 생략이 아니라 은폐입니다

얕게 간 작업은 **무엇을 안 봤는지**를 #45에 남깁니다. "검증을 생략했다"가 아니라 **"이 축은 M4 이후에 다시 본다"** 로 적습니다.

M4(기능 구현 완료) 시점에 #45를 열어서 누적된 항목을 한 번에 훑습니다. 그때가 되면 코드가 안정되어 있어서 검증 비용도 지금보다 쌉니다.

---

## 4. 완료 조건(DoD)에 테스트를 쓰는 법

완료 조건의 원칙 — "누가 읽어도 참·거짓을 판정할 수 있는 문장" — 을 테스트에도 적용합니다.

| ❌ 이렇게 쓰지 말고 | ✅ 이렇게 |
|:---|:---|
| 테스트를 추가한다 | `JWTProviderTest`에 만료 계산 테스트가 있고 `./gradlew test`가 통과한다 |
| 커버리지를 높인다 | `OAuth` 패키지 라인 커버리지가 80% 이상이다 |
| 엣지 케이스를 다룬다 | 이메일이 null인 카카오 응답으로 사용자 생성이 성공하는 테스트가 있다 |

### 가장 좋은 형태 — 회귀 방어를 검증하는 문장

```
JWTProvider의 만료 상수를 다시 하드코딩된 큰 값으로 되돌리면 테스트가 실패한다.
CustomOAuth2UserService에서 이메일 null 처리를 되돌리면 테스트가 실패한다.
RT 재사용 감지를 제거하면 테스트가 실패한다.
```

이건 "테스트가 있다"가 아니라 **"테스트가 실제로 그 버그를 잡는다"** 를 보증합니다. 테스트를 쓴 뒤 **일부러 코드를 되돌려 빨간불을 확인**하고 다시 되돌리세요. 이 확인을 안 하면 아무것도 검증하지 않는 테스트가 통과하고 있을 수 있습니다.

---

## 5. 백엔드 규약

**스택.** JUnit 5 + Mockito + AssertJ + `spring-boot-starter-test` + `spring-security-test` + **Testcontainers**(MySQL 8).

> ⚠️ **H2 는 없습니다.** [#49](https://github.com/sanghyunbang/pawloop/issues/49) 에서 걷어냈고 `build.gradle` 에 "다시 넣지 말 것" 주석을 달아 뒀습니다. H2 로는 통과하는데 MySQL 에서는 깨지는 케이스가 실제로 있었습니다(FULLTEXT `innodb_ft_min_token_size`, ENUM, 방언 차이). 통합 테스트는 **전부 실 MySQL** 이고, `IntegrationTestsRunOnMySqlTest` 가 (a) 살아 있는 `DatabaseMetaData` 가 MySQL 8 이라고 답하는지, (b) `innodb_ft_min_token_size == 2` 인지, (c) `AbstractMySqlIntegrationTest` 를 상속하지 않은 `@SpringBootTest`/`@DataJpaTest` 클래스가 있는지를 매번 확인합니다.

**계층별 방식**

| 계층 | 방식 |
|:---|:---|
| 서비스·컴포넌트 | `@ExtendWith(MockitoExtension.class)` + `@Mock`/`@InjectMocks`. 스프링 컨텍스트를 띄우지 않습니다 |
| 컨트롤러 | `@WebMvcTest` + `MockMvc`. 응답 스키마와 상태 코드를 검증 |
| 저장소 | `@DataJpaTest` + **실 MySQL**(Testcontainers). 파생 쿼리·제약(UNIQUE 등) 검증. `AbstractMySqlIntegrationTest` 를 상속합니다 |
| 통합 | `@SpringBootTest`는 **꼭 필요할 때만.** 느립니다 |

**네이밍** — 기존 `AuthControllerTest` 방식을 따릅니다.

```java
@Test
@DisplayName("로그인 API는 서비스가 반환한 JWT를 그대로 응답한다")
void login_returnsTokenFromService() { ... }
```

메서드명은 `대상_기대결과`(영문), `@DisplayName`은 **한국어 완결 문장**. 리포트에서 한국어만 읽어도 무엇을 보장하는지 알 수 있어야 합니다.

**단언은 AssertJ** (`assertThat(...)`). JUnit의 `assertEquals`를 섞지 않습니다.

### 스프링 컨텍스트는 세어 가며 늘립니다 (2026-08-30 측정)

**애너테이션이 한 글자라도 다르면 컨텍스트 캐시 키가 갈라져 스프링이 한 번 더 뜹니다.** `@TestConfiguration`·`@MockBean`·`@TestPropertySource` 하나만 붙어도 그렇습니다. 지금 **6개**가 뜹니다.

| # | 무엇이 갈랐나 | 대표 클래스 |
|:---:|:---|:---|
| 1 | `@SpringBootTest` 단독 | `HeatTripBackendApplicationTests` · `OAuth2LoginFailureRedirectTest` |
| 2 | `SpringApplicationBuilder` 로 앱을 직접 띄움 | `JWTProviderSecretValidationTest` |
| 3 | `+ @TestConfiguration` (시험용 컨트롤러) | `GlobalExceptionHandlerStatusTest` |
| 4 | `+ @AutoConfigureMockMvc` | `AuthEndpointAuthorizationTest` · `AuthMeIntegrationTest` · `GeneratedOpenApiSpecTest` · `ScheduleWriteBoundaryIntegrationTest` · `IntegrationTestsRunOnMySqlTest` |
| 5 | `+ @TestPropertySource` · `addFilters = false` | `ExploreSearchSqlLogTest` |
| 6 | `@DataJpaTest` | `UserRepositoryTest` · `PlaceSanitizeJpaTest` |

4번이 5개 클래스를 한 컨텍스트로 묶고 있습니다 — **새 통합 테스트는 이 애너테이션 조합을 글자 그대로 맞추는 것이 기본값**입니다.

다르게 해야 한다면 **왜 갈라야 하는지 클래스 javadoc 에 남깁니다.** 예를 들어 3번은 시험용 컨트롤러를 등록해야 해서 갈라졌고, 그걸 `src/test` 의 일반 `@RestController` 로 만들면 모든 컨텍스트에 `/__probe/*` 가 노출되어 `GeneratedOpenApiSpecTest` 의 계약 단언을 흔듭니다. 근거가 있으면 늘려도 됩니다 — 세지 않고 늘리는 것이 문제입니다.

측정 방법: 컨텍스트마다 Hikari 풀이 새로 생깁니다.
```bash
grep -ho "HikariPool-[0-9]* - Starting" build/test-results/test/*.xml | sort -u
```

**"하지 않았음"을 검증할 때는 `verify`.** 예: 로그아웃이 RT를 실제로 지우는지 → `verify(refreshTokenRepository).deleteByTokenHash(...)`.

---

## 6. 프론트 규약

**스택.** `flutter_test`만 있습니다. **`mockito`는 없고, 지금은 필요하지 않습니다** — `http` 패키지에 `package:http/testing.dart`의 `MockClient`가 들어 있어 추가 의존성 없이 HTTP를 흉내낼 수 있습니다.

```dart
final client = MockClient((req) async {
  if (req.url.path == '/auth/me') return http.Response('{"id":1}', 401);
  return http.Response('{}', 200);
});
```

**우선순위**

| 순위 | 대상 | 이유 |
|:---:|:---|:---|
| 1 | **순수 함수·파서** | 콜백 URL 파싱, 거리 계산, DTO 매핑. 싸고 잘 깨집니다 |
| 2 | **HTTP 계층** | `AuthedClient`의 401 → 갱신 → 재시도, single-flight. `MockClient`로 검증 |
| 3 | **상태 전이** | `AuthState`의 상태 머신 |
| 4 | 위젯 | 렌더·탭 정도만. 픽셀은 안 봅니다 |

**절대 하지 않는 것** — 실제 네트워크 호출. 테스트는 비행기 모드에서도 통과해야 합니다.

---

## 7. 테스트 파일 위치

```
backend/src/test/java/com/heattrip/heat_trip_backend/
  └ <프로덕션과 같은 패키지 구조>/<클래스명>Test.java

app/test/
  ├ features/…       프로덕션 lib/ 구조를 거울처럼
  └ core/…
```

프로덕션 코드와 **같은 경로**에 둡니다. `MyService.java` → `MyServiceTest.java`.

---

## 8. CI와의 관계

**이 정책은 CI 없이는 지켜지지 않습니다.** 사람이 매번 기억해서 돌리지 않기 때문입니다.

CI가 PR마다 자동으로 돌려야 하는 것:

```
./gradlew test          백엔드 테스트 + JaCoCo
flutter analyze         정적 분석 (에러 0건 유지)
flutter test            프론트 테스트
```

**CI는 #22에서 구축을 마쳤습니다.** PR을 올리면 자동으로 돕니다.

- 경로 필터로 잡을 나눠서, 백엔드만 바꾼 PR은 프론트 잡을 건너뜁니다
- 저장소의 다른 폴더를 읽는 테스트는 그 폴더만 바꾼 PR 에서도 돌아야 합니다.
  - 서버 쪽: 서버 테스트가 `backend/` 바깥 파일을 읽으면 그 경로를 `backend/build.gradle` 의 test 입력으로 선언하고, `ci.yml` 의 백엔드 경로 필터에도 더합니다. 그 파일이 바뀌면 서버 테스트 전체가 돕니다. 선언이 없으면 그 파일만 바뀌었을 때 test 가 지난 결과를 꺼내 쓰고, 필터에 없으면 잡이 아예 켜지지 않습니다. 둘이 어긋나면 `BackendCiWatchesTestInputsTest` 가 실패합니다([#908](https://github.com/sanghyunbang/pawloop/issues/908)). 예전의 `문서 — 계약 테스트`([#113](https://github.com/sanghyunbang/pawloop/issues/113))는 넷만 돌려서 이 방식으로 바꿨습니다
  - 앱 쪽: `문서 — 앱 테스트`([#904](https://github.com/sanghyunbang/pawloop/issues/904))가 그 일을 합니다. 앱 테스트가 앱 바깥 파일을 읽을 때는 `'../docs/...'` 처럼 상대 경로 문자열로 적습니다 — CI 가 그 문자열로 돌릴 테스트를 찾습니다
- `main`은 브랜치 보호가 걸려 있고 `CI 통과` 검사가 필수입니다. **직접 push할 수 없습니다**
- 커버리지 게이트는 `OAuth/**`·`user/**`에만 걸려 있고 하한은 **0.80** 입니다(실측 83.3%). 하한 이력과 근거는 `backend/build.gradle` 의 주석에 남아 있습니다 — 올릴 때는 근거를 남기고, **내리는 것은 금지**입니다
- 백엔드 테스트는 이제 **Docker 를 요구합니다**([#26](https://github.com/sanghyunbang/pawloop/issues/26)). Actions `ubuntu-latest` 는 기본 탑재라 CI 는 문제없고, 로컬에서는 Docker 가 떠 있어야 `./gradlew test` 가 돕니다

> [!NOTE]
> **하한이 0.80 이므로 이제 `OAuth/**`·`user/**` 에 테스트 없는 코드를 넣으면 PR 이 막힙니다.** 그게 의도한 동작입니다 — 인증 코드는 테스트와 함께 들어와야 합니다.
>
> 여유가 3.3%p 뿐입니다(실측 83.3%). 이 두 패키지를 크게 건드리는 작업([#5](https://github.com/sanghyunbang/pawloop/issues/5)·[#9](https://github.com/sanghyunbang/pawloop/issues/9)·[#13](https://github.com/sanghyunbang/pawloop/issues/13))은 테스트를 함께 쓰지 않으면 바로 빨간불입니다.
>
> 이력: `0.17` 2026-08 도입([#22](https://github.com/sanghyunbang/pawloop/issues/22), 당시 실측 17.2%) → `0.80` 2026-08-29([#43](https://github.com/sanghyunbang/heattrip/pull/43), [#7](https://github.com/sanghyunbang/pawloop/issues/7)·[#26](https://github.com/sanghyunbang/pawloop/issues/26) 으로 83.3% 달성 후).

---

## 9. 예외를 두는 경우

테스트를 못 쓰거나 안 쓰는 경우가 있습니다. 그때는 **이슈나 PR에 이유를 남깁니다.**

- 실기기·실단말 동작 (딥링크 복귀, GPS, 카메라) → 수동 체크리스트로
- 외부 공급자 실응답에 의존 → 고정된 응답 fixture로 대체하고, 실응답 확인은 수동
- 프로토타입/스파이크 코드 → 정식 편입 시점에 테스트를 붙입니다

**"시간이 없어서"는 이유가 아닙니다.** 그건 나중에 몇 배로 돌아옵니다.

---

## 바꾸고 싶다면

이 정책이 현실과 안 맞으면 **이 이슈 본문을 고치고** 코멘트로 무엇을 왜 바꿨는지 남깁니다. 규칙 때문에 일이 느려지면 그 규칙이 잘못된 것입니다.
