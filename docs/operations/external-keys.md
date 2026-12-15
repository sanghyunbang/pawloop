# 외부 API 키·승인 목록 — 공공데이터 여덟 전부 승인 (남은 것은 아이폰 푸시 키 · Google Play 계정)

> 2026-12-10 에 깃헙 이슈 [#393](https://github.com/sanghyunbang/pawloop/issues/393) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 키를 새로 받거나 승인이 나면 여기 표를 고칩니다.
> 확인은 손으로 하지 않습니다 — `bash scripts/check-external-keys.sh` 가 API 를 실제로 불러 답합니다.

사람이 직접 받아야 하는 외부 키·승인을 한 장에 모았습니다. **2026-09-08 에 하나씩 실제로 불러 확인한 결과**이고, 추측이 아닙니다.

## 한눈에 보기

| | 받은 것 | 남은 것 |
|:---|---:|---:|
| 공공데이터포털 | **8** | 0 |
| 로그인·지도·저장소·경로·푸시 | **7** | 1 |
| 스토어 계정 | **2** | 1 |

- 로그인·지도·저장소·경로·푸시의 일곱: 카카오 · 구글 · 애플 로그인 · 네이버 지도 · AWS · OpenRouteService · Firebase(안드로이드 푸시). 남은 하나는 아이폰 푸시에 쓸 `Production` APNs 키입니다(3장 · 4장)
- 스토어 계정의 둘: 원스토어 · Apple Developer Program. 남은 하나는 Google Play 입니다(6장)
- 위치기반서비스사업 신고는 세지 않았습니다. 지금은 하지 않기로 했습니다(5장 · [#200](https://github.com/sanghyunbang/pawloop/issues/200))

**지금 앱이 기대고 있는 것은 전부 살아 있습니다.** 2026-12-15 에 이 표를 다시 셌습니다([#915](https://github.com/sanghyunbang/pawloop/issues/915)).

---

## 1. 이미 받은 것 — 오늘 불러서 확인했습니다

공공데이터포털은 **계정 하나에 인증키 하나**지만, **API 마다 활용신청이 따로**입니다. 그래서 "키는 있는데 이 API 만 안 된다" 가 정상적으로 일어납니다. 아래 여덟은 실제로 응답을 받았습니다.

| API | 어디에 쓰나 | 오늘 응답 |
|:---|:---|:---|
| [한국관광공사_반려동물_동반여행_서비스](https://www.data.go.kr/data/15135102/openapi.do) | 지도의 동반가능 장소(여행지·카페·레포츠·숙박·쇼핑·문화) | `resultCode 0000` |
| [한국관광공사_국문 관광정보 서비스_GW](https://www.data.go.kr/data/15101578/openapi.do) | 장소 상세의 개요 문단 | `resultCode 0000` |
| [한국관광공사_두루누비 정보 서비스_GW](https://www.data.go.kr/data/15101974/openapi.do) | 산책로(걷기여행길)와 그 선 | `resultCode 0000` |
| [행정안전부_동물_동물병원 조회서비스](https://www.data.go.kr/data/15154952/openapi.do) | 지도의 동물병원 | 실데이터 |
| [행정안전부_동물_동물판매업 조회서비스](https://www.data.go.kr/data/15155083/openapi.do) | 지도의 펫샵 | 실데이터 |
| [기상청_단기예보 조회서비스](https://www.data.go.kr/data/15084084/openapi.do) (초단기실황) | 산책 안전 지수의 기온·습도·강수 | `resultCode 00` |
| [한국환경공단_에어코리아_측정소정보](https://www.data.go.kr/data/15073877/openapi.do) | 격자에서 가장 가까운 측정소 찾기 | 실데이터 (2026-09-08 승인) |
| [한국환경공단_에어코리아_대기오염정보](https://www.data.go.kr/data/15073861/openapi.do) | 산책 안전 지수의 미세먼지 | 실데이터 (2026-09-08 승인) |

넷은 서버의 `backend/.env` 에 자리가 있고 채워져 있습니다.

| 키 | 어디에 쓰나 | 상태 |
|:---|:---|:---|
| 카카오 로그인 (`KAKAO_CLIENT_ID`·`KAKAO_CLIENT_SECRET`) | 소셜 로그인 | 채워짐 |
| 구글 로그인 (`GOOGLE_CLIENT_ID`·`GOOGLE_CLIENT_SECRET`) | 소셜 로그인 | 채워짐 |
| 네이버 지도 (`NAVER_MAP_CLIENT_ID`) | 앱의 지도 SDK | 채워짐 — 앱에는 `--dart-define` 으로만 들어갑니다 |
| AWS S3 · CloudFront (`AWS_*`) | 사진 업로드·전송 | 채워짐 |
| OpenRouteService (`ORS_API_KEY`) | 코스 경로·왕복 산책 코스 추천([#725](https://github.com/sanghyunbang/pawloop/issues/725)) — 서버에서만 부름 | 채워짐 (2026-09-20 발급, Basic Key · 실제로 불러 200 확인, 한도 헤더 200 — 하루/분당은 대시보드 Key Quotas 로 확정) |

> 네이버 지도 키는 **앱 바이너리에 남는 유일한 과금성 자격증명**입니다(`docs/archive/build-2026-09/implementation-status.md`). 콘솔에서 이 Client ID 에 안드로이드 패키지명 `app.pawloop` 이 등록돼 있어야 합니다(#597 로 바뀐 지금의 `applicationId`). 키 없이 빌드하면 지도 자리에 안내 카드가 뜨고 앱은 계속 돕니다([#182](https://github.com/sanghyunbang/pawloop/issues/182)).

---

## 2. ~~지금 바로 받을 수 있는 것~~ — 에어코리아 둘: **끝났습니다** ([#336](https://github.com/sanghyunbang/pawloop/issues/336))

- [x] **사람 손** — [한국환경공단_에어코리아_측정소정보](https://www.data.go.kr/data/15073877/openapi.do) 활용신청 (2026-09-08)
- [x] **사람 손** — [한국환경공단_에어코리아_대기오염정보](https://www.data.go.kr/data/15073861/openapi.do) 활용신청 (2026-09-08)

승인이 났는데도 미세먼지가 안 붙어서 하나를 더 고쳤습니다 — **우리 쪽 오퍼레이션 이름이 틀렸습니다**([#397](https://github.com/sanghyunbang/pawloop/issues/397)). 게이트웨이가 주던 `NO_OPENAPI_SERVICE_ERROR` 가 "아직 신청 전" 과 화면에서 똑같이 보여서 몰랐습니다.

지금은 실제 값이 붙습니다:

| 격자 | pm10 | pm25 | 측정소 |
|:---|---:|---:|:---|
| 서울시청 | 23 | 10 | 강변북로 |
| 부산 | 16 | 16 | 연산동 |

자세한 것은 [#336 댓글](https://github.com/sanghyunbang/heattrip/issues/336#issuecomment-5578979563).

---

## 3. Apple — 로그인은 운영에서 동작 ([#316](https://github.com/sanghyunbang/pawloop/issues/316) · [#822](https://github.com/sanghyunbang/pawloop/issues/822))

iOS 는 2026-09-18 에 앱스토어 심사에 냈고, 그때 운영에서 애플 로그인을 실제로 썼습니다([#316](https://github.com/sanghyunbang/pawloop/issues/316)). 콘솔의 세부 상태는 [외부 콘솔 설정 3장](external-consoles.md#3-apple)에 있습니다.

- [x] **사람 손** — Apple Developer Program 등록 (USD 99/년). 아래 둘이 같은 계정을 씁니다. — 앱스토어 심사 제출에 썼습니다
- [x] **사람 손** — Sign in with Apple 키 넷: App ID · Services ID(`APPLE_CLIENT_ID`) · Key(`APPLE_KEY_ID` + `.p8` → `APPLE_PRIVATE_KEY`) · Team ID(`APPLE_TEAM_ID`) — 운영에서 로그인이 됩니다. 클릭 단위 절차는 **[#316](https://github.com/sanghyunbang/pawloop/issues/316)**
- [x] **사람 손** — APNs 키(`.p8`) 발급 — 푸시 알림용. 다만 [APNs 환경](../domain/glossary.md#운영)이 `Sandbox` 하나뿐이라 앱스토어 앱에는 쓸 수 없습니다([외부 콘솔 설정 3장](external-consoles.md#3-apple)). `Production` 키를 만들어 Firebase 에 올리는 일은 **[#822](https://github.com/sanghyunbang/pawloop/issues/822)**

> **`.p8` 파일 내용은 서버의 `backend/.env` 에만** 넣습니다. 채팅으로도, 이슈로도 보내지 마십시오.

서버의 키 셋(`APPLE_TEAM_ID` · `APPLE_KEY_ID` · `APPLE_PRIVATE_KEY`) 가운데 하나라도 비면: 서버는 뜨고 카카오·구글은 그대로입니다. Apple 버튼은 어느 플랫폼에서나 보이지만([#544](https://github.com/sanghyunbang/pawloop/issues/544)), 눌러도 `error=apple_not_configured` 로 돌아옵니다(`AppleSignInProperties`).

---

## 4. 푸시 — Firebase: 안드로이드는 운영에서 동작 ([#83](https://github.com/sanghyunbang/pawloop/issues/83) · [#822](https://github.com/sanghyunbang/pawloop/issues/822))

안드로이드 푸시는 2026-09-21 에 운영에서 실기기 도착까지 확인했습니다([#83](https://github.com/sanghyunbang/pawloop/issues/83)). 앱의 Firebase 설정과 서버 쪽은 [외부 콘솔 설정 2장](external-consoles.md#2-firebase--푸시-안드로이드는-운영에서-동작-아이폰은-아직)에 있습니다.

- [x] **사람 손** — Firebase 프로젝트를 만들고 안드로이드 앱(`app.pawloop`)을 등록해 `google-services.json` 받기 — 앱에 들어 있고(gitignore), 서버에는 서비스 계정 JSON 이 있습니다
- [ ] **사람 손** — iOS 를 낼 때 `GoogleService-Info.plist` 와 APNs `.p8`(3번의 키는 `Sandbox` 전용이라, 앱스토어 앱에 쓸 `Production` 키가 따로 필요합니다 — [#822](https://github.com/sanghyunbang/pawloop/issues/822))

저녁 산책 알림([#341](https://github.com/sanghyunbang/pawloop/issues/341))은 **푸시가 아닙니다** — 기기 안에서 예약하는 알림이라 Firebase 없이 이미 돕니다. 푸시가 필요한 것은 "앱이 꺼져 있을 때 가족의 채팅·케어 기록을 알리는 것" 입니다.

---

## 5. 키가 아니라 신고 — 지금은 하지 않습니다 ([#200](https://github.com/sanghyunbang/pawloop/issues/200) · [#235](https://github.com/sanghyunbang/pawloop/issues/235))

**2026-09-14 에 사업자등록도 위치기반서비스사업 신고(위치정보법 제9조, 방송통신위원회)도 지금은 하지 않기로 했습니다**([#200](https://github.com/sanghyunbang/pawloop/issues/200)). 지금 빌드는 좌표를 서버로 보내지 않아 신고 대상이 아니고, 스토어와 로그인도 사업자 없이 됩니다.

**다만 이 둘이 끝나야 켜지는 기능들이 있습니다.** 지금은 좌표가 기기 밖으로 한 걸음도 안 나가는 A안([#235](https://github.com/sanghyunbang/pawloop/issues/235))이고, 그래서:

| 지금 꺼져 있는 것 | 왜 |
|:---|:---|
| 내 경로를 코스로 남기기 · 이웃 코스 보기 ([#339](https://github.com/sanghyunbang/pawloop/issues/339)) | 코스의 선은 서버가 산책 경로를 베껴 만드는데, 그 경로가 안 올라갑니다 |
| AI 산책 코스 추천 ([#357](https://github.com/sanghyunbang/pawloop/issues/357)) | 같은 이유 |
| 가족의 "오늘 걸은 거리" 카드 | 서버가 거리를 모릅니다 |

신고가 끝나면 `--dart-define=UPLOAD_LOCATION=true` 한 줄로 셋이 함께 돌아옵니다. 코드는 이미 그 자리에 있습니다.

---

## 6. 스토어 계정

- [x] **원스토어 개발자** — 있습니다. 2.0.0 을 내고 있습니다([출시 기록](../release/release-log.md))
- [x] **Apple Developer Program** — 있습니다(3장)
- [ ] **사람 손** — Google Play 개발자 계정 (일회 USD 25) — 아직 없습니다. **안드로이드는 당분간 원스토어로만 내고, 플레이는 iOS 다음에 합니다**(2026-12-15 결정). 개인 계정이면 프로덕션에 내기 전에 비공개 테스트를 거쳐야 한다고 2026-09 에 적어 두었습니다([#200](https://github.com/sanghyunbang/pawloop/issues/200)). 플레이를 시작할 때 구글 안내를 다시 확인합니다

---

## 7. 없어도 되는 것 셋 — 하나는 지금 채웁니다

비어 있어도 서버가 뜨고 아무 기능도 안 죽습니다. 앞의 둘은 지금 안 채우고, **신고 웹훅은 채웁니다** — 애플에 "24시간 내 처리" 를 약속해 둬서 신고가 들어온 것을 알아야 합니다([#707](https://github.com/sanghyunbang/pawloop/issues/707)).

| 키 | 없으면 | 있으면 |
|:---|:---|:---|
| `OPENAI_API_KEY` | 오류 로그 요약이 안 만들어집니다 | 서버 오류를 한 줄로 요약해 줍니다 |
| `SLACK_WEBHOOK_URL` | `[SLACK] webhook url is empty` 경고 한 줄 | 서버 경보가 슬랙으로 옵니다 |
| `SLACK_REPORT_WEBHOOK_URL` | 신고는 저장되지만 **아무도 모릅니다** — `신고 알림이 안 나갔다` 경고와 실패 카운터만 오릅니다 | 신고가 들어올 때마다 슬랙 채널에 한 줄. 에러 알림과 **다른 채널**의 URL 이어야 하고, 절차는 [운영 배포 절차](prod-deploy.md) |

---

## 8. 안 쓰는데 `backend/.env` 에 남아 있는 것 셋 — 결정 하나

코드에서 참조가 **0** 인 것을 확인했습니다. 지우면 깔끔하지만 **제가 임의로 지우지 않겠습니다.**

| 키 | 왜 안 쓰나 |
|:---|:---|
| `NAVER_CLIENT_ID` · `NAVER_CLIENT_SECRET` | 네이버 **로그인**을 공급자에서 뺐습니다(ADR-0010). `application-*.properties` 에 등록이 없습니다. 지도 키(`NAVER_MAP_CLIENT_ID`)와는 **다른 것**이라 그건 그대로 씁니다 |
| `KAKAO_REST_API_KEY` · `KAKAO_API_BASE_URL` | 지금은 `src/main/resources` 에 `kakao.api.*` 참조가 없습니다. **다만 지우면 안 됩니다** — 2026-09-08 확인 결과 이 키로 카카오 주소검색이 그대로 동작하고, [#346](https://github.com/sanghyunbang/pawloop/issues/346) 의 전국길 표준데이터는 좌표가 없어 주소를 좌표로 바꿀 때 이 키가 필요합니다 |
| `app/.env` 전체 | 앱이 `.env` 를 **안 읽습니다**. `flutter_dotenv` 를 걷어냈고([#29](https://github.com/sanghyunbang/pawloop/issues/29)) 지금은 `--dart-define` 뿐입니다. 그 안의 `YOUR_DECODING_SERVICE_KEY` 는 아무도 안 봅니다 |

- [x] **주석으로 내렸습니다**(2026-09-08 결정). **값은 안 지웠습니다** — 줄 앞에 `#` 을 붙이고 왜 안 쓰는지 한 줄을 위에 남겼습니다. 되살릴 때 값을 다시 받으러 가지 않아도 됩니다.
  - `backend/.env` — `NAVER_CLIENT_ID` · `NAVER_CLIENT_SECRET` · `KAKAO_API_BASE_URL` · `KAKAO_REST_API_KEY` (마지막 둘은 **주석에 "지우지 말 것" 을 적어 뒀습니다** — [#346](https://github.com/sanghyunbang/pawloop/issues/346) 이 쓸 자리입니다)
  - `app/.env` — `YOUR_DECODING_SERVICE_KEY`, 그리고 맨 위에 **"이 파일은 앱이 읽지 않는다"** 를 박았습니다(값은 빌드할 때 베껴 쓰는 메모라 남겼습니다)
  - 백업: `backend/.env.bak-before-393` · `app/.env.bak-before-393`
  - 고친 뒤 서버를 띄워 확인했습니다 — 부팅·카카오·구글·지도 모두 그대로입니다.

> 예전 `app/.env` 에 있던 공공데이터 키는 **한 번 앱에 실려 나간 적이 있는 값**입니다([#29](https://github.com/sanghyunbang/pawloop/issues/29) 이전). 지금은 서버만 씁니다만, 마음에 걸리시면 공공데이터포털에서 **인증키 재발급**을 한 번 하시는 것이 안전합니다 — 서버 `backend/.env` 만 갈아 끼우면 되고 앱은 손댈 것이 없습니다.

---

## 어떻게 확인하나 — 손으로 세지 않습니다

```bash
bash scripts/check-external-keys.sh          # API 여덟 + .env 자리 점검
bash scripts/check-external-keys.sh public   # API 만
```

- API 를 **실제로 부릅니다.** 승인 대기(`SERVICE_KEY_IS_NOT_REGISTERED_ERROR`)와 진짜 고장을 갈라서 보여 줍니다.
- **키를 찍지 않습니다.** 응답에 섞여 와도 `«KEY»` 로 가리고, `backend/.env` 는 이름과 채움 여부만 읽습니다. 출력을 그대로 여기 붙여도 됩니다.
- 새 키를 `backend/.env` 에 넣기 전에 먼저 물어볼 수 있습니다: `PUBLIC_DATA_SERVICE_KEY=… bash scripts/check-external-keys.sh public`
- 지금 기대고 있는 API 중 하나라도 죽어 있으면 **1 로 끝납니다**. 아직 신청 안 한 것은 실패로 세지 않습니다 — 기다리는 것과 깨진 것은 다릅니다.

관련: [#336](https://github.com/sanghyunbang/pawloop/issues/336)(미세먼지) · [#316](https://github.com/sanghyunbang/pawloop/issues/316)(Apple) · [#83](https://github.com/sanghyunbang/pawloop/issues/83)(푸시) · [#200](https://github.com/sanghyunbang/pawloop/issues/200)(신고) · [#235](https://github.com/sanghyunbang/pawloop/issues/235)(A안) · [#40](https://github.com/sanghyunbang/pawloop/issues/40)(키를 서버 뒤로) · [#29](https://github.com/sanghyunbang/pawloop/issues/29)(`.env` 를 앱에서 걷어냈다) · [#182](https://github.com/sanghyunbang/pawloop/issues/182)(지도 키 없을 때)
