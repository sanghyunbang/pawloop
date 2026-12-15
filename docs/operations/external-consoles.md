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

## 2. Firebase — 푸시: 안드로이드는 운영에서 동작, 아이폰은 아직

**경로**: console.firebase.google.com → 새 프로젝트 → 앱 추가

| | |
|:---|:---|
| Android 패키지 이름 | `app.pawloop` |
| iOS 번들 ID | `app.pawloop` |
| SHA-1 | **비워 둠** — 서버를 거치는 웹 방식 OAuth 라 필요 없음 |

앱에 Firebase SDK(`firebase_core` · `firebase_messaging`)가 들어 있습니다(2026-09-21, 커밋 `be409855`). `com.google.gms.google-services` 플러그인은 **`google-services.json` 이 있을 때만** 얹습니다(`app/android/app/build.gradle.kts`). 파일이 없으면 푸시 없이 빌드되고 경고만 남습니다. 그래서 릴리스 빌드를 하는 기계에는 이 파일이 있어야 합니다.

### 지금 상태

| | |
|:---|:---|
| 서버 | firebase-admin, `/api/push/tokens`, 설정·음소거 |
| 안드로이드 | **운영에서 동작** — 2026-09-21 실기기 도착 확인, 운영 지표 sent 0→2([#83](https://github.com/sanghyunbang/pawloop/issues/83)) |
| 아이폰 | **아직** — 앱에 `GoogleService-Info.plist` 가 없고, APNs 키는 `Sandbox` 전용이다([#822](https://github.com/sanghyunbang/pawloop/issues/822) · 아래 3장 키 표) |

앱의 `walk_reminder.dart`·`weekly_report_reminder.dart` 는 기기 안에서 예약하는 로컬 알림이고, 서버가 보내는 푸시와는 따로 돕니다.

> 이 장에는 예전에 "앱에 Firebase SDK 가 아예 없다 · 지금 Firebase 를 만들어도 푸시는 안 간다" 고 적혀 있었습니다. 2026-09-21 에 앱까지 이어졌고, 2026-12-15 에 이 장을 고쳤습니다([#915](https://github.com/sanghyunbang/pawloop/issues/915)).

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
| **Services ID** | **앱이 아닌 것** — 웹사이트·서버 | `app.pawloop.signin` ✅ (이름 `Pawloop Sign in`) — 운영 로그인에 쓰는 중([#316](https://github.com/sanghyunbang/pawloop/issues/316)) |

애플 로그인은 두 갈래입니다.

```
아이폰 앱 안에서 버튼    →  OS 가 직접 처리  →  App ID
브라우저를 거쳐          →  웹 방식          →  Services ID + Return URL(https)
```

**우리 앱은 아래쪽입니다.** `social_login_service.dart` 가 브라우저로 `$baseUrl/oauth2/authorization/{provider}` 를 엽니다 — 네이티브 SDK 를 쓰지 않습니다. 그래서 애플이 보기에 웹사이트이고, **Services ID 와 https Return URL 이 필요**합니다.

### Primary App ID — "같은 앱 소속" 이라는 표시

Services ID 와 Key 는 각각 어느 App ID 에 속하는지 적습니다. 지금은 둘 다 **`app.pawloop`** 입니다(2026-12-15 콘솔에서 확인).

**무엇을 정하나.** 애플 로그인 화면과 사용자의 Apple ID 설정에 어느 앱이 보이는지, 그리고 동의를 한 번만 받을 앱 묶음입니다. 사용자 ID(`sub`)는 정하지 않습니다. 애플 기술 지원은 같은 개발자 팀의 모든 앱과 서비스가 같은 사용자 ID 를 받는다고 답했습니다. 자세히는 [애플 로그인의 구성 요소 5장](apple-sign-in.md#5-primary-app-id-는-무엇을-하나).

> 이 자리에는 예전에 "앱 그룹이 다르면 같은 사람에게 다른 ID 를 준다" 고 적혀 있었습니다. 애플 답변과 맞지 않아 2026-12-15 에 고쳤습니다([#913](https://github.com/sanghyunbang/pawloop/issues/913)).

### 키 둘

| 키 | 용도 | 상태 |
|:---|:---|:---|
| `Pawloop APNs` | iOS 푸시 | `Team Scoped (All topics)` 이라 앱 식별자와는 상관없다. 그런데 [APNs 환경](../domain/glossary.md#운영)이 **`Sandbox` 하나뿐**이다. 앱스토어·TestFlight 로 받은 앱은 `Production` 을 쓰므로, 이 키로는 그 앱들에 푸시를 보낼 수 없다 — [#822](https://github.com/sanghyunbang/pawloop/issues/822) |
| `Pawloop Sign in Mac` | 로그인 | 운영 로그인에 쓰는 중. Primary App ID 는 **`app.pawloop`** (2026-12-15 확인). 이름에 "Mac" 이 들어 있지만 Sign in with Apple 키다 |

`.p8` 은 **한 번만** 받을 수 있습니다. 키 상세 화면의 **Download 가 회색**인 것이 그 증거입니다. 잃으면 Revoke 하고 새로 만들어야 합니다.

### 지금 상태

2026-12-14 에 저장소와 이슈 기록으로 맞췄고([#911](https://github.com/sanghyunbang/pawloop/issues/911)), 2026-12-15 에 애플 개발자 사이트 화면을 보고 애플에도 직접 물어서 남은 칸을 확인했습니다([#913](https://github.com/sanghyunbang/pawloop/issues/913)). 애플 로그인은 운영에서 동작하고, 2026-09-18 앱스토어 심사 제출 때 실제로 썼습니다([#316](https://github.com/sanghyunbang/pawloop/issues/316)). 칸마다 어디서 봤는지 적었습니다.

- [x] App ID `app.pawloop` (2026-09-14 생성돼 있었음). Sign in with Apple 이 켜져 있고, 스스로 Primary App ID 다 — Identifiers → `app.pawloop` 의 Capabilities
- [x] 옛 App ID 와 이름으로 구분된다 — Identifiers 목록에서 옛 것은 `Heattrip`, 새 것은 `Pawloop`
- [x] Sign in with Apple 키 `.p8` 발급 — Keys 의 `Pawloop Sign in Mac`
- [x] **Services ID** `app.pawloop.signin` — Identifiers 화면 오른쪽 위 목록을 Services IDs 로 바꾸면 보인다
- [x] 키와 Services ID 의 Primary App ID 가 둘 다 `app.pawloop` — 키는 Keys → `Pawloop Sign in Mac` 의 Enabled Services 줄, Services ID 는 Sign In with Apple 옆 Configure 창
- [x] 돌아올 주소 `https://api.pawloop.app/login/oauth2/code/apple` 이 등록돼 있다 — 아래 "돌아올 주소 확인하는 법"
- [x] APNs 키 발급 — 다만 환경이 `Sandbox` 하나뿐이다(위 키 표)
- [ ] 앱스토어 앱에 푸시할 수 있는 `Production` 키를 Firebase 콘솔에 올리기 — 아이폰 푸시, [#822](https://github.com/sanghyunbang/pawloop/issues/822)

#### 돌아올 주소 확인하는 법

Services ID 의 Configure 창에서 Website URLs 칸이 비어 보였지만, 애플은 우리 돌아올 주소를 받아 줍니다(2026-12-15). 그러니 그 칸만 보고 "등록 안 됨" 으로 판단하지 않습니다. 대신 애플에 직접 묻습니다. 브라우저로 아래 주소를 열고, 로그인은 하지 않고 닫습니다.

```
https://appleid.apple.com/auth/authorize?response_mode=form_post&response_type=code&client_id=app.pawloop.signin&scope=openid%20email&state=check&redirect_uri=https%3A%2F%2Fapi.pawloop.app%2Flogin%2Foauth2%2Fcode%2Fapple
```

- 애플 로그인 화면이 열리면 등록된 주소입니다
- `Invalid web redirect url.` 이 뜨면 등록되지 않은 주소입니다. 2026-12-15 에 주소 끝을 일부러 바꿔 넣어 이 거절을 직접 봤습니다

서버는 `/.well-known/apple-developer-domain-association.txt` 를 내보내지 않습니다(`backend/Caddyfile` 에 자리만 있습니다). 그래도 애플은 위 주소를 받아 줍니다. 예전에 한 번 도메인 확인을 거쳤는지는 기록이 없어 모릅니다.

## 4. 구글 OAuth ✅ — 운영에서 동작

구글은 **원시 IP 를 리다이렉트 주소로 못 씁니다.** https 도 함께 요구합니다(localhost 만 예외). 그래서 도메인과 HTTPS 를 먼저 만들었습니다([#608](https://github.com/sanghyunbang/pawloop/issues/608) · [#609](https://github.com/sanghyunbang/pawloop/issues/609)).

리다이렉트: `https://api.pawloop.app/login/oauth2/code/google`

2026-09-17 에 운영에서 실기기로 구글 동의까지 가고, 서버가 로그인을 성공으로 처리하는 것을 봤습니다(PR [#651](https://github.com/sanghyunbang/pawloop/pull/651)).

- [ ] **확인 필요** — 동의 화면의 게시 상태가 **프로덕션**인지. 테스트 상태면 등록한 테스트 사용자만 로그인됩니다. Google Cloud 콘솔 → API 및 서비스 → OAuth 동의 화면에서 봅니다

## 5. 카카오 ✅ — 운영에서 동작

리다이렉트: `https://api.pawloop.app/login/oauth2/code/kakao`

카카오는 http 도 받지만 우리는 https 로 통일합니다.

2026-09-17 에 운영에서 실기기로 카카오 로그인을 했고, 서버가 정상 처리해 콜백이 앱에 도착했습니다([#655](https://github.com/sanghyunbang/pawloop/issues/655)).

- [ ] **확인 필요** — 동의 화면의 앱 아이콘과 회사 이름. 그날 옛 아이콘과 철자가 틀린 회사 이름이 보였습니다([#655](https://github.com/sanghyunbang/pawloop/issues/655)). 카카오 개발자 콘솔 → 내 애플리케이션 → 앱 설정 → 일반에서 고칩니다. 지금 고쳐져 있는지는 확인하지 못했습니다

## 6. Google Play Console ⬜ — 계정도 앱도 아직 없음

서명된 릴리스 빌드는 이제 있습니다. 같은 업로드 키로 서명한 빌드를 원스토어에 내고 있습니다([출시 기록](../release/release-log.md)). 플레이에는 아직 개발자 계정도 앱도 없습니다. **안드로이드는 당분간 원스토어로만 내고, 플레이는 iOS 다음에 합니다**(2026-12-15 결정).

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
