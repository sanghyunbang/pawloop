# 앱 배포 — 원스토어 · App Store 에 올리기까지 (살아 있는 문서)

> 2026-12-10 에 깃헙 이슈 [#634](https://github.com/sanghyunbang/pawloop/issues/634) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

원스토어와 App Store 에 올리기까지 무엇이 필요하고 지금 어디까지 왔는지를 한자리에 둡니다. 스토어 심사는 한 번 반려되면 며칠이 날아가서, 빠뜨린 것을 미리 아는 것이 제일 빠른 길입니다.

---

## 제일 큰 관문은 이미 넘었습니다 — 위치정보법

위치정보법상 **위치정보가 단말을 떠나 서버로 1초라도 전송되면** 방송통신위원회에 **위치기반서비스사업자 신고**를 해야 합니다. 미신고 영업은 1년 이하 징역 또는 1천만원 이하 벌금입니다.

**지금 빌드는 신고 대상이 아닙니다.**

```
app/lib/v2/data/location_upload_policy.dart:54
  bool.fromEnvironment('UPLOAD_LOCATION', defaultValue: false)
```

좌표가 기기를 떠나지 않습니다 — 주변 장소는 전국 목록을 내려받아 **기기에서** 거리를 잽니다. 근거와 판단은 `docs/product/legal-lbs-compliance.md` 의 **A안**이고, 그 결정은 2026-09-03 에 내려졌습니다.

> ⚠️ **`--dart-define=UPLOAD_LOCATION=true` 로 빌드하면 그 순간 신고 대상이 됩니다.** 릴리스 빌드에 이 값을 넣지 않습니다. 넣어야 할 때가 오면 그 문서의 §5 가 살아납니다.

---

## 1. 공개 약관 주소 — ✅ 끝 (PR [#633](https://github.com/sanghyunbang/pawloop/issues/633))

두 스토어 모두 **공개 개인정보처리방침 URL** 이 필수입니다. App Store 는 **지원(문의) URL** 도 필수입니다.

| 주소 | 쓰이는 곳 |
|:---|:---|
| `https://pawloop.app/privacy` | **두 스토어의 개인정보처리방침 URL** |
| `https://pawloop.app/support` | **App Store 의 지원 URL** |
| `https://pawloop.app/terms` | 이용약관 |
| `https://pawloop.app/location` | 위치기반서비스 이용약관 |

**약관 원문을 웹에 새로 적지 않았습니다.** Caddy 가 요청할 때 `app/assets/terms/*.md` — 앱이 설정 화면에서 읽는 바로 그 파일 — 을 읽어 그립니다. 사본을 두면 갈라지고, 갈라진 날 스토어에 올린 쪽이 거짓이 됩니다.

### 남은 한 손 — terraform

> ⚠️ **2026-09-17: terraform 이 `init` 부터 안 돌고 있었습니다.** `variables.tf` 의 두 줄이 정규식에 `\.` 를 적었는데 HCL 의 따옴표 문자열에서 그건 없는 이스케이프라 파서가 거부합니다. [#633](https://github.com/sanghyunbang/pawloop/issues/633)·[#637](https://github.com/sanghyunbang/pawloop/issues/637) 이 넣은 줄이고, **그래서 그동안 A 레코드를 만들 수 없었습니다.** PR [#638](https://github.com/sanghyunbang/pawloop/issues/638) 에서 고치고 `TerraformStringEscapesTest` 로 잠갔습니다.
>
> state 는 **맥북에 있습니다**(윈도우 PC 에는 `terraform.tfstate`·`terraform.tfvars` 가 없고 terraform 도 설치돼 있지 않습니다). state 없는 기기에서 apply 하면 EIP·EC2·EBS 가 통째로 새로 섭니다 — **거기서 돌리지 않습니다.**
>
> apply 는 인스턴스를 교체합니다(`user_data` 와 `ami` 둘 다 교체를 강제 — `most_recent = true` 라 더 새 AL2023 로 뜹니다). **apply 전에 서버의 컨테이너를 멈춥니다** — DB 볼륨이 분리될 때 MySQL 이 쓰고 있으면 깨끗하지 않습니다. 그동안 `api.pawloop.app` 은 죽습니다.

`backend/infra/terraform/envs/prod/backend/terraform.tfvars` 에 한 줄을 더하고 `apply` 하면 A 레코드가 생깁니다.

```
site_domain_name = "pawloop.app"
```

**인스턴스가 교체됩니다**(부팅 스크립트가 바뀌었습니다). DB 는 별도 볼륨이라 안 날아갑니다([#609](https://github.com/sanghyunbang/pawloop/issues/609)).

---

## 2. 스토어 그래픽 — ✅ 끝 (PR [#638](https://github.com/sanghyunbang/pawloop/issues/638))

받은 묶음을 넣었습니다. **앱 아이콘은 `store/` 에 사본을 안 둡니다** — 원본 세 장이 `app/assets/icons/` 에 있고 `flutter pub run flutter_launcher_icons` 가 나머지를 만듭니다. 사본을 두면 갈라지고, 갈라진 날 앱에 박힌 아이콘과 스토어에 보이는 아이콘이 달라집니다.

사람이 스토어 화면에 직접 올리는 것은 `store/` 에 있습니다 — 규격은 `store/README.md`.

**아직 없는 것**: iPad 스크린샷 · 스플래시 연결(파일은 있고 앱에 안 붙였습니다) · 다크모드 아이콘 변형.

<details><summary>예전 규격 표</summary>

클로드 디자인(`Design`)으로 만드는 중입니다.

| | 규격 |
|:---|:---|
| 앱 아이콘 | 1024×1024 · iOS 용(사각)과 Android adaptive(전경/배경) |
| App Store 스크린샷 | 6.7인치 **1290×2796** · 최소 3장 |
| Play·원스토어 스크린샷 | 1080×2340 |
| 원스토어 아이콘 | 512×512 |
| 피처 그래픽 | 1024×500 |

</details>

---

## 3. 계정 — 사람 손

| | 상태 | 비고 |
|:---|:---|:---|
| Apple Developer Program | **있음** | Team ID 확인됨 |
| App Store Connect 앱 등록 | 아직 | Bundle ID `app.pawloop` |
| **원스토어 개발자** | **있음** | 2026-09-17 확인 — 배포 경험도 있습니다 |

---

## 4. 릴리스 빌드 — 아직

| | 필요한 것 |
|:---|:---|
| Android (원스토어) | **키스토어는 이미 있습니다**(`app/android/key.properties` + `.jks`). 2026-09-17 에 실제로 빌드해 확인했습니다 — `app-release.aab` 가 `META-INF/UPLOAD.RSA` 로 서명되어 나옵니다.<br>**그전까지는 서명이 아예 안 붙었습니다** — `rootProject.file("android/key.properties")` 가 `app/android/android/...` 를 찾고 있었습니다(PR [#638](https://github.com/sanghyunbang/pawloop/issues/638) 에서 고침) |
| iOS | 배포 인증서 · 프로비저닝 프로파일. Xcode 가 대부분 자동으로 합니다 |

두 빌드 모두 **`UPLOAD_LOCATION` 을 넣지 않습니다**(위 §0).

### 릴리스 빌드 명령 (실측, 2026-09-17)

```bash
cd app
flutter build appbundle --release   --dart-define=API_BASE_URL=https://api.pawloop.app   --dart-define=NAVER_MAP_CLIENT_ID=<네이버 지도 Client ID>
```

- **`API_BASE_URL` 을 꼭 넣습니다.** 안 넣으면 `Env.apiBase` 가 에뮬레이터 주소(`10.0.2.2`)로 떨어집니다. 그리고 템플릿이 가리키던 `api.heattrip.link` 는 **죽었습니다**(530) — PR [#638](https://github.com/sanghyunbang/pawloop/issues/638) 에서 지금 주소 `api.pawloop.app` 으로 고쳤습니다
- `NAVER_MAP_CLIENT_ID` 가 비면 지도 탭이 안내문만 뜹니다. 앱은 돌지만 심사관이 지도를 못 봅니다
- 나온 파일 92.9MB 는 **올리는 것**이고 사용자가 받는 크기가 아닙니다 — 디버그 심볼 34MB 와 ABI 셋이 들어 있고 기기에는 하나만 갑니다

키·키스토어 비밀번호는 저장소에 두지 않습니다 — 만드는 절차를 클릭 단위로 적어 두고, 값은 직접 넣습니다.

---

## 5. 스토어에 적을 것

두 스토어가 거의 같은 것을 묻습니다.

- 앱 이름 · 한 줄 소개 · 상세 설명
- 카테고리 (라이프스타일 또는 건강/피트니스)
- 연령 등급 문진
- **개인정보처리방침 URL** (위 §1)
- **수집하는 데이터 신고** — App Store 의 App Privacy. 이메일·닉네임·산책 기록은 수집하고 **위치는 기기에만 남는다**는 것이 우리 답입니다
- 심사용 계정 — **소셜만으로 됩니다. 확인했습니다(2026-09-17).** Apple 심사 지침 4.8 은 "소셜 로그인을 쓰면 동등한 개인정보 보호 옵션을 함께 제공하라" 이고, **Sign in with Apple 이 바로 그것**입니다([#301](https://github.com/sanghyunbang/pawloop/issues/301) 로 이미 붙였습니다). 2.1 의 데모 계정은 심사관이 **자기 Apple ID 로** 들어오면 되므로 우리가 만들어 줄 필요가 없습니다 — 심사 노트에 그렇게 적습니다. 5.1.1(v) 의 앱 내 계정 삭제는 `DELETE /auth/me` 로 이미 있습니다

---

## 순서 제안

```
1. terraform apply          ← 지금 · 한 줄 추가
2. 원스토어 개발자 신청      ← 지금 · 승인 대기가 있다
3. 그래픽 완성              ← 클로드 디자인
4. 릴리스 빌드              ← 키스토어부터
5. 스토어 등록 · 심사 제출
```

1·2 는 **오늘 동시에** 할 수 있습니다.

---

## 아직 안 정한 것

- [x] ~~**심사용 계정을 어떻게 줄 것인가**~~ — **정해졌습니다(2026-09-17): 소셜만으로 냅니다.** iOS 는 심사관이 Sign in with Apple 로 자기 계정으로 들어옵니다(위 §5). 원스토어는 공식 가이드를 못 찾았으니 **구글 로그인으로 들어오는 방법을 심사 노트에 적고**, 그래도 아이디/비번을 요구하면 그때 이메일 경로를 엽니다([#635](https://github.com/sanghyunbang/pawloop/issues/635) 조각 ④⑤ 가 서버까지는 이미 되어 있습니다). — 앞서 "닫으면 심사관이 들어올 길이 없다" 고 적은 것은 제가 확인 안 하고 쓴 것이었습니다
- [ ] 원스토어를 **개인**으로 낼지 사업자로 낼지 (무료 앱이면 개인 가능, 인앱결제가 생기면 사업자 필요)
- [ ] 앱 상세 설명 문구

관련 — [외부 콘솔 설정](../operations/external-consoles.md)(콘솔 설정) · [애플 로그인의 구성 요소](../operations/apple-sign-in.md)(애플 구성 요소) · [#613](https://github.com/sanghyunbang/pawloop/issues/613)(prod 에서 이메일 가입 닫기) · [#200](https://github.com/sanghyunbang/pawloop/issues/200)(LBS 신고 — 지금은 안 함)
