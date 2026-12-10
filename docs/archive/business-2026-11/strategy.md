# 사업 전략 — 사용자를 늘리면서 적자는 안 본다 (목적 여섯과 도메인 표)

> 보관함 문서입니다. 2026-12-10 에 깃헙 이슈 [#859](https://github.com/sanghyunbang/pawloop/issues/859) 에서 옮겼고, 더 고치지 않습니다.

> 계획(문제 · 순서 · 도메인 표)만 적습니다. 진척은 여기 적지 않고 프로젝트에서 봅니다 — 목적별로는 🎯 목표 탭, 도메인별로는 🗂 진행 보드의 라벨 목록.

## 한 장 요약

```
최종 목표: 사용자를 늘리면서 적자는 안 본다
│
├─ 돈: 비용보다 많이 번다
│   ├─ 비용 안전장치 — 사용자가 늘면 비용이 갑자기 커질 수 있다
│   ├─ 수익원 — 수익이 0원이다
│   └─ 수익 측정 — 수익 장치가 실제로 돈이 되는지 알 수 없다
│
├─ 사람: 들어오게 하고 남게 한다
│   ├─ 기능 존폐 — 어떤 기능을 남기고 뺄지 근거가 없다
│   └─ 유입 경로 — 새 사용자가 들어올 길이 약하다
│
└─ 공통 기반: 행동 기록(이벤트 로그) — 기능 존폐 · 수익 측정 · 유입 경로가 같이 쓴다
```

목표는 둘(돈 · 사람)이고, 문제는 목표 아래에 있습니다. 기능은 문제를 푸는 수단입니다 — 쿠팡 파트너스는 "돈" 의 수단이고, 행동 기록은 서로 다른 문제가 같이 쓰는 기반입니다.

## 목적 여섯 — 하는 순서대로

| 순서 | 목적 | 🎯 목표 | 왜 이 순서 |
|:---:|:---|:---|:---|
| 1 | 비용 안전장치 | [#837](https://github.com/sanghyunbang/pawloop/issues/837) | 사용자를 늘리기 전에 비용이 터질 구멍부터 막습니다. 작업이 작습니다 |
| 2 | 행동 기록 | [#838](https://github.com/sanghyunbang/pawloop/issues/838) | 기능 존폐와 수익 측정이 둘 다 이것을 기다립니다 |
| 3 | 기능 존폐 | [#839](https://github.com/sanghyunbang/pawloop/issues/839) | SQL 로 볼 수 있는 부분은 지금 시작하고, 기록이 켜지면 4주 봅니다 |
| 4 | 수익원 | [#840](https://github.com/sanghyunbang/pawloop/issues/840) | 기록이 이미 있으니 처음부터 효과를 잴 수 있습니다 |
| 5 | 수익 측정 | [#841](https://github.com/sanghyunbang/pawloop/issues/841) | 수익원과 짝입니다 |
| 6 | 유입 경로 | [#842](https://github.com/sanghyunbang/pawloop/issues/842) | 산책 기록을 어떻게 할지 정해져야 공유 카드 방향이 정해집니다 |

## 문제별로

### 비용 안전장치

- 확인한 것(2026-11-14): AWS 예산 알림이 없습니다. 네이버 지도는 건수로 과금되는데 무료량을 아직 모릅니다. OpenAI 는 주간 요약에만 하루 상한이 있습니다.
- 사진은 이미 줄여서 올립니다(긴 변 1600px · JPEG 품질 85, [#429](https://github.com/sanghyunbang/pawloop/issues/429)). 처음 정리할 때는 "원본 그대로" 로 적었는데, 코드를 보니 사진을 올리는 다섯 곳이 모두 줄이고 있었습니다.
- 방향: 비용이 정해 둔 선을 넘으면 바로 알게 합니다. 기능 개발보다 설정에 가깝습니다.

### 수익원

- 결제 SDK 도 광고 SDK 도 없습니다.
- 업체에 연락하지 않아도 사용자 수만큼 늘어나는 수익원부터 — 쿠팡 파트너스.
- 둘을 짝으로 만듭니다. ① 용품 관리 — 사료를 등록하면 떨어질 날을 알려 줍니다. 링크가 "필요한 순간" 에 뜨는 자리입니다. ② 쿠팡 링크 + 고지 문구 — 실제로 돈을 받는 방식입니다. 링크만 있으면 누를 이유가 없고, 기능만 있으면 수익이 없습니다.

### 수익 측정

- 알림을 몇 명이 열고, 그중 몇 명이 링크를 누르고, 판매는 얼마인가? 어느 단계에서 빠지나?
- 알림 열기와 링크 클릭은 우리 쪽에서, 판매는 쿠팡 파트너스 대시보드에서 봅니다.

### 기능 존폐 (산책 기록 · 지도 · 커뮤니티)

- 그 기능을 몇 명이 쓰는가? 다시 쓰는가? 쓴 사람이 다음 주에도 오는가?
- 기록한 행동(산책 · 케어 · 글 · 채팅)은 지금 SQL 로 볼 수 있습니다. 보기만 하거나 누르기만 한 행동(지도 열기 · 글 보기 · 산책 시작 뒤 취소)은 행동 기록이 있어야 합니다.
- 판단 규칙은 데이터를 보기 전에 적습니다.

### 유입 경로

- 산책 공유 카드([#344](https://github.com/sanghyunbang/pawloop/issues/344))와 가족 초대(초대 코드별 사용 횟수가 DB 에 남습니다)가 있습니다.
- 얽힌 점: 공유 카드는 산책 기록에 붙어 있어서, 기능 존폐에서 산책 기록을 빼면 카드도 바꿔야 합니다.
- 없는 것: 카드가 실제로 공유되는지, 공유된 카드를 보고 사람이 들어오는지.
- 한두 동네에 집중하는 것 같은 운영 전략은 코드 밖의 일입니다.

## 공통 기반 — 행동 기록은 한 번 만들고, 목적마다 다른 이벤트를 씁니다

구현은 하나입니다(EventLogger → `POST /api/events` → `app_event` 표).

| | 기능 존폐 | 수익 측정 |
|:---|:---|:---|
| 묻는 것 | 이 기능을 남길까? | 수익 장치의 어느 단계에서 사람이 빠지나? |
| 쓰는 이벤트 | `app_open` · `screen_view` · `map_open` · `place_view` · `post_view` · `walk_start` · `walk_cancel` | `supply_alert_open` · `affiliate_click` (+ `supply_event` 표) |
| 판단 기준 | 써 본 비율 · 다시 쓴 비율 · 다음 주 재방문(규칙을 미리 적습니다) | 알림 → 열기 → 클릭 → 판매로 넘어가는 비율 |

## 도메인 × 목적 표

목적 축과 도메인 축을 하나로 합치지 않고 표로 교차시킵니다. 칸의 번호가 그 일을 하는 이슈입니다.

| 도메인 (라벨) | 비용 안전장치 | 행동 기록 | 기능 존폐 | 수익원 | 수익 측정 | 유입 경로 |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|
| 산책 `area/walk` | | | 판단 대상 | | | 공유 카드 |
| 지도·장소 `area/map` | [#844](https://github.com/sanghyunbang/pawloop/issues/844) | | 판단 대상 | | | |
| 커뮤니티 `area/community` | | | 판단 대상 | | | |
| 용품 관리 `area/supply` | | | | [#852](https://github.com/sanghyunbang/pawloop/issues/852) [#853](https://github.com/sanghyunbang/pawloop/issues/853) | [#856](https://github.com/sanghyunbang/pawloop/issues/856) | |
| 제휴 `area/affiliate` | | | | [#855](https://github.com/sanghyunbang/pawloop/issues/855) | 클릭([#857](https://github.com/sanghyunbang/pawloop/issues/857)) | |
| 알림 `area/push` | | | | [#854](https://github.com/sanghyunbang/pawloop/issues/854) | 열기([#857](https://github.com/sanghyunbang/pawloop/issues/857)) | |
| 가족·초대 `area/family` | | | | | | 초대 코드 |
| 행동 기록 `area/analytics` | | [#846](https://github.com/sanghyunbang/pawloop/issues/846) [#847](https://github.com/sanghyunbang/pawloop/issues/847) | [#849](https://github.com/sanghyunbang/pawloop/issues/849) [#850](https://github.com/sanghyunbang/pawloop/issues/850) [#851](https://github.com/sanghyunbang/pawloop/issues/851) | | [#857](https://github.com/sanghyunbang/pawloop/issues/857) [#858](https://github.com/sanghyunbang/pawloop/issues/858) | 공유·유입 측정 |
| 개인정보 `area/auth` | | [#848](https://github.com/sanghyunbang/pawloop/issues/848) | | | | |
| 인프라 `area/ops` · `area/ai` | [#843](https://github.com/sanghyunbang/pawloop/issues/843) [#845](https://github.com/sanghyunbang/pawloop/issues/845) | | | | | |

- 가로로 읽으면 "이 도메인이 어떤 목적에 기여하나" 가 보입니다. 우선순위를 정할 때 씁니다.
- 세로로 읽으면 "이 목적을 이루려면 어느 도메인을 건드려야 하나" 가 보입니다. 작업 계획을 짤 때 씁니다.
- 행동 기록 줄이 여러 칸을 채우는 것이 그것이 공통 기반이라는 뜻입니다.
- 산책 줄이 기능 존폐와 유입 경로에 같이 걸린 것이 위의 "얽힌 점" 입니다.
- 비용 안전장치는 대부분 도메인이 아니라 인프라 층에 있습니다.

## 어떤 축을 위에 두나

- **오래 남는 구조(코드 · 폴더)는 덜 변하는 축으로** 짭니다. 목적과 우선순위는 분기마다 바뀌지만 산책 · 용품 · 커뮤니티 같은 도메인은 잘 안 바뀝니다. 그래서 코드를 비용 · 수익 · 유입 기준으로 나누지 않습니다.
- **지금의 결정(계획 · 우선순위)은 목적 축으로** 짭니다 — 🎯 목표 여섯이 그것입니다.
- 둘은 위의 표로 연결합니다. 엉킨 부분은 표 안에만 있으면 됩니다.

## 진척은 어디서 보나

| 보고 싶은 것 | 어디서 |
|:---|:---|
| 목적별 진척 | 프로젝트 🎯 목표 탭 — 목표마다 진행률 |
| 도메인별 진척 | 🗂 진행 보드 → 라벨 목록(Slice)에서 `area/…` |
| 한 칸의 일 | 위 표의 번호 |

이 문서는 계획이 바뀔 때만 고칩니다.
