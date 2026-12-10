# 앱이 실제로 쓰는 백엔드는 어디까지인가 — 화면 기준 도달성 표

> 2026-12-10 에 깃헙 이슈 [#94](https://github.com/sanghyunbang/pawloop/issues/94) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> **판정은 "살아 있다 / 레거시 / 잔해" 까지입니다. 지울지는 제가 여기서 정하지 않습니다.**

앱에서 실제로 어디까지 도달하는지 몰라서 백엔드의 어느 부분이 살아 있는지 판단할 수 없었습니다. 화면부터 따라 내려가서 확정했습니다.

## 앱의 실제 진입 구조

`main.dart` → `appRouter` (`app/app_router.dart:28`) → `initialLocation: '/home'` → **`MainShell`** (`v2/screens/main_shell.dart`)

로그인 후에도 `authRedirect` 가 `homeRoute`(`/home`) 로 돌려보냅니다(`app/auth_redirect.dart:124`). 즉 **사용자가 보는 앱은 v2 셸 하나뿐입니다.**

바텀 네비 탭 5개가 전부입니다 (`main_shell.dart:34-49`, `:105-110`):

| 탭 | 라벨 | 화면 |
|---|---|---|
| 0 | 홈 | `TodayScreen` |
| 1 | 지도 | `ExploreScreen` (v2) |
| 2 | 커뮤니티 | `FeedScreen` |
| 3 | 채팅 | `ChatListScreen` |
| 가운데 (+) | 산책 | `WalkTrackingScreen` (push) |

라우터에는 구 `StatefulShellRoute`(`MainNavShell`) 도 6개 브랜치로 살아 있습니다 — explore · record · foryou_v2 · journey · profile+bookmark · emotion_map. 하지만 **`v2/` 어디에서도 그쪽으로 이동하지 않습니다.** `v2/` 전체에서 `context.go` · `context.push` 가 **0건**입니다. 딥링크나 URL 을 직접 넣어야만 닿습니다.

---

## A — 살아 있습니다 (v2 탭에서 실제로 도달)

| 백엔드 패키지 | 경로 | 앱 호출자 | 닿는 화면 |
|---|---|---|---|
| `user/controller` | `/auth/login` · `/auth/me` · `/auth/logout` · `/auth/token/refresh` · `/auth/oauth/{provider}/callback` · `/auth/signup` | `v2/data/auth_state.dart`, `features/auth/data/auth_repository_impl.dart` | 스플래시 · 로그인 (전역) |
| `group/controller` | `/api/groups` · `/api/groups/me` | `FamilyRepository.myGroup` | 가족 화면 |
| `care/controller` | `/api/groups/{id}/care-logs` · `/api/groups/{id}/walk-notes` | `FamilyRepository` | 가족 화면, 홈의 `today_care_card` |
| `chatweb` | `POST /api/chat/rooms/{roomId}/invites` **하나뿐** | `FamilyRepository.issueInvite` (`family_repository.dart:316`) | 가족 화면 |

## A-부분 — 백엔드는 있고 앱이 아직 안 부릅니다

`chatweb` 의 나머지 전부입니다 — `GET /rooms`, `POST /rooms`, `GET /rooms/{id}/messages`, `POST /rooms/{id}/messages`, `PUT /rooms/{id}/read`, `POST /invites/{code}/join`.

채팅 탭(`ChatListScreen`)과 `FamilyChatScreen` 은 **화면만 있고 서버에 붙어 있지 않습니다.** 둘 다 API 레이어를 import 하지 않습니다. 이게 [#81](https://github.com/sanghyunbang/pawloop/issues/81) (FE 채팅 서버 연동) 이 하려던 일입니다. 잔해가 아니라 **아직 안 붙인 것**입니다.

## B — 레거시 셸에만 있습니다 (라우트는 등록됐지만 v2 UI 에서 못 감)

| 백엔드 패키지 | 경로 | 앱 호출자 |
|---|---|---|
| `explore/web` | `/api/explore/places/**` (scroll · search · features · feedback · emotional-reviews) | `features/explore/**` |
| `curation/controller` | `/api/curation/places/emotion-map` · `/places/search` · `/recommend` | `features/foryou_v2`, `features/emotion_map` |
| `schedules/controller` | `/journeys/**` · `/schedules` · `/stats` · `/entries` | `features/journey` |
| `social/controller` | `/api/social/cards/**` | `features/social` |
| `S3/media` | `/media/presigned` · `/media/url` · `/media/{id}` | `shared/media/upload` |
| `bookmark/controller` | `/bookmarks` · `/collections` | `features/bookmark` |
| `feedback/controller` | `/feedback` (`@RequestMapping` 에 값이 없습니다 — `FeedbackController.java:14`) | `features/profile/data/feedback_repository_impl.dart` |

## C — 앱이 전혀 부르지 않습니다

| 경로 | 소유 | 판단 |
|---|---|---|
| `POST /api/curation/admin/seed-emotions` | `SeedEmotionAdminController:38` | **의도된 것.** 관리자·배치용이고 `SecurityConfig` 에서 `hasRole("ADMIN")` 로 막혀 있습니다 |
| `POST /api/curation/admin/aggregate-ugc-emotions` | `SeedEmotionAdminController:55` | 위와 같음 |
| `POST /api/curation/rank` | `CurationController:35` | **앱은 안 부르지만 k6 부하 테스트가 부릅니다** — `backend/k6/domains/curation/curation-non-llm-baseline.js:56` |
| `POST /api/curation/categories` | `CurationController:43` | 위와 같음 — `curation-non-llm-baseline.js:68` |

## D — 앱만 부르고 서버에 없습니다

`GET /api/theme-bundles` — `app/lib/features/explore/data/remote/theme_bundle_api.dart` 가 부르는데 **백엔드에 컨트롤러도, 엔티티도, 테이블도 없습니다.** `backend/src/main/java` 전체와 `01_schema.sql` 을 훑어 확인했습니다. 호출되면 404 입니다.

---

## 그래서 무엇을 아느냐

- **큐레이션 · 탐색 · 여정 · 소셜 · 미디어 · 북마크는 v2 앱에서 안 씁니다.** 다만 **코드가 죽은 게 아니라 셸이 갈린 것**입니다 — 레거시 셸은 라우터에 그대로 등록돼 있고 화면도 살아 있습니다.
- **앱이 안 부르는 것과 아무도 안 부르는 것은 다릅니다.** `/api/curation/rank` · `/categories` 는 앱 호출자가 없지만 k6 부하 테스트가 부릅니다. 처음에 "호출자 0건" 이라고 적었는데 제 `grep` 이 `*.dart` 로만 걸려 있어서 놓쳤습니다. **앱 기준 C 는 여기까지이고, 저장소 전체 기준으로 진짜 잔해는 없습니다.**
- **채팅은 백엔드가 앞서 있고 앱이 안 따라왔습니다.** 초대 발급 하나만 연결돼 있습니다.
- **`/api/theme-bundles` 는 앱이 없는 문을 두드립니다.**

지울지 · 남길지 · 레거시 셸을 어떻게 할지는 정하지 않았습니다. 사실만 적었습니다.

관련: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · [#20](https://github.com/sanghyunbang/pawloop/issues/20) · [작업 루틴](../quality/work-routine.md) · [#81](https://github.com/sanghyunbang/pawloop/issues/81)


---

## 정정 기록

처음 올린 뒤 두 군데를 고쳤습니다.

1. **`/api/curation/rank` · `/categories` 를 "호출자 0건" 이라고 적었는데 틀렸습니다.** k6 부하 테스트가 부릅니다. `grep` 을 `--include=*.dart` 로만 돌려서 `.js` 를 못 봤습니다. **"앱이 안 부른다" 와 "아무도 안 부른다" 는 다른 말인데 섞어 썼습니다.**
2. **feedback 경로를 `/api/feedback` 이라고 적었는데 실제로는 `/feedback` 입니다.** `FeedbackController.java:14` 의 `@RequestMapping` 에 값이 없습니다. 앱도 `$baseUrl/feedback` 으로 부르고 있어서 앱 쪽이 맞았습니다.
