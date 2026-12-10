# 기여 안내

포루프(Pawloop)에서 문서 · 명세 · 이슈 · PR 이 어떻게 맞물리는지는 **[문서 지도](docs/README.md)** 에 있습니다. 여기는 그중 자주 찾는 것만 한 장으로 줄였습니다. 이 저장소만의 값(도메인 라벨 등)은 **[규약 #4](https://github.com/sanghyunbang/pawloop/issues/4)** 에 있습니다.

## 순서 — 명세가 먼저

1. 쓸 말을 [용어집](docs/domain/glossary.md)에서 찾습니다.
2. 기능을 새로 만들거나 동작을 바꾸면 [명세](docs/specs/README.md)를 먼저 씁니다. 문장은 [쓰기 규칙](docs/writing-rules.md)을 따릅니다.
3. 🎯 목표 아래에 작업 이슈를 내고, 이슈의 '명세' 칸에 채울 줄(`FR-n` · `NFR-…`)을 적습니다.
4. 받아들임 기준(AC)마다 테스트를 쓰고, [완료 기준](docs/quality/tooling.md#완료-기준)을 지켜 PR 을 올립니다.

## 이슈

- 템플릿(작업 · 버그 · 목표 · 결정 필요)으로 만들고, 목표 아래에 붙입니다.
  ```bash
  gh issue create --parent <목표 번호> --label area/map --label type/bug --label prio/P2
  ```
- **라벨은 3개까지** — 기능 `area/` 하나 · 종류 `type/` 하나 · 우선순위 `prio/` 하나. 3개로 안 되면 이슈가 너무 큰 것이니 쪼갭니다.
- 제목에는 결과 상태를 적습니다. 예: `JWT subject를 users.id로 통일 — 인증 주체 추출 한 곳으로`
- 진행 상황과 할 일 순서는 **[프로젝트 보드](https://github.com/users/sanghyunbang/projects/2)** 에서 봅니다.

## 브랜치 · 커밋 · PR

[브랜치와 커밋](docs/quality/tooling.md#브랜치와-커밋)에 있습니다. 짧게:

```
브랜치  <type>/<이슈번호>-<영문-슬러그>        예: fix/782-trail-route-course-id-80
커밋    <type>(<scope>): <한국어 제목>         예: fix(server): 추천 코스 번호가 들어가게 trail_route.course_id 를 80 으로 넓힌다
```

- PR 템플릿을 채웁니다. **어떻게 확인했나**에는 실제로 돌린 것과 테스트 개수를 적습니다 — "빌드됨" 은 확인이 아닙니다.
- 본문의 `Closes #번호` 는 그 PR 하나로 이슈가 끝날 때만 씁니다. 여러 PR 에 걸친 이슈나 목표에는 `관련: #번호` 로 적습니다.
- 스쿼시 머지합니다 — PR 제목이 곧 `main` 의 커밋 제목입니다.

## 결정 기록

되돌리기 비싼 결정은 '결정 필요' 템플릿 이슈에서 논의하고, 정해지면 [`docs/adr/`](docs/adr/README.md) 에 새 파일로 남깁니다.
