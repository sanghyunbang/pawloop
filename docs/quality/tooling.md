# 도구와 완료 기준

상태: 확정 (2026-12-10)

어떤 검사 도구를 쓰는지, CI 가 무엇을 돌리는지, 한 작업이 언제 끝난 건지 적습니다. 무엇을 어떤 테스트로 확인하는지는 [테스트 정책](testing.md)에 있습니다.

## 도구

| 도구 | 하는 일 | 명령 | CI |
|---|---|---|---|
| `flutter analyze` | 앱 정적 분석 — 에러 0건 | `cd app && flutter analyze` | ✓ |
| `flutter test` | 앱 테스트 + 커버리지 | `cd app && flutter test` | ✓ |
| Gradle test | 서버 테스트 + JaCoCo. 문서와 계약을 지키는 테스트(`docs/` · `contract/`)도 여기서 돕니다 | `cd backend && ./gradlew test` (JDK 21 이 필요합니다 — `JAVA_HOME` 을 그 경로로) | ✓ |
| 문서 드리프트 검사 | 문서의 낡은 서술 · 죽은 주소 · 옛 딥링크 스킴, README 그림이 생성기와 같은지 | `bash .github/scripts/check-docs-drift.sh` | ✓ |
| local-ci | CI 와 같은 검사를 로컬에서 한 번에. 무엇을 몇 개 돌렸는지 찍습니다 | `bash scripts/local-ci.sh backend` · `app` · `all` | — |
| 마이그레이션 확인 | 배포 전에 돌려야 할 마이그레이션이 남았는지 | `bash scripts/check-migrations.sh` | — |
| 외부 키 확인 | 외부 API 키가 실제로 응답하는지 불러 봅니다 | `bash scripts/check-external-keys.sh` | — |
| 그림 생성기 | README 그림(밝은 판 · 어두운 판)을 한 소스에서 만듭니다 | `python3 scripts/build_diagrams.py` (확인만: `--check`) | 드리프트 검사 안에서 |
| k6 | 부하 테스트 — [재는 법](load-testing.md) | `k6 run backend/k6/<시나리오>.js` (시나리오는 [#870](https://github.com/sanghyunbang/pawloop/issues/870) 에서 만듭니다) | — |

## CI

PR 을 열거나 `main` 에 푸시하면 깃헙 액션이 바뀐 경로를 보고 필요한 일만 돌립니다(`.github/workflows/ci.yml`).

| 작업 | 언제 | 무엇을 |
|---|---|---|
| 백엔드 — 테스트 + 커버리지 | `backend/**` 나 `docs/**` 가 바뀌면 | `./gradlew test` 와 JaCoCo. 문서를 지키는 테스트가 서버 쪽에 있어서 문서만 바꿔도 돕니다 |
| 프론트 — 정적분석 + 테스트 | `app/**` 가 바뀌면 | `flutter analyze`(에러 0건) · `flutter test` |

액션이 돌지 못하는 날(계정의 사용 한도)에는 `bash scripts/local-ci.sh all` 로 같은 검사를 돌리고, 돌린 개수를 PR 에 적습니다.

## 완료 기준

한 작업은 아래를 모두 만족해야 끝난 것입니다. PR 템플릿의 체크리스트가 이것과 같습니다.

- [ ] 그 기능의 [명세](../specs/README.md)가 있고, 상태가 맞습니다. 명세가 아직 없는 기능이면 이슈에 기대 동작이 있습니다.
- [ ] `MUST` 와 `MUST NOT` 요구사항마다 AC 가 있고, AC 마다 테스트가 있거나 `없음 → 할 일 (#이슈)` 로 적혀 있습니다.
- [ ] 이슈의 완료 조건(DoD)을 모두 만족합니다. 아니면 남은 것을 PR 에 적었습니다.
- [ ] 앱을 바꿨으면 `flutter analyze` 에러 0건, `flutter test` 통과. 서버를 바꿨으면 `./gradlew test` 통과. PR 에 돌린 테스트 개수를 적었습니다.
- [ ] DB 를 바꿨으면 마이그레이션 스크립트 · 런북(`backend/mysql/README.md`) · [스키마 문서](../domain/schema.md)를 함께 고쳤습니다.
- [ ] API 를 바꿨으면 [계약](../api/openapi.yaml)을 같은 PR 에서 고쳤습니다.
- [ ] 화면을 바꿨으면 에뮬레이터나 기기에서 그 흐름을 직접 봤습니다.
- [ ] 새 말은 [용어집](../domain/glossary.md)에, 되돌리기 비싼 결정은 [결정 기록](../adr/README.md)에 새 파일로 적었습니다.
- [ ] 토큰 · 비밀값 · 개인정보가 코드 · 로그 · 문서에 없습니다.

## 브랜치와 커밋

- 브랜치: `<type>/<이슈 번호>-<영문-슬러그>` — 예: `fix/782-trail-route-course-id-80`
- 커밋 제목: `<type>(<scope>): <한국어 제목>`
  - type: `feat` · `fix` · `refactor` · `perf` · `style` · `test` · `chore` · `docs`
  - scope: 고친 위치 — `app` · `server` · `infra` · `docs` · 여럿이면 `repo`
- PR 은 스쿼시 머지합니다. PR 제목이 곧 `main` 의 커밋 제목입니다.
- PR 본문의 `Closes #번호` 는 그 PR 하나로 이슈가 끝날 때만 씁니다. 설명 속에 인용해도 깃헙이 진짜로 닫으니, 그 밖에는 `관련: #번호` 로 씁니다.
