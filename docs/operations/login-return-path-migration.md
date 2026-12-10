# 로그인 복귀 경로 이전 — 두 단계로 나눈 이유와 배포 순서 (#649 → #650)

> 2026-12-10 에 깃헙 이슈 [#652](https://github.com/sanghyunbang/pawloop/issues/652) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

## 왜 이 글이 있나

로그인 복귀 경로를 두 단계로 옮깁니다. **순서를 틀리면 그 사이에 아무도 로그인을 못 합니다.** 이 글은 그 순서와 이유를 적고, 어디까지 했는지 표시해 두는 곳입니다.

- **1단계** 커스텀 스킴을 `pawloop://` 로 ([#649](https://github.com/sanghyunbang/pawloop/issues/649) · PR [#651](https://github.com/sanghyunbang/pawloop/issues/651) 머지됨)
- **2단계** App Links 로 ([#650](https://github.com/sanghyunbang/pawloop/issues/650))

---

## 왜 한 번에 안 하고 둘로 나누나

App Links 는 **설치 시점에 OS 가 우리 도메인에 접속해 검증**합니다. 검증이 안 되면 로그인 콜백이 브라우저에 남고, 사용자는 빈 화면을 봅니다. 검증에는 도메인 파일·서명 지문·두 플랫폼 설정이 전부 맞아야 하고, **틀려도 조용히 실패**합니다.

그래서 먼저 확실히 동작하는 상태(`pawloop://`)를 만들어 실기기로 확인하고, 그 위에 App Links 를 얹습니다. 1단계가 끝나면 **App Links 가 실패해도 돌아올 길이 남습니다.**

```mermaid
flowchart TD
    A["지금: 예전 앱과 스킴 충돌<br/>로그인이 멈춤"] --> B["1단계: pawloop:// 로 이동<br/>충돌 제거"]
    B --> C["실기기 확인<br/>예전 앱을 지우지 않은 채로"]
    C --> D["2단계: App Links<br/>https://pawloop.app/login-callback"]
    D --> E["실기기 확인"]
    B -.->|"App Links 가 실패하면"| F["pawloop:// 가 안전망으로 남음"]
    D -.-> F

    style A fill:#ffdce0,stroke:#b60205,color:#000
    style C fill:#dafbe1,stroke:#1a7f37,color:#000
    style F fill:#fff5cc,stroke:#bf8700,color:#000
```

## 각 단계 안에서도 순서가 있습니다 — 서버가 먼저입니다

앱은 서버에 **돌아올 주소를 알려 주지 않습니다.** `social_login_service.dart` 가 여는 주소에 `redirect_uri` 가 없습니다.

```dart
url: '$baseUrl/oauth2/authorization/$provider?state=$state'
```

그래서 서버는 `OAuthSecurityProperties.resolveRedirect` 에서 **허용목록의 첫 값**을 씁니다.

```java
public String resolveRedirect(String requested) {
    if (requested == null || requested.isBlank()) {
        return defaultRedirect();     // ← 앱이 안 보내므로 항상 여기
    }
    ...
}
```

**따라서 서버가 먼저 새 주소로 바뀌어 있어야 합니다.**

| 순서 | 서버 | 앱 | 결과 |
|:---|:---|:---|:---|
| 서버 먼저 | 새 주소 | 아직 옛 주소 | 그 폰만 로그인 실패 — **우리 시험 기기 하나** |
| 앱 먼저 | 아직 옛 주소 | 새 주소 | 새 앱을 깐 **모두** 로그인 실패 |

둘 다 잠깐 끊기지만 **범위가 다릅니다.** 서버를 먼저 바꾸면 영향이 이미 깔린 앱에만 갑니다. 지금 그 앱은 우리 시험 기기 한 대뿐입니다.

## 왜 실기기 확인을 사이에 끼우나

이 문제는 **테스트로 못 잡습니다.** 위젯 테스트에도 서버 테스트에도 "OS 가 두 앱 중 누구에게 줄지 못 정한다" 는 상황이 없습니다. 실제로 이번 장애도 1,877건·1,995건이 전부 초록인 채로 났습니다.

그리고 확인은 **예전 앱을 지우지 않은 채로** 해야 합니다. 지우면 충돌이 사라져서 아무것도 증명하지 못합니다.

---

## 진행 상황

### 1단계 — 커스텀 스킴 `pawloop://` ([#649](https://github.com/sanghyunbang/pawloop/issues/649))

- [x] 코드 변경 · 테스트 — PR [#651](https://github.com/sanghyunbang/pawloop/issues/651) (`93d6ca6`)
- [x] 로컬 검사 초록 — 백엔드 1,877건 · 앱 1,995건
- [ ] **서버 배포** (`git pull` + `docker compose up -d --build`)
- [ ] 앱 릴리스 빌드 · 재설치
- [ ] **실기기 확인 — 예전 앱을 지우지 않은 채로 구글 로그인이 끝까지 간다**

### 2단계 — App Links ([#650](https://github.com/sanghyunbang/pawloop/issues/650))

- [ ] 검증 파일 둘을 웹사이트에 (`assetlinks.json` · `apple-app-site-association`)
- [ ] Caddy 가 `application/json` 으로 내주게
- [ ] 안드로이드 `autoVerify` intent-filter
- [ ] iOS `Runner.entitlements` (`applinks:pawloop.app`) — **지금 이 파일이 없어 새로 만듭니다**
- [ ] 앱 `callbackUrlScheme: 'https'` + `httpsHost`/`httpsPath`
- [ ] 서버 허용목록을 https 주소로
- [ ] 검증 실패 대비 안내 페이지 (`/login-callback`)
- [ ] 서버 배포 → 앱 재설치 → 실기기 확인
- [ ] `adb shell pm get-app-links app.pawloop` 가 `verified`

### 그 뒤 (이 이슈 밖)

- [ ] **플레이 앱 서명 지문 추가** — 플레이가 APK 를 자기 키로 다시 서명해서, 사용자 폰의 지문이 우리 업로드 키와 다릅니다. 그 값은 **첫 업로드 뒤** 콘솔에 생깁니다. 넣기 전까지 플레이로 받은 앱은 안내 페이지를 한 번 지납니다. 원스토어는 다시 서명하지 않아 그대로 됩니다
- [ ] 안전망 `pawloop://` 를 언제 걷어낼지

관련: [#649](https://github.com/sanghyunbang/pawloop/issues/649) 스킴 충돌 · [#650](https://github.com/sanghyunbang/pawloop/issues/650) App Links · [운영 배포 절차](prod-deploy.md) prod 배포 절차 · [앱 배포 절차](../release/app-deploy.md) 스토어 제출
