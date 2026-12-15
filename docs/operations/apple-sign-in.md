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
app/lib/features/auth/service/social_login_service.dart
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
| `APPLE_TEAM_ID` | `iss` | Membership details (또는 키 화면의 `<팀 ID>.xxx` 앞부분) |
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

### (나) 동의를 한 번만 받을 앱 묶음

Primary App ID 아래로 다른 App ID 를 묶으면, 사용자는 묶음 전체에 대해 **동의를 한 번만** 합니다([애플 도움말](https://developer.apple.com/help/account/capabilities/group-apps-for-sign-in-with-apple)). 묶지 않은 앱은 처음 로그인할 때 동의 화면을 따로 봅니다([834970](https://developer.apple.com/forums/thread/834970)).

**사용자 ID(`sub`)는 묶음이 정하지 않습니다.** 애플 기술 지원은 같은 개발자 팀의 모든 앱과 서비스가 같은 사용자 ID 와 같은 가려진 이메일(나의 이메일 가리기로 만든 주소)을 받는다고 답했습니다. 묶지 않은 앱이라도 같은 팀이면 같습니다([포럼 762023](https://developer.apple.com/forums/thread/762023) · [767711](https://developer.apple.com/forums/thread/767711) · [834970](https://developer.apple.com/forums/thread/834970)). 우리 서버는 `sub` 으로 "누구인지" 를 판단하니, 같은 팀 안에서는 묶음이 달라도 같은 사람으로 들어옵니다.

> 이 절에는 예전에 "묶음이 다르면 같은 사람에게 다른 `sub` 을 준다 → 계정이 둘 생긴다" 는 그림이 있었습니다. 위 답변과 맞지 않아 2026-12-15 에 지웠습니다([#913](https://github.com/sanghyunbang/pawloop/issues/913)).

지금 키와 Services ID 는 둘 다 **`app.pawloop`** 에 묶여 있습니다(2026-12-15 콘솔에서 확인). 앱이 실제로 나갈 번들 ID 입니다.

## 6. Primary App ID 를 바꾸면

**지금은 바꿀 일이 없습니다.** 키와 Services ID 가 둘 다 `app.pawloop` 입니다(2026-12-15).

바꿔야 할 일이 생기면 이렇게 봅니다.

- **바뀌는 것** — 애플 로그인 화면에 보이는 앱과 동의 화면입니다. 묶음이 바뀌면 사용자가 동의 화면을 한 번 더 볼 수 있습니다
- **바뀌지 않을 것** — 사용자 ID(`sub`)입니다. 애플 기술 지원 답변대로라면 같은 팀 안에서는 같습니다(5장 (나)). 그러면 계정은 갈리지 않습니다
- **확인되지 않은 것** — "Primary App ID 를 바꾼 뒤에도 `sub` 이 같다" 를 그대로 적은 애플 문서는 없습니다. 그래서 바꾸기 전에 시험 계정 하나로, 바꾸기 전과 뒤의 `sub` 을 비교합니다

이 장은 두 번 고쳐졌습니다. 처음에는 "애플로 로그인한 사람이 0명이라 지금 바꿔도 안전하다" 였고, [#911](https://github.com/sanghyunbang/pawloop/issues/911) 에서 "이제는 바꾸면 계정이 갈린다" 로 바뀌었습니다. 둘 다 "묶음이 다르면 `sub` 이 다르다" 는 전제를 깔고 있었습니다. 그 전제가 애플 답변과 맞지 않아 2026-12-15 에 지금 내용으로 고쳤습니다([#913](https://github.com/sanghyunbang/pawloop/issues/913)).

---

## 지금 상태

애플 쪽 설정이 지금 어떤 상태인지는 [외부 콘솔 설정 3장](external-consoles.md#3-apple) 한 곳에 모았습니다. 같은 목록을 여러 문서에 두면 한쪽이 낡기 때문입니다([#911](https://github.com/sanghyunbang/pawloop/issues/911)).
