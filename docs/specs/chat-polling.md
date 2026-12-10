# 채팅 메시지 받기 (폴링)

| 항목 | 내용 |
|---|---|
| 소속 도메인 | 채팅 (`area/chat`) |
| 새 개념인가 | 순번 · 커서 · 폴링 · 빈 조회 · 톰스톤 ([용어집](../domain/glossary.md#채팅)) |
| 상태 | 초안 — 지금 동작을 옮겨 적었습니다. 어기는 곳 둘이 열려 있습니다(FR-11 [#879](https://github.com/sanghyunbang/pawloop/issues/879), FR-12 [#883](https://github.com/sanghyunbang/pawloop/issues/883)) |
| 관련 결정 | ADR-0011(채팅은 범용 다중 방 · 폴링으로 시작하고 소켓은 기준을 넘을 때) · ADR-0023(이미 보낸 메시지의 변화는 변경 번호로) |
| 관련 이슈 | 🎯 [#816](https://github.com/sanghyunbang/pawloop/issues/816) 채팅 부하 테스트 · 🎯 [#878](https://github.com/sanghyunbang/pawloop/issues/878) 채팅에서 사용자가 겪는 구멍 |
| 고친 날 | 2026-12-10 |

## 왜

서버는 새 메시지를 앱에 먼저 알려 주지 않습니다. 방 화면을 연 앱이 서버에 "커서 뒤에 새 메시지가 있나" 를 주기적으로 묻습니다. 이 명세는 묻는 규칙과, 그 규칙이 지켜야 하는 두 가지를 적습니다. 메시지를 빠뜨리지 않는 것, 그리고 아무 일 없는 방이 서버를 괴롭히지 않는 것입니다.

## 범위

- **하는 것**: 방 화면에서 새 메시지 받기, 묻는 간격, "바뀐 것 없음"(304), 내가 보낸 뒤 다시 묻기, 읽음 보고
- **하지 않는 것**: 방 목록의 안 읽은 수(따로 60초마다 묻습니다), 푸시 알림, 보내기와 다시 보내기, 옛 메시지 더 불러오기([#886](https://github.com/sanghyunbang/pawloop/issues/886)), 소켓([#84](https://github.com/sanghyunbang/pawloop/issues/84))

## 기능 요구사항

서버

- `FR-1` `[MUST]` 서버는 커서(`afterSeq`)보다 큰 순번의 메시지만 준다.
- `FR-2` `[MUST]` 서버는 메시지를 순번 차례로 준다.
- `FR-3` `[MUST]` 서버는 지운 메시지도 톰스톤으로 준다. 톰스톤은 본문이 없고 순번이 있다.
- `FR-4` `[MUST]` 앱이 가진 것에서 바뀐 것이 없으면, 서버는 본문 없이 304 를 준다(`ETag` · `If-None-Match`).
- `FR-5` `[MUST]` 서버는 304 로 끝난 조회도 빈 조회로 센다(`chat.poll{result=empty}`).
- `FR-6` `[MUST NOT]` 서버는 방의 멤버가 아닌 사람에게 304 를 주지 않는다. 서버는 그 사람에게 403 을 준다.

앱

- `FR-7` `[MUST]` 방 화면이 열리면, 앱은 최근 메시지 한 장을 받는다. 그 뒤로 앱은 커서 뒤의 메시지만 묻는다.
- `FR-8` `[MUST]` 새 메시지를 받으면, 앱은 3초 뒤에 다시 묻는다.
- `FR-9` `[MUST]` 빈 조회가 이어지면, 앱은 간격을 6초, 12초, 24초로 늘린다. 앱은 30초보다 오래 기다리지 않는다.
- `FR-10` `[MUST]` 앱은 앞 조회의 응답을 받은 뒤에 다음 조회를 건다.
- `FR-11` `[MUST]` 앱은 내가 보내는 사이 상대가 보낸 메시지도 빠뜨리지 않고 보여 준다. 지금 어김: [#879](https://github.com/sanghyunbang/pawloop/issues/879)
- `FR-12` `[SHOULD]` 앱은 방 화면이 앞에 있고 맨 아래를 보고 있을 때만 읽음을 보고한다. 지금 어김: [#883](https://github.com/sanghyunbang/pawloop/issues/883)
- `FR-13` `[MUST]` 내가 메시지를 보내면, 앱은 3초 뒤에 다시 묻는다.
- `FR-14` `[MUST]` 앱이 뒤로 가면, 앱은 30초마다 묻는다.
- `FR-15` `[MUST]` 앱이 앞으로 돌아오면, 앱은 기다리지 않고 한 번 묻는다.
- `FR-16` `[MUST]` 조회가 실패하면, 앱은 실패를 빈 조회와 따로 센다. 앱은 두 간격 중 긴 쪽을 쓰고, 30초보다 오래 기다리지 않는다.

## 비기능 요구사항

앱 공통: [nfr.md](../product/nfr.md) 의 `NFR-PERF-1` · `NFR-PERF-2` · `NFR-PERF-3` · `NFR-REL-1` · `NFR-RATE-1` 을 따릅니다.

- 없음

## 받아들임 기준

서버의 테스트는 `backend/src/test/java/com/heattrip/heat_trip_backend/chat/ChatEndpointsIntegrationTest.java`, 앱의 테스트는 `app/test/v2/data/chat_polling_policy_test.dart` 에 있습니다.

- **AC-1** (FR-1, FR-2)
  - 상황: 폴링이 끊긴 사이 방에 메시지가 쌓였다.
  - 행동: 앱이 마지막으로 받은 순번으로 다시 묻는다.
  - 결과: 쌓인 메시지가 순번 차례로, 하나도 빠지지 않고 온다.
  - 테스트: `ChatEndpointsIntegrationTest › 폴링이 끊긴 사이 쌓인 메시지를 afterSeq 델타가 하나도 빠뜨리지 않는다` · `afterSeq 의 경계값 셋 — 0 · lastSeq · lastSeq 보다 큰 값`
- **AC-2** (FR-3)
  - 상황: 방의 메시지 하나가 지워졌다.
  - 행동: 앱이 그 순번 앞의 커서로 묻는다.
  - 결과: 지운 메시지가 본문 없이 그 순번으로 온다.
  - 테스트: `ChatEndpointsIntegrationTest › 삭제된 메시지도 델타에 톰스톤으로 들어온다 — 거르면 읽음 커서가 그 번호를 못 넘는다`
- **AC-3** (FR-4)
  - 상황: 앱이 받은 뒤로 새 메시지가 없다.
  - 행동: 앱이 받은 `ETag` 를 `If-None-Match` 에 실어 묻는다.
  - 결과: 304 가 온다. 새 메시지가 하나 오면 200 과 다른 `ETag` 가 온다.
  - 테스트: `ChatEndpointsIntegrationTest › 새 메시지가 없으면 If-None-Match 가 304 다. 하나 오면 200 이고 ETag 가 바뀐다`
- **AC-4** (FR-5)
  - 상황: 가만히 있는 방이다.
  - 행동: 앱이 304 로 끝나는 조회를 한다.
  - 결과: `chat.poll{result=empty}` 가 하나 오른다.
  - 테스트: `ChatEndpointsIntegrationTest › ETag 로 304 가 난 폴링도 chat.poll{empty} 로 센다 — 가만히 있는 방의 폴링은 거의 전부 이 경로다`
- **AC-5** (FR-6)
  - 상황: 멤버가 아닌 사람이 남의 방 `ETag` 를 가지고 있다.
  - 행동: 그 `ETag` 를 실어 남의 방을 묻는다.
  - 결과: 304 가 아니라 403 이 온다.
  - 테스트: `ChatEndpointsIntegrationTest › 남의 방 ETag 를 들고 와도 304 가 아니라 403 이다 — 304/200 차이가 오라클이 된다`
- **AC-6** (FR-8, FR-9)
  - 상황: 방 화면이 앞에 있다.
  - 행동: 새 메시지를 받고, 그 뒤로 빈 조회가 이어진다.
  - 결과: 간격이 3초에서 시작해 늘어나고, 30초를 넘지 않는다.
  - 테스트: `chat_polling_policy_test.dart › 적응 — 이 그룹이 상수 3초와 갈리는 자리다 › 대화가 살아 있으면 3초` · `빈 응답이 이어지면 간격이 커진다 — 상수 3초로 되돌리면 여기가 빨간불이다` · `아무리 비어 있어도 30초를 넘지 않는다 — 넘으면 대화 재개를 놓친다`
- **AC-7** (FR-10)
  - 상황: 서버가 응답을 늦게 준다.
  - 행동: 방 화면이 폴링을 이어 간다.
  - 결과: 앞 응답이 오기 전에는 다음 조회가 나가지 않는다.
  - 테스트: `없음 → 할 일 (화면 테스트)`
- **AC-8** (FR-11)
  - 상황: 앱의 커서가 100 이다. 상대가 101 을 보냈고, 앱은 아직 101 을 받지 못했다.
  - 행동: 내가 메시지를 보내서 102 가 된다.
  - 결과: 다음 조회가 `afterSeq=100` 으로 묻고, 101 이 화면에 나온다. 102 는 한 번만 나온다.
  - 테스트: `없음 → 할 일 (#879)`
- **AC-9** (FR-12)
  - 상황: 사용자가 위로 올려 옛 메시지를 읽고 있다.
  - 행동: 새 메시지가 온다.
  - 결과: 앱은 읽음을 보고하지 않는다. 사용자가 맨 아래로 내려오면 보고한다.
  - 테스트: `없음 → 할 일 (#883)`
- **AC-10** (FR-13)
  - 상황: 방이 오래 조용해서 앱이 30초 간격으로 묻고 있다.
  - 행동: 내가 메시지를 보낸다.
  - 결과: 앱이 3초 뒤에 다시 묻는다.
  - 테스트: `없음 → 할 일 (화면 테스트)`
- **AC-11** (FR-14, FR-15)
  - 상황: 앱이 뒤로 갔다가 돌아온다.
  - 행동: 폴링 규칙이 다음 간격을 고른다.
  - 결과: 뒤에 있는 동안은 30초이고, 돌아온 순간은 기다리지 않는다.
  - 테스트: `chat_polling_policy_test.dart › 백그라운드 › 뒤로 가면 30초 — 배지 숫자만 맞으면 되므로 실시간일 이유가 없다` · `포그라운드 복귀 › 돌아온 직후에는 기다리지 않는다 — 낡은 화면이 가장 눈에 띈다`
- **AC-12** (FR-16)
  - 상황: 빈 조회 둘과 실패 둘이 이어졌다.
  - 행동: 폴링 규칙이 다음 간격을 고른다.
  - 결과: 12초다. 넷을 더한 30초가 아니다. 실패가 계속 이어져도 30초를 넘지 않는다.
  - 테스트: `chat_polling_policy_test.dart › 실패는 따로 센다 — 빈손과 더하지 않는다 (#672) › 빈손 둘 · 실패 둘은 12초다 — 넷을 더해 30초로 내려앉지 않는다` · `느린 쪽을 쓴다 — 어느 한쪽만 물러나도 그만큼은 기다린다` · `실패가 이어져도 30초를 넘지 않는다 — 상한은 하나다`

- **AC-13** (FR-7)
  - 상황: 처음 여는 방이다(앱에 커서가 없다).
  - 행동: 방 화면을 연다.
  - 결과: 앱은 `afterSeq` 없이 최근 한 장을 받고, 다음 조회부터 `afterSeq` 를 싣는다.
  - 테스트: `없음 → 할 일 (화면 테스트)`

## 데이터

없음. 기존 `chat_message.room_seq` 와 `UNIQUE(room_id, room_seq)` 를 씁니다 — [schema.md](../domain/schema.md).

## API

`GET /api/chat/rooms/{roomId}/messages?afterSeq=` — [계약](../api/openapi.yaml)의 `ChatMessagePage`(`items` · `lastSeq` · `hasMore` · `changed` · `lastChangeSeq`).

## 화면

- **흐름**: 방 열기 → 첫 장을 받는다 → 3초 뒤 다시 묻는다 → 빈 조회면 간격을 늘린다 → 새 메시지가 오면 3초로 돌아온다
- **코드**: 간격 규칙은 `app/lib/v2/data/chat_polling_policy.dart`, 묻고 그리는 곳은 `app/lib/v2/screens/family_chat_screen.dart`

## 확인 지표

| 지표 | 보는 것 |
|---|---|
| `chat_poll_total{result="empty"}` ÷ `chat_poll_total` | 빈 조회 비율. 0.5 밑으로 내려가면 소켓을 검토합니다(ADR-0011) |
| `http_server_requests_seconds{uri=~"/api/chat/.*"}` | 채팅 요청의 p95 — `NFR-PERF-1` |
| `chat_seq_assign_seconds` | 순번을 매기는 시간 — 한 방에 보내기가 몰리면 여기가 먼저 늘어납니다 |

대시보드 칸은 [#876](https://github.com/sanghyunbang/pawloop/issues/876) 에서 더합니다.

## 열린 질문

1. 전달 지연의 합격선 숫자(`NFR-PERF-3`) — [#890](https://github.com/sanghyunbang/pawloop/issues/890) 에서 부하 없이 잰 값을 보고 정합니다.
