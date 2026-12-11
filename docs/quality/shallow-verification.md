# 얕게 검증한 항목 — M4 이후 추가 검증 대상

> 2026-12-10 에 깃헙 이슈 [#45](https://github.com/sanghyunbang/pawloop/issues/45) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> 얕게 간 작업이 생길 때마다 아래 표에 한 줄씩 추가합니다.
> 정책: [테스트 정책](testing.md) §3.5 · 규약: [#4](https://github.com/sanghyunbang/pawloop/issues/4) · 로드맵: [#20](https://github.com/sanghyunbang/pawloop/issues/20)

## 왜 이 이슈가 있나

**기능 구현이 먼저입니다.** M4까지 실기능을 다 올리는 것이 목표이고, 일부 기능에 매몰돼서 전체가 늦어지는 것이 지금 가장 큰 위험입니다.

그래서 [테스트 정책](testing.md) §3.5가 검증 깊이를 둘로 나눴습니다 — 보안·인증·마이그레이션·임계 경로는 **깊게**(적대적 검증 3렌즈 + 재검증), 나머지는 **얕게**(구현 + 자체 검증 + CI).

**"얕게"는 "안 한다"가 아닙니다.** 테스트 코드·회귀 증명·CI 초록·SOLID·에러 경로는 깊이와 무관하게 전부 지킵니다. 얕게 가는 것은 **적대적 검증 단계 하나**입니다.

그 단계를 건너뛰면 **무엇을 안 봤는지**가 남지 않습니다. 그러면 "검증했다"와 "검증한 척했다"를 나중에 구분할 수 없습니다. 이 이슈가 그 차이를 기록합니다.

## 언제 열어보나

**M4(확장 로그) 완료 시점** — 기능 구현이 끝나고 코드가 안정된 뒤입니다.

그때가 되면 검증 비용이 지금보다 쌉니다. 인터페이스가 더 이상 흔들리지 않고, 실사용 데이터가 있고, 무엇이 실제로 자주 도는 경로인지 알게 됩니다. 지금 깊게 파는 것보다 그때 한 번에 훑는 편이 같은 노력으로 더 많이 잡습니다.

M5(출시) 전에 이 표가 비어 있어야 합니다. 비우지 못한 항목은 **출시 전에 "그대로 간다"는 판단을 명시적으로 기록**합니다.

---

## 누적 목록

| 이슈 | 얕게 간 것 | 안 본 축 | 나중에 볼 것 |
|:---|:---|:---|:---|
| **[#41](https://github.com/sanghyunbang/pawloop/issues/41)** | 문서 3건을 `--dart-define` 기준으로 고침 | **문서-코드 드리프트 자동 검사** — 게이트 스크립트를 만들어 돌렸지만 저장소에 커밋하지 않아 CI 가 모른다 | 그 스크립트를 커밋하고 CI docs 잡에 연결한다. 일부러 낡은 문장을 한 줄 넣어 CI 가 빨간불이 되는 것까지 확인한다 |
| **[#41](https://github.com/sanghyunbang/pawloop/issues/41)** | mermaid 를 `mermaid@11` 파서로 검사 | **렌더 결과 실측** — 파서 통과 ≠ 사람이 보는 화면 | GitHub 에서 `frontend-structure.md` 를 열어 Env 노드가 `Env.tourServiceKey` / `--dart-define` 두 줄로 보이는지 확인한다 |
| **[#41](https://github.com/sanghyunbang/pawloop/issues/41)** | 레인 안의 3개 파일만 수정 | **저장소 전역 일관성** — 레인 밖에 낡은 줄 16개가 남아 있다(`feature-spec.md:95`, `external-data.md:112,272`, `system-overview.md:14,114,237`, `mvp-scope.md:85`, `roadmap.md:126`, `test-checklist.md:12,272`, `docs/README.md:62`, `api-spec.md:21,287`) | 소유 이슈([#10](https://github.com/sanghyunbang/pawloop/issues/10)·[#15](https://github.com/sanghyunbang/pawloop/issues/15))에서 정리한 뒤 `grep -rn "\`.env\`의" docs/` 가 0건인지 확인한다 |
| **[#49](https://github.com/sanghyunbang/pawloop/issues/49)** | 통합 테스트를 실 MySQL 로 이관 | **운영 스키마 정합** — 테스트 스키마는 여전히 JPA 엔티티에서 `create-drop` 으로 만든다. 운영은 `mysql/post-start/*.sql` 이 만들고 둘이 갈라져도 CI 가 모른다 | 빈 컨테이너에 `mysql/init/*` → `mysql/post-start/*` 를 순서대로 적용하고 `ddl-auto=validate` 로 엔티티와 대조한다. 선행: `backend/mysql/init` 을 저장소에 올린다 ([#26](https://github.com/sanghyunbang/pawloop/issues/26) 후속) |
| **[#44](https://github.com/sanghyunbang/pawloop/issues/44)** | 시험용 컨트롤러로 예외 해결 경로를 검증 | **실제 엔드포인트 미검증** — `JourneyController_v2` 의 404/403 이 진짜로 그 코드로 나가는지 안 태웠다(인증·데이터 준비 필요) | 그 엔드포인트를 실제로 호출해 남의 여정 id 로 403, 없는 id 로 404 가 나오는 통합 테스트를 넣는다 |
| **[#11](https://github.com/sanghyunbang/pawloop/issues/11)** | 목(MockClient)으로만 검증 | **실제 서버와의 정합** — 진짜 200 응답으로 파싱을 확인 안 함 | 백엔드를 로컬로 띄워 실제 로그인 → AT 만료 → 보호 API 호출로 갱신이 통하는지 본다 |
| **[#11](https://github.com/sanghyunbang/pawloop/issues/11)** | 세션 만료 훅을 단위 테스트로만 확인 | **실기기 화면 전환** — 바텀시트·다이얼로그가 열린 상태의 스택 정리 | 실기기에서 RT 를 죽이고 API 를 호출해 로그인 화면 전환과 스택 정리를 눈으로 본다 |
| **[#11](https://github.com/sanghyunbang/pawloop/issues/11)** | single-flight 창 **안**의 경합만 테스트 | **창 밖 경합** — 갱신 완료 직후 도착하는 지연 401 | 지연 401 을 만들어 갱신 호출 횟수를 관측하고, '방금 갱신했으면 현재 토큰으로 재시도' 를 넣을지 판단한다 |
| **[#11](https://github.com/sanghyunbang/pawloop/issues/11)** | multipart 재시도를 작은 목 파일로만 | **실파일 메모리** — `toBytes()` 가 전량 버퍼링한다 | 실기기에서 만료 AT 로 사진 여러 장 업로드를 시도해 갱신 후 재시도가 온전한지, 큰 파일에서 메모리가 버티는지 본다 |
| **[#11](https://github.com/sanghyunbang/pawloop/issues/11)** | 16개 파일을 이관하며 예외 발화 시점이 바뀜 | **사용자 노출 문구 회귀** | 로그아웃 상태로 각 화면에 진입해 문구를 훑는다 (특히 `ScheduleRepositoryImpl` 의 `AuthRequiredException`) |
| **[#10](https://github.com/sanghyunbang/pawloop/issues/10)** | `/api/social/**` 을 통합 테스트 없이 에러 봉투만 바꿈 | **테스트 없는 파일의 행동 변화** — try/catch 두 겹을 걷어냈는데 그 경로를 태우는 테스트가 0건 | `/api/social/**` 통합 테스트를 붙여 오류 봉투와 상태 코드를 잠근다 |
| **[#10](https://github.com/sanghyunbang/pawloop/issues/10)** | 400 응답의 `message` 정책을 경로마다 다르게 둠 | **민감정보·반사 입력 누출** — 사용자 입력이 응답에 되실리는 곳이 있는지 전수 확인 안 함 | 400 message 정책을 한 곳으로 정하고, 사용자 입력을 되싣지 않는다는 것을 테스트로 잠근다 |
| **[#10](https://github.com/sanghyunbang/pawloop/issues/10)** | 계약이 대소문자 관용을 명시하지 않은 채 구현만 관용적 | **계약 ↔ 구현 상위집합 드리프트** | 계약에 관용을 명시하든 구현을 엄격히 하든 한쪽으로 수렴시킨다 |
| **[#10](https://github.com/sanghyunbang/pawloop/issues/10)** | 기존 테스트 4개를 수정 | **단언 강도 약화 여부** — before/after 를 줄 단위로 대조하지 않음 | 수정된 4개 테스트의 단언이 약해지지 않았는지 diff 로 확인한다 |
| **[#58](https://github.com/sanghyunbang/pawloop/issues/58)** | 커밋된 스키마가 `init` 만 검증 | **최종 스키마 정합** — `post-start/01~05` 가 얹는 FULLTEXT·UNIQUE 는 대상이 아니다 | `init` → `post-start` 를 순서대로 적용한 뒤 `ddl-auto=validate` 로 부팅되는지 확인 ([#26](https://github.com/sanghyunbang/pawloop/issues/26)) |
| **[#42](https://github.com/sanghyunbang/pawloop/issues/42)** | 앱이 보내는 `gender` 값을 코드 grep 으로만 확인 | **클라이언트 호환** — 목록 밖 값을 보내던 경로가 있으면 이제 400 이다. `app/**` 은 레인 밖이라 읽기만 했다 | 앱의 회원가입·프로필 수정이 실제로 보내는 `gender`·`ageGroup` 값을 실행 경로로 확인한다 ([#11](https://github.com/sanghyunbang/pawloop/issues/11)·[#12](https://github.com/sanghyunbang/pawloop/issues/12)) |
| **[#42](https://github.com/sanghyunbang/pawloop/issues/42)** | 기존 `OTHER` 행을 그대로 둠 | **데이터 정합** — 예전에 '미지정'이던 것과 진짜 '기타'가 이미 섞여 있고 구분할 방법이 없다 | 백필하지 않기로 한 판단을 유지할지, 재수집할지 제품 결정. 그때까지 통계에서 `OTHER` 를 '기타'로 읽지 않는다 |
| **[#44](https://github.com/sanghyunbang/pawloop/issues/44)** | 500 본문의 예외 메시지만 제거 | **다른 핸들러의 메시지 유출** — `handleBadRequest`·`handleNotFound`·`handleForbidden` 은 여전히 `ex.getMessage()` 를 싣는다 | 각 경로에 실제로 어떤 메시지가 나가는지 훑고, 프레임워크 예외가 섞이는 곳이 있으면 막는다 |

### 적는 법

| 칸 | 무엇을 |
|:---|:---|
| **이슈** | 번호와 한 줄 제목 |
| **얕게 간 것** | 구체적으로. "테스트를 덜 했다"가 아니라 "`ScheduleController` 4개 경로의 소유권 검사를 목 테스트로만 봤다" |
| **안 본 축** | 적대적 검증이었다면 봤을 것. 예: "동시성", "실 DB 위 동작", "권한 상승", "계약 정합" |
| **나중에 볼 것** | 판정 가능한 문장으로. "다시 본다"가 아니라 "남의 id로 호출해 403이 나오는 통합 테스트를 넣는다" |

> [!NOTE]
> **깊게 간 작업은 여기 적지 않습니다.** [#5](https://github.com/sanghyunbang/pawloop/issues/5)·#7처럼 적대적 검증을 거친 것은 그 이슈 자체에 결과가 남아 있습니다. 여기는 **건너뛴 것만** 모읍니다.

---

## 이미 알고 있는 항목 (소급)

지금까지 진행한 것 중 이 기준으로 보면 남겨야 하는 것들입니다.

| 이슈 | 얕게 간 것 | 안 본 축 | 나중에 볼 것 |
|:---|:---|:---|:---|
| **[#29](https://github.com/sanghyunbang/pawloop/issues/29)** | `.env` 번들 제거를 `flutter test`·`flutter analyze` 로만 확인 | **릴리스 APK 실물** — 안드로이드 툴체인·`key.properties` 가 없어 `flutter build apk` 를 못 돌렸다 | `unzip -p app-release.apk` 로 `assets/flutter_assets/.env` 부재와 서비스키 미검출을 실물에서 확인 (완료 조건 2·4) |
| **[#29](https://github.com/sanghyunbang/pawloop/issues/29)** | `dotenv.load()` 제거의 SDK 초기화 타이밍 영향을 정적 분석으로만 봄 | **실기기 동작** — 에뮬레이터가 없다 | 실기기에서 네이버 지도 초기화가 정상인지 1회 확인 |
| **[#7](https://github.com/sanghyunbang/pawloop/issues/7)** | 마이그레이션 SQL 을 손으로 5개 시나리오 실행 | **CI 자동 검증** — 백필 파싱 규칙(`SUBSTRING_INDEX`/`LOCATE`)을 CI 가 전혀 안 본다 | [#26](https://github.com/sanghyunbang/pawloop/issues/26) 의 `AbstractMySqlIntegrationTest` 위에 실행 테스트를 붙인다 |
| **[#3](https://github.com/sanghyunbang/pawloop/issues/3)** | 구글 로그인 딥링크를 코드 검토와 단위 테스트로 확인 | **실제 소셜 로그인 왕복** — 외부 네트워크 의존이라 자동화 불가 | 실기기에서 카카오·구글 로그인 왕복 1회씩 (수동 체크리스트) |
| **[#639](https://github.com/sanghyunbang/pawloop/issues/639)** | 겹친 mount 의 **자리**가 있는지만 compose 를 읽어 확인 | **운영과 같은 방식으로 띄워 보기** — `LegalSiteActuallyRendersTest` 는 여전히 복사(`withCopyFileToContainer`)로 올린다. 복사는 쓰기 가능한 층에 들어가서 **읽기 전용 bind mount 에서만 나는 실패를 재현하지 못한다** — 이번 장애가 정확히 그 틈이었다 | 그 검사를 운영과 같은 읽기 전용 bind mount 로 띄우도록 바꾼다. 그러면 자리·내용·권한을 한 번에 잰다. 바꾼 뒤 `site/doc` 를 지워 빨간불이 나는지 확인한다 |
| **[#640](https://github.com/sanghyunbang/pawloop/issues/640)** | 메일 건강 검사기를 끈 것을 `test` 프로파일에서만 확인 | **dev·prod 프로파일 실물** — `application-dev.properties` 가 메일·`management.*` 를 하나도 안 덮는 것(`grep -c` → 0)까지만 봤고, 실제로 띄워 보지는 않았다 | prod 배포 뒤 `curl .../actuator/health` 가 200 인지, `docker compose ps` 의 app 이 `(healthy)` 인지 눈으로 확인한다 |
| **[#640](https://github.com/sanghyunbang/pawloop/issues/640)** | 메일이 **꺼진** 쪽만 쟀다 | **켠 쪽** — `MANAGEMENT_HEALTH_MAIL_ENABLED=true` 로 검사기가 돌아오는지, 그때 자격이 틀리면 health 가 제대로 빨간불이 되는지 안 봤다. 지금은 SES 자격이 없어 잴 수가 없다 | 메일을 살리는 PR 에서 이 값을 켜고, 자격을 일부러 틀리게 해 health 가 DOWN 이 되는지 한 번 확인한다 |
| **[#643](https://github.com/sanghyunbang/pawloop/issues/643)** | 고친 `local-ci.sh` 를 **내 기계 하나에서만** 돌렸다 | **다른 환경** — bash 3.2(맥 기본) · python 3.14 에서만 확인했다. bash 4 전용 문법은 안 썼고 `bash -n` 은 통과한다 | 다른 기계에서 `bash scripts/local-ci.sh` 를 한 번 돌려 세 레인 숫자가 나오는지 본다 |
| **[#643](https://github.com/sanghyunbang/pawloop/issues/643)** | `python3` 가 없는 경로를 **코드로만** 막았다 | **그 경로를 실제로 태워 보기** — 없으면 빨간불로 죽게 적었지만 없는 환경을 만들어 보지는 않았다 | PATH 에서 python3 를 가린 채 백엔드 레인을 돌려 '근거 없음' 으로 죽는지 확인한다 |
| **[#831](https://github.com/sanghyunbang/pawloop/issues/831)** | 정지 안내를 **시뮬레이터**(iOS 26.5)와 **로컬 서버**에서, **이메일 로그인**(개발 전용)으로 걸어 봤다 — 쓰는 도중 · 켤 때 · 기간 정지 · 로그아웃 · 정지 중 로그인 · 해제 · 탈퇴 | **실기기와 소셜 로그인** — 아이폰 실기기, 카카오·구글·애플 로그인 직후의 정지, AT 가 만료된 뒤(최대 1시간)의 흐름은 단위 테스트로만 확인했다 | #819 실기기 점검에서 정지한 시험 계정으로 소셜 로그인 → 정지 안내 → 로그아웃까지 본다. 운영 서버에 정지가 올라간 뒤(#718)라야 한다 |
| **[#760](https://github.com/sanghyunbang/pawloop/issues/760)** | 고친 것을 **iOS 시뮬레이터**(iPhone 17 · iOS 26.5)의 debug 빌드와 **로컬 서버**에서 걸어 봤다 — 지도 첫 화면 · 칩 바꾸기 · 지도 옮긴 뒤 다시 찾기 · 확대 · 산책로 칩. 고치기 전 빌드로 같은 화면이 비는 것도 봤다 | **실기기 · release 빌드 · 안드로이드** — 처음 신고는 아이폰 실기기의 release 빌드였다. 안드로이드는 코드 길을 안 바꿨지만 기기로 다시 보지 않았다 | [#819](https://github.com/sanghyunbang/pawloop/issues/819) 실기기 점검에서 아이폰으로 탐색 → 지도를 열어 장소 핀과 클러스터 핀이 바로 뜨는지, 칩을 바꿔도 다시 뜨는지 본다. 안드로이드 폰으로 같은 화면이 그대로인지 본다 |

---

## 바꾸고 싶다면

이 기준이 현실과 안 맞으면 **[테스트 정책](testing.md) §3.5를 고치고** 여기 코멘트로 무엇을 왜 바꿨는지 남깁니다.
