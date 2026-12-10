# 0025. 커뮤니티는 새 표로 만든다 — 감정 자산을 고쳐 쓰지 않는다

- 상태: 채택
- 날짜: 2026-09-01
- 이슈: [#164](https://github.com/sanghyunbang/pawloop/issues/164) — 이 파일은 2026-12-10 에 그 이슈의 본문을 옮긴 것입니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 본문의 틀은 그때의 것입니다.

> **결정됐습니다 — A(새 표로 만든다) 입니다.** 2026-09-01.
>
> 착수는 **심사 블로커([#164](https://github.com/sanghyunbang/pawloop/issues/164)) 뒤**입니다. 그 사이 화면이 거짓말하지 않게 하는 것([#173](https://github.com/sanghyunbang/pawloop/issues/173))은 따로 지금 합니다.

## B 를 기각한 근거 — 실측

`emotion_card` 와 계약의 `Post` 는 **겹치는 컬럼이 넷뿐**입니다(`id`·`user_id`·`body`·`created_at`).

```sql
-- 01_schema.sql 의 emotion_card (컬럼 8개)
created_at, id, place_id, user_id, body varchar(280), handle, mood_key NOT NULL, place_name

-- 계약 PostInput.required
[board, title, body]        ← title 도 board 도 emotion_card 에 없다
```

그리고 남는 제약들이 **계약을 정면으로 위반**합니다.

| 감정 자산 | 반려 계약 |
|---|---|
| `mood_key varchar NOT NULL` + 서비스에 6감정 화이트리스트 | 반려 글에 감정이 없다 |
| `body varchar(280)` | `Post.body` 길이 제한 없음 (ERD 는 TEXT) |
| `UNIQUE (card_id, user_id, reaction_type)` — **사용자당 여러 반응** | `ReactionSummary.mine` 은 **단수 nullable** |
| `/api/social/**` 은 읽기도 인증 필수 | 커뮤니티 GET 셋은 `security: []` |

**제약이 반대 방향으로 굳어 있습니다.** 표를 물려받으면 감정 시절의 제약이 반려 계약을 조용히 위반한 채 남습니다.

재활용할 수 있는 것은 **표가 아니라 패턴**입니다 — 반응 토글(`SocialService.toggleReaction`), N+1 배치 집계(`findByCardIdIn`·`countByCardIdInGroupBy`), 탈퇴자 handle 스냅샷. 그건 A 안에서 그대로 가져옵니다.

## A 를 고른 이유 — 이미 정해져 있었습니다

새로 정하는 게 아닙니다. 넷이 전부 `post`/`comment`/`reaction` 을 가리킵니다.

- 계약 `openapi.yaml` 의 `/api/community/posts` 4경로
- `erd.md` 의 목표 스키마
- ADR-0001(피벗) 본문의 "`post/comment/reaction/bookmark`"
- 앱의 `kPetBoards` — 계약 `Board` enum 과 **글자까지 같음**

지금 갈라져 있는 것은 **구현이 없다는 사실을 문서가 말하지 않는 것**이지 방향이 아닙니다.

---

## 왜

저장소에 커뮤니티가 네 겹으로 갈라져 있고, 어느 겹도 다른 겹을 인정하지 않습니다.

- 계약은 반려 게시판입니다 — `docs/api/openapi.yaml:779-886` 의 `/api/community/posts` 4경로, `:2270-2273` `Board` enum 5개(한글), `:2275-2277` `ReactionType [help, cute, empathy]`.
- 백엔드에는 구현이 0 입니다 — `grep -rni "community" backend/src/` 가 0건이고, 컨트롤러 21개 중 CommunityController 가 없습니다. 대신 `social/controller/SocialController.java:24` 가 `@RequestMapping("/api/social")` 로 감정카드만 냅니다.
- DB 에는 감정 여행 표만 있습니다 — `backend/mysql/init/01_schema.sql` 의 41개 CREATE TABLE 중 `emotion_card`(:238)·`card_comment`(:49)·`card_reaction`(:59) 은 있고 `post`/`comment`/`reaction` 은 없습니다.
- 앱은 상수를 그립니다 — `app/lib/v2/screens/feed_screen.dart:25` 가 `kPetPosts` 4건(`app/lib/v2/domain/pet.dart:368`)을 거릅니다.

그런데 방향 자체는 이미 정해져 있습니다. `docs/adr/decision-log.md:52`(ADR-0001) 가 "도메인 모델을 반려 중심으로 재설계: … `post`/`comment`/`reaction`/`bookmark`" 라고 적었고, `docs/domain/erd.md:178-201` 이 목표 스키마를 그렸고, 앱의 `kPetBoards`(`pet.dart:179`)가 계약 Board enum 과 글자까지 같습니다. 갈라진 것은 방향이 아니라 **구현이 없다는 사실을 문서가 말하지 않는 것**입니다.

판단이 필요한 이유는 B 가 겉보기에 싸 보이기 때문입니다. `docs/architecture/backend-structure.md:120-124` 가 "카드↔반응↔댓글 3자 구조와 API 형태는 그대로 이식 가능" 이라고 적었지만, 실제 DDL 을 읽으면 공통 컬럼이 `id`·`user_id`·`body`·`created_at` 넷뿐이고 `emotion_card` 에는 **`title` 도 `board` 도 없습니다**(01_schema.sql:238-248). 계약의 required 는 `[board, title, body]` 입니다(openapi.yaml:2306-2311).

## 무엇을 해야 하나

A/B/C 중 하나를 고르고 **ADR-0016 으로 남깁니다.** 다음 번호가 0016 인 것은 확인했습니다(`decision-log.md:27` 이 ADR-0015 까지).

ADR 본문에 최소한 이 넷을 적습니다.

1. 고른 안과 기각한 안, 기각 근거를 실측 인용으로. 특히 B 기각 근거는 "공통 컬럼 4개 + 제약이 반대 방향" 입니다 — `card_reaction` 의 `UNIQUE KEY uk_card_reaction_card_user_type (card_id,user_id,reaction_type)`(01_schema.sql:66)이 사용자당 여러 반응을 허용하는데 계약 `ReactionSummary.mine`(openapi.yaml:2286)은 단수 nullable 입니다.
2. 접근 정책 — `/api/social/**` 는 목록 조회까지 전부 인증 필수인데(`SocialController.java:20-21`) 계약은 GET 셋이 `security: []`(openapi.yaml:783·824·841)입니다. 그리고 `docs/archive/build-2026-09/mvp-scope.md:11` 이 "로그인 없이도 … 네 축" 을 MVP 정의에 못박았으므로 이건 옵션이 아닙니다.
3. 착수 순서 — 심사 블로커(#이 이슈 목록의 [FE] 설정 진입점) 뒤라는 것과 그 근거.
4. 감정 자산 3표의 처분은 **이 ADR 이 정하지 않는다**는 것과, 어느 이슈가 소유하는지.

로드맵에 칸도 만듭니다 — `docs/archive/build-2026-09/roadmap.md:51` 이 "커뮤니티 서버화 — 아직 남았다" 라고만 하고 번호를 안 줬는데, M1~M5 어느 절에도 커뮤니티 API 작업이 없고 반면 `:256` 의 M4 는 "커뮤니티 게시판 건강·병원 보드와 연동" 을 서버가 있다는 전제로 적어 뒀습니다.

## 완료 조건

1. `docs/adr/decision-log.md` 에 `## ADR-0016 — …` 절이 있고, 인덱스 표에도 0016 행이 추가돼 있다
2. `DecisionLogTest.index_anchorsResolveToRealHeadings` 가 초록불이다 (인덱스 앵커가 실제 제목으로 풀린다 — `decision-log.md:776` 이 이 함정을 적어 뒀다)
3. `📐 ADR-0016` 참조 이슈가 열려 있고 닫지 않는다 ([ADR-0013](decision-log.md#adr-0013--kto-프록시는-격자-캐시와-일일-호출-예산으로-간다)·[ADR-0014](decision-log.md#adr-0014--제품-기획-문서도-저장소에-넣는다)·[ADR-0015](decision-log.md#adr-0015--산책-경로는-linestring-으로-저장하되-spatial-index-는-만들지-않는다) 과 같은 모양)
4. `docs/archive/build-2026-09/roadmap.md` 에 커뮤니티 서버화를 소유한 마일스톤 절이 번호와 함께 있고, `:51` 의 "아직 남았다" 줄이 그 번호를 가리킨다
5. 기각한 두 안이 ADR 본문에 근거와 함께 적혀 있다 — 특히 B 의 기각 근거로 공통 컬럼 4개와 `uk_card_reaction_card_user_type` 의 반대 카디널리티가 인용돼 있다

## 안 하는 것

코드를 한 줄도 쓰지 않습니다. 표도 만들지 않고 엔드포인트도 만들지 않습니다. 감정 자산(emotion_card·card_comment·card_reaction·emotion_reviews)의 처분도 여기서 정하지 않습니다 — 별도 이슈가 소유합니다. `#94` 의 원칙("앱이 안 부르는 것과 아무도 안 부르는 것은 다르다")대로 삭제 판단을 여기 섞지 않습니다.

관련: [#20](https://github.com/sanghyunbang/pawloop/issues/20)(로드맵) · [#24](https://github.com/sanghyunbang/pawloop/issues/24)(계약 감사, Community 10건) · [도달성 표](../architecture/app-backend-reachability.md)(도달성 표) · [#4](https://github.com/sanghyunbang/pawloop/issues/4)(규약) · ADR-0001(피벗)
