# 작업 루틴 — 이슈를 시작할 때 읽고, 끝낼 때 대조하는 것

> 2026-12-10 에 깃헙 이슈 [#93](https://github.com/sanghyunbang/pawloop/issues/93) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> **이슈를 시작할 때 이 문서를 먼저 열고, 끝낼 때 다시 열어 대조합니다.**

## 왜 만들었나

M2.6 을 진행하는 동안 이슈 다섯 개([#74](https://github.com/sanghyunbang/pawloop/issues/74) · [#75](https://github.com/sanghyunbang/pawloop/issues/75) · [#76](https://github.com/sanghyunbang/pawloop/issues/76) · [#78](https://github.com/sanghyunbang/pawloop/issues/78) · [#79](https://github.com/sanghyunbang/pawloop/issues/79))를 지나면서 `chat` · `chatweb` 패키지 구조가 무너졌는데 저는 그걸 한 번도 보지 못했습니다. 매번 `git diff --stat` 과 테스트 개수만 확인했고, **결과 트리를 눈으로 본 적이 없습니다.**

폴더를 직접 열어 보고서야 드러났습니다.

```
chat/       루트에 16개 파일이 평평하게      chatweb/  루트에 12개
  ChatRoomService  ChatMessageSender          ChatRoomController
  ChatLimits       InviteCodeGenerator        ChatInviteController
  ChatErrorCode    ChatLimitViolationException  ChatSendRequest / ChatReadRequest
  Chat*View × 8                               Chat*Response × 3
  └ entity/  repository/   ← 하위 패키지는 이 둘뿐

vs.  user/  care/  group/  bookmark/  →  controller/ service/ repository/ entity/ dto/
```

서비스 · 예외 · 상수 · 뷰 DTO 가 한 폴더에 섞여 있고, 컨트롤러 · 요청 DTO · 응답 DTO 도 한 폴더입니다. 다른 도메인은 전부 계층별로 나뉘어 있는데 채팅만 다릅니다.

## 원인 세 가지 — 전부 제 쪽입니다

**1. 경계 테스트를 범인으로 지목했는데, 세어 보니 아니었습니다.**
처음에 `ChatBoundaryArchitectureTest.java:578` 의 `Files.list(root)` 가 `chat` 을 평평하게 만들었다고 적었습니다. 주석을 걷어내고 chat 밖 main 소스에서 실제 참조를 세어 봤습니다.

| 밖에서 부름 (12) | 아무도 안 부름 (4) |
|---|---|
| `ChatRoomService`(6) · `ChatRoomView`(4) · `ChatMessageView`(3) · `ChatLimitViolationException`(2) · `ChatMemberView`(2) · `ChatMessagePageView`(2) · `ChatRoomSummaryView`(2) · `ChatInviteView` · `ChatJoinResult` · `ChatMessageSender` · `ChatMessageSendResult` · `ChatReadView` | `ChatErrorCode` · `ChatLimits` · `FixedChatLimits` · `InviteCodeGenerator` |

**16개 중 12개는 진짜 공개 API 라 루트에 있는 게 맞습니다.** 이 규칙은 Spring Modulith 의 advanced arrangement 와 같은 모양입니다 — 베이스 패키지가 API, 하위는 internal. 게이트는 의도대로 동작합니다.

내려도 되는 건 4개뿐이고, 그건 게이트 탓이 아니라 **제가 정리를 안 한 것**입니다. 그리고 **`chatweb` 은 게이트가 아예 없는데도 12개가 평평합니다** — 여기는 변명거리조차 없습니다.

원인을 밖(테스트)에 두려던 게 틀렸습니다. 세어 보고 나서야 알았고, 그래서 이 이슈의 마무리 체크리스트에 **"세어 본다"** 가 들어갑니다.

**2. 규약은 있었는데 제가 안 읽었습니다.**
처음에 "저장소에 패키지 규약이 없어서 대조할 기준이 없었다" 고 적었는데 **틀렸습니다.** 확인해 보니 있습니다.

- `docs/architecture/backend-implementation-guide.md:64` — "각 리소스 패키지 하위: `controller/ · service/ · repository/ · entity/ · dto/` (social 패키지가 표준 예시)."
- `docs/architecture/backend-structure.md` 244줄이 패키지별 구조를 서술합니다.

기준이 없던 게 아니라 **기준을 안 펴 본 것**이라 더 나쁩니다. 그래서 이 이슈의 시작 전 체크리스트에 "읽는다" 가 먼저 옵니다.

**그리고 그 문서를 잠그는 게이트가 없습니다.** `DocDriftTest.java:60-66` 이 읽는 문서는 `roadmap.md` · `implementation-status.md` · `schema.md` · `erd.md` · `openapi.yaml` 다섯뿐이고 `backend-structure.md` 는 목록에 없습니다. 그 결과 **`care` · `group` · `chat` · `chatweb` · `llm` 다섯 패키지가 그 문서에 단어 하나도 안 나오는데** 아무도 빨간불을 못 봤습니다(`grep -cw` 전부 0). [아키텍처 원칙](../architecture/principles.md) 에 패키지 구조 항목이 빠진 것은 맞지만, 진짜 구멍은 **문서가 코드와 갈려도 아무도 안 보는 것**이었습니다.

**3. 결과를 안 봤습니다.**
`tests 588 / 0 failures` 는 구조에 대해 아무 말도 하지 않습니다. 초록불은 트리가 망가진 것을 잡아 주지 않습니다.

---

## 시작 전 — 읽습니다

- [ ] **[문서 지도](../README.md)** — 일하는 순서와 문서의 자리. 그 기능의 [명세](../specs/README.md)도 함께. 이 저장소의 라벨 · 칸 값은 [#4](https://github.com/sanghyunbang/pawloop/issues/4)
- [ ] **[테스트 정책](testing.md)** — 어디까지 테스트하는가
- [ ] **[아키텍처 원칙](../architecture/principles.md)** — 다중 인스턴스 · 외부 호출 · 경계 · 동시성
- [ ] **[패키지 구조 규약](../architecture/package-conventions.md)** — 어느 계층에 무엇을 두는가
- [ ] **[Spring Modulith 개념](../architecture/modulith-concepts.md)** — `@ApplicationModule` · `@NamedInterface` 가 무엇인가. **모듈 경계를 건드리는 작업이면 반드시**
- [ ] **[Spring Modulith 적용 분석](../architecture/modulith-adoption.md) Modulith 우리 저장소 적용** — 실측 · 모듈 분류 · 단계별 계획
- [ ] **[ADR-0012](../adr/decision-log.md#adr-0012--모듈-경계는-spring-modulith-의-구조-검사만-들인다)** — 구조 검사만 들이고 이벤트는 안 들인다는 결정
- [ ] `docs/architecture/backend-implementation-guide.md` — 하위 패키지 5종 규약이 여기 있습니다
- [ ] `docs/architecture/backend-structure.md` — 패키지별 현재 구조. **아무 테스트도 이 문서를 안 잠급니다.** 코드와 갈렸을 수 있으니 코드를 정답으로 두고 읽습니다
- [ ] 해당 영역 **ADR** (채팅이면 [ADR-0011](../adr/decision-log.md#adr-0011--채팅은-가족-그룹-종속이-아니라-범용-다중-방이다))
- [ ] `find <손댈 경로> -type f | sort` — **손대기 전 트리를 먼저 봅니다.** 끝에 대조할 기준이 여기서 생깁니다.

## 마무리 — 대조합니다

- [ ] `find <손댄 경로> -type f | sort` 를 다시 돌려 **결과 트리를 눈으로 봅니다.**
- [ ] 이웃 도메인 하나(`user/` 나 `care/`)와 모양을 나란히 놓고 비교합니다. **다르면 다른 이유를 대거나 맞춥니다.**
- [ ] 구조가 이상해 보이면 **범인을 지목하기 전에 셉니다.** 밖에서 실제로 몇 개가 부르는지 세어 보고 말합니다 — `chat` 은 세어 보니 16개 중 12개가 정당했습니다.
- [ ] 아키텍처 테스트를 새로 만들었거나 고쳤다면, **그 규칙이 강제하는 파일 배치를 문장으로 적어 보고** 규약과 충돌하는지 확인합니다.
- [ ] 규약 이슈의 항목을 하나씩 대조하고, 어긴 것은 고치거나 근거를 댓글로 남깁니다.
- [ ] 얕게 넘어간 축은 **[얕게 검증한 항목](shallow-verification.md)** 에 적습니다. 말없이 넘어가지 않습니다.
- [ ] 중간에 생긴 문제 · 에러 · 되돌린 판단은 그때그때 이슈 · PR 댓글로 남깁니다. 결론만 몰아서 올리지 않습니다.

---

## 밀리면 안 되는 것

**테스트 코드 · CI · SOLID · 유연성 · 에러 가능성은 양보하지 않습니다.** 마일스톤 후반이라고, 빨리 끝내려고 이 다섯 개 중 하나를 깎으면 앞에서 제대로 한 작업까지 같이 죽습니다. 잘하다가 뒤에서 무너지면 코드는 망합니다.

구체적으로 하지 않는 것:
- 커버리지 하한(0.80) 을 낮춰서 통과시키기
- 테스트를 비활성화하거나 단언을 약화해서 초록 만들기
- "지금은 인스턴스 하나니까" 로 넘어가기 — 인스턴스가 늘면 뒤집어야 하는 설계는 지금 고칩니다
- 에러 경로를 안 다루고 정상 경로만 구현하기

## 삭제에 관한 규칙

**임의로 지우지 않습니다.** 안 쓰는 것처럼 보여도 제 판정은 **살아 있다 / 레거시 / 잔해** 까지이고, **지울지는 사람이 정합니다.** 근거만 대고 주장하지 않습니다.

추적되지 않는 파일(`app/.env` · `backend/.env` · `place_traits.csv` 등)은 **어떤 경우에도** 지우지 않습니다.

## 파일 쓰기

`open(path, 'w')` 는 **인자를 평가하기 전에 파일을 먼저 비웁니다.** 그 인자가 예외를 던지면 원본이 0바이트로 남습니다. 실제로 `01_schema.sql` 을 이렇게 날린 적이 있습니다. 파일을 통째로 다시 쓸 때는 임시 파일에 쓰고 옮기거나, `sed` · heredoc 을 씁니다.

---

## 반복된 실수 기록

같은 것을 또 지적받지 않으려고 남깁니다.

| 실수 | 지적 | 막는 장치 |
|---|---|---|
| 패키지 구조를 뭉갬 — diff 와 테스트 개수만 봄 | 2026-08-31 | 마무리 체크리스트의 `find` 항목 |
| 규약 문서가 있는데 안 읽고 "없다" 고 단정 | 2026-08-31 | 시작 전 체크리스트의 문서 읽기 항목 |
| 세어 보지 않고 경계 테스트를 범인으로 지목 | 2026-08-31 | 마무리 체크리스트의 "센다" 항목 |
| 주요 문서를 `.md` 로만 만들고 이슈로 안 올림 | 여러 번 | ADR 을 쓰면 `📐 ADR-00NN` 참조 이슈를 같은 턴에 만듦 |
| 글에 기계장치 용어가 드러남 | 2회 | 올리기 전 훑고 고쳐 씀, 1인칭 `-습니다` |
| 찾아보면 나오는 것을 질문으로 떠넘김 | 2026-08-30 | 레퍼런스 찾아 제안하고 이견만 받음 |
| 확인하지 않고 단정 | 여러 번 | 확인 안 했으면 "모른다" 라고 씀 |
| 파일을 통째로 다시 쓰다 0바이트로 날림 | 2026-08-29 | 임시 파일 + 이동, 또는 `sed` |

---

관련: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · [#20](https://github.com/sanghyunbang/pawloop/issues/20) · [테스트 정책](testing.md) · [얕게 검증한 항목](shallow-verification.md) · [아키텍처 원칙](../architecture/principles.md) · [ADR-0011](../adr/decision-log.md#adr-0011--채팅은-가족-그룹-종속이-아니라-범용-다중-방이다) · **[도달성 표](../architecture/app-backend-reachability.md)** 도달성 · **[패키지 구조 규약](../architecture/package-conventions.md)** 패키지 규약 · **[Spring Modulith 개념](../architecture/modulith-concepts.md)**·**[Spring Modulith 적용 분석](../architecture/modulith-adoption.md)**·**[ADR-0012](../adr/decision-log.md#adr-0012--모듈-경계는-spring-modulith-의-구조-검사만-들인다)** Modulith
