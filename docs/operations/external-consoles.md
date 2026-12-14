# 외부 콘솔 설정 — Apple · Firebase · 네이버 · 구글 · 카카오 (살아 있는 문서)

> 2026-12-10 에 깃헙 이슈 [#611](https://github.com/sanghyunbang/pawloop/issues/611) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

외부 콘솔에서 무엇을 어떻게 등록했는지, 왜 그렇게 했는지를 남깁니다. 반년 뒤에 "이거 왜 이렇게 되어 있지" 를 묻게 되는 자리들입니다.

키 **값**은 여기 안 적습니다. 값의 목록과 확인 방법은 [외부 API 키 목록](external-keys.md), 실제 값은 `.env` 와 SSM 에 있습니다.

---

## 왜 지금 한꺼번에 하나

앱 식별자를 옛 식별자(값은 [결정 기록](../adr/decision-log.md)에 있습니다) → **`app.pawloop`** 으로 옮겼습니다([#597](https://github.com/sanghyunbang/pawloop/issues/597), PR [#610](https://github.com/sanghyunbang/pawloop/issues/610)). 아래 콘솔들이 **전부 그 식별자에 묶여** 등록됩니다.

```mermaid
flowchart LR
    P["app.pawloop"] --> N["네이버 지도<br/>패키지 허용목록"]
    P --> F["Firebase<br/>앱 등록"]
    P --> A["Apple<br/>App ID"]
    D["pawloop.app"] --> G["구글 OAuth<br/>리다이렉트"]
    D --> K["카카오<br/>리다이렉트"]
    D --> S["Apple Services ID<br/>Return URL"]
    A --> S
```

왼쪽 셋은 **식별자만** 있으면 됩니다. 오른쪽 셋은 **도메인과 HTTPS 서버**가 있어야 합니다([#609](https://github.com/sanghyunbang/pawloop/issues/609)).

---

## 1. 네이버 클라우드 — 지도 ✅

**경로**: `☰ Menu` → All Services → **Application Services** → **Maps** → **Application**

> ⚠️ `AI·NAVER API` → Application 이 아닙니다. 거기는 **CLOVA 전용**입니다. 옛 Classic 시절 문서를 보고 한 번 헤맸습니다. 한국 리전은 Classic 을 더 이상 제공하지 않습니다.

| | |
|:---|:---|
| Application | `Pawloop` (구 `HeatTrip`) |
| API 선택 | **Dynamic Map 만** — 좌표 변환은 카카오를 씁니다 |
| Android 패키지 이름 | 옛 식별자 · **`app.pawloop`** 둘 다 |
| iOS Bundle ID | 〃 |

**기존 애플리케이션을 고쳤습니다 — 새로 만들지 않았습니다.** 새로 만들면 Client ID 가 바뀌어 `app/dart-define.json` 도 고쳐야 합니다. 옛 패키지명을 지우지 않은 것은 그 패키지로 깔린 앱이 기기에 남아 있을 수 있어서입니다.

이 Client ID 는 **비밀이 아닙니다** — APK 안에 실려 나가고, 보호 장치는 "등록된 패키지명에서만 통한다" 입니다.

## 2. Firebase — 푸시 (등록만)

**경로**: console.firebase.google.com → 새 프로젝트 → 앱 추가

| | |
|:---|:---|
| Android 패키지 이름 | `app.pawloop` |
| iOS 번들 ID | `app.pawloop` |
| SHA-1 | **비워 둠** — 서버를 거치는 웹 방식 OAuth 라 필요 없음 |

**"Firebase SDK 추가" 단계의 gradle 편집은 하지 않았습니다.** 지금 앱에 Firebase SDK 가 **아예 없습니다** — `pubspec.yaml` 에 `firebase_core`·`firebase_messaging` 이 없고 `com.google.gms.google-services` 플러그인도 없습니다. 그 플러그인만 넣으면 `google-services.json` 을 반드시 요구해서 **빌드가 깨집니다.**

### 푸시는 반쪽입니다

| | |
|:---|:---|
| 서버 | 준비 끝 — firebase-admin, `/api/push/tokens`, 설정·음소거 |
| 앱 | **토큰을 만드는 코드가 없음** |

앱의 `walk_reminder.dart`·`weekly_report_reminder.dart` 는 기기 안에서 예약하는 로컬 알림이고, 그 파일들이 스스로 *"서버가 보내는 알림([#83](https://github.com/sanghyunbang/pawloop/issues/83), FCM)과 아무 관계가 없다"* 고 적어 두고 있습니다. **지금 Firebase 를 만들어도 푸시는 안 갑니다.** → [#83](https://github.com/sanghyunbang/pawloop/issues/83)

### 파일 셋의 성격이 다릅니다

| 파일 | 어디에 | 비밀인가 |
|:---|:---|:---|
| `google-services.json` | `app/android/app/` | **아니다** — APK 안에 실려 나간다. gitignore 인 것은 관례일 뿐 |
| `GoogleService-Info.plist` | `app/ios/Runner/` | 〃 |
| **서비스 계정 JSON** | 서버 (나중에 SSM) | **그렇다** — 프로젝트 전체 권한. 채팅·이슈에 붙이지 않는다 |

## 3. Apple

**경로**: developer.apple.com → Account → Certificates, Identifiers & Profiles

### Identifiers 안에는 두 종류가 있다

| | 무엇의 신분 | 우리 것 |
|:---|:---|:---|
| **App ID** | **앱**. 번들 ID 와 같다 | `app.pawloop` ✅ (2026-09-14 생성) |
| **Services ID** | **앱이 아닌 것** — 웹사이트·서버 | 있음 ✅ — 운영 로그인에 쓰는 중([#316](https://github.com/sanghyunbang/pawloop/issues/316)). 식별자가 `app.pawloop.signin` 인지는 확인 필요 |

애플 로그인은 두 갈래입니다.

```
아이폰 앱 안에서 버튼    →  OS 가 직접 처리  →  App ID
브라우저를 거쳐          →  웹 방식          →  Services ID + Return URL(https)
```

**우리 앱은 아래쪽입니다.** `social_login_service.dart` 가 브라우저로 `$baseUrl/oauth2/authorization/{provider}` 를 엽니다 — 네이티브 SDK 를 쓰지 않습니다. 그래서 애플이 보기에 웹사이트이고, **Services ID 와 https Return URL 이 필요**합니다.

### Primary App ID — "같은 앱 소속" 이라는 표시

Services ID 와 Key 는 각각 어느 App ID 에 속하는지 적습니다.

**왜 중요한가.** 애플은 사용자마다 고유 ID(`sub`)를 주는데 **앱 그룹이 다르면 같은 사람에게 다른 ID 를 줍니다.** 그룹이 어긋나면 앱에서 로그인한 사람과 웹에서 로그인한 사람이 **다른 사람**으로 보이고, DB 에 계정이 둘 생깁니다.

### 키 둘

| 키 | 용도 | 상태 |
|:---|:---|:---|
| `Pawloop APNs` | iOS 푸시 | **손댈 것 없음** — `Team Scoped (All topics)` 이라 패키지명과 무관하다 |
| `Pawloop Sign in with Apple` | 로그인 | 운영 로그인에 쓰는 중. Primary App ID 는 예전에 **옛 식별자**였고, 지금 값은 확인 필요. 옛 식별자여도 **바로 바꾸지 않는다** — [애플 로그인의 구성 요소 6장](apple-sign-in.md#6-이제는-바꾸면-계정이-갈린다) |

`.p8` 은 **한 번만** 받을 수 있습니다. 키 상세 화면의 **Download 가 회색**인 것이 그 증거입니다. 잃으면 Revoke 하고 새로 만들어야 합니다.

### 지금 상태

2026-12-14 에 저장소와 이슈 기록으로 다시 맞췄습니다([#911](https://github.com/sanghyunbang/pawloop/issues/911)). 애플 로그인은 운영에서 동작하고, 2026-09-18 앱스토어 심사 제출 때 실제로 썼습니다([#316](https://github.com/sanghyunbang/pawloop/issues/316)). 체크한 칸은 이 근거로 확인한 것입니다. 빈 칸은 애플 개발자 사이트에서만 보여서 아직 확인하지 못한 것이고, 칸마다 보는 곳을 적었습니다.

- [x] App ID `app.pawloop` (2026-09-14 생성돼 있었음)
- [x] Sign in with Apple 키 `.p8` 발급
- [x] APNs 키 발급 — `Team Scoped (All topics)` 이라 패키지명과 무관, 손댈 것 없음
- [x] **Services ID** — 우리 로그인은 웹 방식이라 Services ID 가 없으면 열리지 않습니다. 운영에서 로그인이 되니 있습니다
- [ ] Services ID 의 식별자가 `app.pawloop.signin` 인지 — Identifiers 화면 오른쪽 위 목록을 Services IDs 로 바꿔서 봅니다
- [ ] 키와 Services ID 의 Primary App ID 가 `app.pawloop` 인지 — Keys → `Pawloop Sign in with Apple` 화면, 그리고 Services ID 화면의 Sign In with Apple 옆 Configure. 옛 식별자로 되어 있어도 **바로 바꾸지 않습니다**([6장](apple-sign-in.md#6-이제는-바꾸면-계정이-갈린다))
- [ ] App ID `app.pawloop` 에 Sign in with Apple 이 켜져 있는지 — Identifiers → `app.pawloop` 의 Capabilities
- [ ] 옛 App ID 의 Description 을 구분되게 바꾸기 (식별자는 못 바꾸지만 이름표는 바꾼다) — Identifiers 목록의 이름 칸
- [ ] 도메인 소유 확인 — 서버는 `/.well-known/apple-developer-domain-association.txt` 를 내보내지 않습니다(`backend/Caddyfile` 에 자리만 있습니다). 그런데도 운영에서 로그인이 됩니다. 애플 쪽에서 이 도메인이 어떤 상태로 보이는지 — Services ID 의 Configure 화면
- [ ] APNs 키를 Firebase 콘솔에 올리기 — 아이폰 푸시, [#822](https://github.com/sanghyunbang/pawloop/issues/822)

## 4. 구글 OAuth ⬜ — 도메인 뒤

구글은 **원시 IP 를 리다이렉트 주소로 못 씁니다.** https 도 함께 요구합니다(localhost 만 예외). 그래서 도메인 + HTTPS 가 전제입니다. 확인한 출처는 [#608](https://github.com/sanghyunbang/pawloop/issues/608).

리다이렉트: `https://api.pawloop.app/login/oauth2/code/google`

## 5. 카카오 ⬜ — 도메인 뒤

리다이렉트: `https://api.pawloop.app/login/oauth2/code/kakao`

카카오는 http 도 받지만 우리는 https 로 통일합니다.

## 6. Google Play Console ⬜ — 서명된 릴리스 빌드 뒤

**첫 업로드 때 패키지명이 고정됩니다.** 그 뒤에는 못 바꿉니다 — [#597](https://github.com/sanghyunbang/pawloop/issues/597) 을 먼저 끝낸 이유입니다.

---

## 백엔드 주소를 `api.pawloop.app` 으로 정한 이유

`pawloop.app` 은 비워 둡니다. **애플과 구글 모두 스토어 등록에 공개 접근 가능한 개인정보처리방침 URL 을 요구**하는데, API 서버가 그 자리를 차지하면 둘 곳이 없어집니다. DNS 레코드 하나 더 만드는 것뿐이라 비용은 0 입니다.

## 값을 어디 두나

| | |
|:---|:---|
| 비밀이 아닌 식별자 (Team ID · Key ID · 지도 Client ID) | 필요하면 [외부 API 키 목록](external-keys.md) 에 적는다 |
| 비밀 (`.p8` · 서비스 계정 JSON · API 키) | `.env` → SSM SecureString. **채팅·이슈에 붙이지 않는다** |
| 앱이 쓰는 값 | `app/dart-define.json` (gitignore, `app/.gitignore:58`) |
