# 와우포인트 아카이브 — AI·LLM 로 참신성·고객 유도·실제 가치를 만드는 안 열 개 (고르지 않은 것도 남긴다)

> 보관함 문서입니다. 2026-12-10 에 깃헙 이슈 [#347](https://github.com/sanghyunbang/pawloop/issues/347) 에서 옮겼고, 더 고치지 않습니다.

2026-09-07 에 나온 요청: "현재 llm 이나 ai 기능 도입이 없는데 참신성과 고객유도 및 실제 가치 제공을 위한 기능도 추가로 고민해봐. 와우포인트 기능 … 다른 기능 이슈에 묶지말고 따로 이슈발행해서 레퍼런스든 너의 논리든 해서 안들 여러개 아카이빙해놓으면 좋을듯. 이후에 선택해서 쓰고 안쓰는것도 나중에 재활용할 수도 있게."

이 이슈는 **아카이브의 목차**입니다. 안 하나가 이슈 하나이고, 이 이슈는 닫지 않습니다. 고른 안은 여기서 "채택" 으로 표시하고 실행 이슈를 따로 팝니다. 안 고른 안도 지우지 않습니다.

## 지금 있는 것

- 서버에 `spring-ai` 와 OpenAI 스타터가 있고(`build.gradle`), 설정 자리(`OPENAI_API_KEY` · `OPENAI_MODEL=gpt-4.1-mini`)가 `.env.example` 에 있습니다. 지금은 관측(에러 요약, `SpringAiErrorSummarizer`)에만 씁니다. `spring.ai.model.chat` 은 기본 `none` 입니다.
- 앱에는 AI 가 0 입니다. 통계 화면의 "AI 주간 리포트" 는 문자열 조립이라 [#332](https://github.com/sanghyunbang/pawloop/issues/332) 에서 라벨을 뗍니다 — **AI 라고 부르려면 진짜여야 합니다.**

## 모든 안에 공통으로 거는 조건

| 조건 | 왜 |
|:---|:---|
| **좌표는 기기 밖으로 나가지 않는다**(A안, [#235](https://github.com/sanghyunbang/pawloop/issues/235)·[#238](https://github.com/sanghyunbang/pawloop/issues/238)) | 위치기반서비스 신고 전이다. LLM 에 보내는 입력에서 좌표·주소·장소명을 뺀다. 장소명이 필요한 안은 B안 이후로 표시 |
| 의료 조언의 경계 | 진단·처방을 하지 않는다. "참고" 와 "수의사에게" 를 문장에 박는다. 응급 신호면 병원 전화로 |
| 비용 상한 | 호출당 토큰과 하루 상한을 설정으로 두고, 넘으면 템플릿으로 폴백한다. 키가 없으면 기능이 꺼진다([#83](https://github.com/sanghyunbang/pawloop/issues/83)·[#301](https://github.com/sanghyunbang/pawloop/issues/301) 의 방식) |
| 데이터 최소화 | 사진은 분석 뒤 서버에 남기지 않는다. 입력은 그 기능에 필요한 것만 |
| 정직한 라벨 | 규칙으로 만든 문장에 "AI" 를 붙이지 않는다 |

## 안 목록

| # | 안 | 참신성 | 실제 가치 | 고객 유도 | 비용 | 리스크 | 내 추천 |
|:---|:---|:---:|:---:|:---:|:---:|:---:|:---:|
| 1 | [#348](https://github.com/sanghyunbang/pawloop/issues/348) 산책 일기 자동 작성 — 저장하는 순간 우리 아이 일기가 써져 있다 | 높음 | 높음(기록 마찰 0) | 높음(공유) | 낮음 | 낮음 | ★★★★★ |
| 2 | [#349](https://github.com/sanghyunbang/pawloop/issues/349) 주간 리포트를 진짜로 — 우리 아이 권장 운동량 대비와 패턴 | 중 | 높음 | 중 | 매우 낮음 | 낮음 | ★★★★ |
| 3 | [#350](https://github.com/sanghyunbang/pawloop/issues/350) 사진 한 장으로 체형 점수(BCS) | 높음 | 중(월 1회) | 중 | 낮음 | 중(의료 경계) | ★★★ |
| 4 | [#351](https://github.com/sanghyunbang/pawloop/issues/351) 배변 사진 건강 체크 | 높음(국내 드묾) | 중~높음 | 중 | 낮음 | 중(개인정보·오판) | ★★★ |
| 5 | [#352](https://github.com/sanghyunbang/pawloop/issues/352) 병원 가기 전 증상 정리 도우미 | 중 | 높음(급할 때) | 중 | 낮음 | 중(의료 경계) | ★★★★ |
| 6 | [#353](https://github.com/sanghyunbang/pawloop/issues/353) 음성으로 산책 중 기록 | 중 | 중 | 낮음 | 낮음(기기 STT) | 낮음 | ★★★ |
| 7 | [#354](https://github.com/sanghyunbang/pawloop/issues/354) 우리 아이 목소리의 산책 코멘트 | 높음 | 낮음~중(애착) | 높음(공유) | 매우 낮음 | 낮음(취향) | ★★★ |
| 8 | [#355](https://github.com/sanghyunbang/pawloop/issues/355) 냄새 도감 · 산책 배지 | 낮음(댕댕워크가 이미) | 낮음 | 중 | 중 | 낮음 | ★★ |
| 9 | [#356](https://github.com/sanghyunbang/pawloop/issues/356) 우리 동네 지식 요약(커뮤니티 RAG) | 중 | 높음(데이터가 쌓이면) | 중 | 중 | 중(출처·오답) | 지금 ★★ · 나중 ★★★★ |
| 10 | [#357](https://github.com/sanghyunbang/pawloop/issues/357) AI 산책 코스 추천 | 높음 | 높음 | 중 | 낮음 | **높음(A안 충돌)** | 위치 신고 뒤 |

## 착수 순서 제안

[#348](https://github.com/sanghyunbang/pawloop/issues/348) → [#349](https://github.com/sanghyunbang/pawloop/issues/349) → [#352](https://github.com/sanghyunbang/pawloop/issues/352) → [#354](https://github.com/sanghyunbang/pawloop/issues/354) → ([#350](https://github.com/sanghyunbang/pawloop/issues/350)·[#351](https://github.com/sanghyunbang/pawloop/issues/351)) → [#353](https://github.com/sanghyunbang/pawloop/issues/353) → [#356](https://github.com/sanghyunbang/pawloop/issues/356)·[#357](https://github.com/sanghyunbang/pawloop/issues/357)·[#355](https://github.com/sanghyunbang/pawloop/issues/355). 이유: 1·2·7 은 **이미 있는 데이터**(산책·케어·프로필)만으로 되고 키 하나면 켜집니다. 5 는 병원 상세 기능([#337](https://github.com/sanghyunbang/pawloop/issues/337))과 붙어야 가치가 납니다. 3·4 는 사진이 들어와서 개인정보와 의료 경계를 먼저 문서로 정리해야 합니다. 9·10 은 데이터와 위치 신고를 기다립니다.

## 채택 표시

| 안 | 상태 |
|:---|:---|
| [#349](https://github.com/sanghyunbang/pawloop/issues/349) 주간 리포트를 진짜로 | **채택** 2026-09-07 → 실행 이슈 [#359](https://github.com/sanghyunbang/pawloop/issues/359) (선행 조건 뒤 착수) |
| [#350](https://github.com/sanghyunbang/pawloop/issues/350) 사진으로 체형 점수 | **채택** 2026-09-07 → 실행 이슈 [#360](https://github.com/sanghyunbang/pawloop/issues/360) (선행 조건 뒤 착수) |
