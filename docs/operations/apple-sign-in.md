# 애플 로그인의 구성 요소 — App ID · Services ID · Primary App ID · Key 가 각각 무엇이고 어디서 쓰이나

> 2026-12-10 에 깃헙 이슈 [#612](https://github.com/sanghyunbang/pawloop/issues/612) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

애플 로그인의 구성 요소 넷(App ID · Services ID · Primary App ID · Key)이 각각 무엇이고 **언제 어디서 쓰이는지** 적습니다. 값은 여기 안 적습니다 — [외부 콘솔 설정](external-consoles.md) · [외부 API 키 목록](external-keys.md) 참조.

콘솔 작업 자체의 진행 상황은 [외부 콘솔 설정](external-consoles.md) 에 있습니다. 여기는 **왜 그렇게 되어야 하는가** 입니다.

---

## 1. 먼저, 우리 앱이 로그인하는 방식

애플 로그인은 **두 갈래**가 있고, 어느 쪽이냐에 따라 필요한 것이 완전히 달라집니다.

```mermaid
flowchart TD
    Q{"앱이 로그인을<br/>어떻게 시작하나"}
    Q -->|"iOS 네이티브 SDK<br/>(ASAuthorizationController)"| A["OS 가 직접 처리<br/><b>App ID</b> 를 쓴다<br/>돌아올 주소가 필요 없다"]
    Q -->|"브라우저를 연다"| B["웹사이트로 취급된다<br/><b>Services ID</b> 가 필요하다<br/><b>https Return URL</b> 이 필요하다"]

    style B fill:#ffebee,stroke:#c62828,stroke-width:3px
```

**우리는 오른쪽입니다.** 증거는 앱 코드입니다.

```
app/lib/features/auth/service/social_login_service.dart:137
  url: '$baseUrl/oauth2/authorization/$provider?state=$state'
```

브라우저를 열어 **우리 서버**로 보내고, 서버가 공급자로 넘깁니다. `pubspec.yaml` 에 애플·구글·카카오 네이티브 SDK 가 하나도 없습니다.

이 선택은 셋(구글·카카오·애플)을 **한 가지 방식으로** 다루려고 한 것입니다. 대가가 바로 이것입니다 — **도메인과 HTTPS 가 로그인의 전제 조건이 됩니다.**

## 2. 로그인 한 번에 무슨 일이 일어나나

```mermaid
sequenceDiagram
    autonumber
    participant 앱 as Pawloop 앱
    participant 브 as 브라우저
    participant 서 as 우리 서버<br/>api.pawloop.app
    participant 애 as 애플

    앱->>브: api.pawloop.app/oauth2/authorization/apple 열기
    브->>서: GET
    서-->>브: 애플로 리다이렉트<br/>client_id=app.pawloop.signin
    Note right of 서: 여기 들어가는 것이<br/><b>Services ID</b>
    브->>애: 로그인 화면
    Note over 애: 사용자에게 <b>Primary App ID</b> 의<br/>아이콘·약관·개인정보처리방침이 보인다
    애-->>브: 승인 후 되돌림
    브->>서: POST /login/oauth2/code/apple (code)
    Note right of 서: 이 주소가 <b>Return URL</b><br/>애플은 https 만 받는다
    서->>애: 토큰 교환 요청<br/>client_id + client_secret + code
    Note right of 서: client_secret 은 <b>.p8 로 서명한 JWT</b>
    애-->>서: id_token (안에 sub = 사용자 고유 ID)
    서->>서: sub 으로 계정 찾기/만들기
    서-->>앱: pawloop://login-callback 으로 복귀
```

## 3. `client_secret` 안에 네 값이 전부 들어간다

애플은 비밀번호 대신 **우리가 서명한 JWT** 를 요구합니다. 서버 `backend/.env` 의 `APPLE_*` 넷이 여기서 한꺼번에 쓰입니다.

```
헤더    { "alg": "ES256", "kid": "<APPLE_KEY_ID>" }        ← 어느 키로 서명했나
본문    { "iss": "<APPLE_TEAM_ID>",                        ← 누가 서명했나
          "sub": "<APPLE_CLIENT_ID = Services ID>",        ← 무엇으로서 서명했나
          "aud": "https://appleid.apple.com",
          "iat": ..., "exp": ... }
서명    <APPLE_PRIVATE_KEY (.p8) 로 ES256 서명>
```

| `backend/.env` 값 | JWT 의 어디 | 콘솔의 어디서 나오나 |
|:---|:---|:---|
| `APPLE_TEAM_ID` | `iss` | Membership details (또는 키 화면의 `RGY6Y3UDV7.xxx` 앞부분) |
| `APPLE_KEY_ID` | `kid` | Keys → 그 키의 Key ID |
| `APPLE_CLIENT_ID` | `sub` · 요청의 `client_id` | Identifiers → **Services ID** |
| `APPLE_PRIVATE_KEY` | 서명 | `.p8` 파일 내용 (**한 번만 받을 수 있다**) |

만드는 코드는 `backend/.../OAuth/apple/AppleClientSecret.java`, 검사는 `AppleClientSecretTest` 입니다.

## 4. 왜 App ID 가 아니라 Services ID 인가

`client_id` 자리에 **App ID 를 넣으면 애플이 거부합니다.** 웹 방식(리다이렉트)에서는 Services ID 만 받습니다.

| | App ID | Services ID |
|:---|:---|:---|
| 무엇의 신분 | **앱** — 기기에 깔리는 것 | **앱이 아닌 것** — 웹사이트·서버 |
| 예 | `app.pawloop` | `app.pawloop.signin` |
| 돌아올 주소 | 필요 없음 (OS 가 앱으로 직접 준다) | **필수** — https 만 |
| 우리가 쓰는가 | 앱 서명·푸시에 쓴다 | **로그인에 쓴다** |

이름이 `app.pawloop.signin` 처럼 App ID 뒤에 뭘 붙인 모양인 것은 **관례일 뿐**입니다. 애플은 둘을 별개로 봅니다.

## 5. Primary App ID 는 무엇을 하나

애플 콘솔이 그 화면에서 직접 적고 있습니다.

> This key will also be used for any App IDs **grouped with the primary**. The user will see your **primary app's icon** at sign in and in their Apple ID account settings.

> Users will see your primary app's icon, **terms and conditions, and privacy policy** when they first sign in.

정리하면 둘입니다.

### (가) 사용자에게 보이는 앱

애플 로그인 화면과 사용자의 Apple ID 설정에 **그 앱의 아이콘·이름·약관·개인정보처리방침**이 뜹니다. 기준이 옛 식별자면 사용자는 **`heattrip`** 의 정보를 보게 됩니다.

### (나) 사용자 ID(`sub`)를 공유하는 그룹의 기준

애플은 사람마다 고유 ID 를 주는데, 그 값이 **모든 앱에서 같지 않습니다.**

```mermaid
flowchart TD
    U["같은 사람 한 명"]
    U --> G1["그룹 A<br/>기준: com.cetacealab.heattrip"]
    U --> G2["그룹 B<br/>기준: app.pawloop"]
    G1 --> S1["sub = 001234.abcd…"]
    G2 --> S2["sub = 009876.wxyz…"]
    S1 --> D["우리 DB"]
    S2 --> D
    D --> R["<b>계정이 둘 생긴다</b>"]

    style R fill:#ffebee,stroke:#c62828,stroke-width:3px
```

우리 서버는 `sub` 으로 "누구인지" 를 판단합니다. 기준이 다르면 **같은 사람이 다른 사람으로 들어옵니다.**

그래서 **키와 Services ID 의 Primary App ID 가 같아야** 하고, 그 값은 앱이 실제로 나갈 번들 ID(**`app.pawloop`**)여야 합니다.

## 6. 지금 바꿔도 안전한 이유

Primary App ID 를 바꾸면 **기존에 애플로 로그인한 사람들의 `sub` 이 전부 달라집니다.** 사용자가 있는 서비스에서는 계정이 통째로 끊기는 변경입니다.

우리는 괜찮습니다 — **애플로 로그인한 사람이 0명**입니다.

- Services ID 를 만든 적이 없다 → 로그인 경로가 열린 적이 없다
- staging 의 `backend/.env` 에 `APPLE_*` 를 일부러 비워 뒀다 → 앱이 `apple_not_configured` 를 받는다
- prod 는 아직 없다

**지금이 바꾸는 값이 가장 싼 때입니다.** 스토어에 올라간 뒤에는 못 합니다.

---

## 애플 쪽 남은 일

- [x] App ID `app.pawloop` (2026-09-14 생성돼 있었음)
- [x] Sign in with Apple 키 `.p8` 발급
- [x] APNs 키 발급 — `Team Scoped (All topics)` 이라 패키지명과 무관, **손댈 것 없음**
- [ ] **키의 Primary App ID 를 `app.pawloop` 으로** ← 지금 하는 것
- [ ] App ID `app.pawloop` 에 **Sign in with Apple capability** 가 켜져 있는지 확인
- [ ] 옛 App ID 의 Description 을 구분되게 (식별자는 못 바꾸지만 이름표는 바꾼다)
- [ ] **Services ID `app.pawloop.signin`** — 도메인 + HTTPS 서버 뒤 ([#609](https://github.com/sanghyunbang/pawloop/issues/609))
- [ ] **도메인 소유 확인** — 애플이 주는 파일을 `https://api.pawloop.app/.well-known/apple-developer-domain-association.txt` 로 서버가 내보내야 한다
- [ ] (나중) APNs 키를 Firebase 콘솔에 올린다 — iOS 푸시. 앱에 FCM 이 붙은 뒤 ([#83](https://github.com/sanghyunbang/pawloop/issues/83))

마지막 셋이 **서버가 떠야 되는 것**입니다. 그래서 [#609](https://github.com/sanghyunbang/pawloop/issues/609)(prod)가 애플 로그인의 전제입니다.
