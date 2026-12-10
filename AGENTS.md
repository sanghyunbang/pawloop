# 이 저장소에서 일하는 법

포루프(Pawloop) — 반려동물 산책 · 동반 장소 지도 · 커뮤니티 앱입니다. 앱은 `app/`(Flutter, 화면은 `lib/v2/`), 서버는 `backend/`(Spring Boot · MySQL), 문서는 `docs/` 에 있습니다.

## 문서

문서는 [docs/README.md](docs/README.md)(문서 지도)에서 시작합니다.

- **용어**: 새 개념이나 이름을 만들기 전에 [용어집](docs/domain/glossary.md)에서 먼저 찾습니다. 없으면 용어집에 먼저 적습니다.
- **명세 먼저**: 새 기능이나 동작 변경은 [명세 틀](docs/specs/_template.md)로 명세를 먼저 쓰고, 문장은 [쓰기 규칙](docs/writing-rules.md)(RFC 2119 키워드, 쉬운 문장)을 따릅니다. 동작을 바꾸는 PR 에서 명세도 같이 고칩니다.
- **공통 비기능**: 빠르기 · 보안 · 요청 한도 같은 공통 요구는 [nfr.md](docs/product/nfr.md)에 있습니다.
- **계약**: API 는 [openapi.yaml](docs/api/openapi.yaml)이 기준입니다. 코드가 아니라 계약이 먼저입니다.
- **결정**: 되돌리기 비싼 결정은 [결정 기록](docs/adr/README.md)에 새 파일로 남깁니다. 옛 기록(`decision-log.md`)은 고치지 않습니다.
- **작업 루틴**: 이슈를 시작할 때 [작업 루틴](docs/quality/work-routine.md) · [아키텍처 원칙](docs/architecture/principles.md) · [패키지 구조 규약](docs/architecture/package-conventions.md) · [테스트 정책](docs/quality/testing.md)을 먼저 읽습니다.
- **완료 기준**: PR 전에 [완료 기준](docs/quality/tooling.md#완료-기준)을 지킵니다. 돌린 테스트의 개수를 PR 에 적습니다.
- **운영**: 배포 · 콘솔 · 운영 명령은 [`docs/operations/`](docs/operations/)에 있습니다. 운영 서버에 부하를 걸지 않습니다.
- **보관함**: `docs/archive/` 는 읽기만 합니다. 거기 적힌 구성과 명령을 따라 하지 않습니다.
- **문서를 지키는 테스트**: 문서를 옮기거나 이름을 바꾸면 `backend/src/test/java/com/heattrip/heat_trip_backend/docs/` · `contract/` 의 경로와 `backend/build.gradle` 의 테스트 입력을 같이 고칩니다.

## 이슈와 PR

이슈와 PR 은 [project-system](https://github.com/sanghyunbang/project-system)을 따릅니다. 이 저장소만의 값은 [규약 #4](https://github.com/sanghyunbang/pawloop/issues/4)에 있습니다.

- 프로젝트: https://github.com/users/sanghyunbang/projects/2
- 작업 이슈는 모두 🎯 목표 아래에 둡니다. 맞는 목표가 없으면 목표부터 만듭니다.
- 🎯 목표의 본문은 단계표(단계 → 작업 이슈 → 채울 명세 줄 → 누가)와 닫히는 조건입니다. 설명과 기준 숫자는 명세에 둡니다.
- 작업 · 버그 이슈에는 채우거나 어기는 명세 줄을 적습니다: `chat-polling FR-11`, `nfr NFR-PERF-1`.
- 이슈마다 라벨은 셋입니다: `area/` 하나 · `type/` 하나 · `prio/` 하나.
- 도메인(area 라벨): `area/walk`(산책) · `area/map`(지도·장소) · `area/chat`(채팅) · `area/community`(커뮤니티) · `area/family`(가족·케어) · `area/schedule`(일정) · `area/crew`(크루) · `area/pet`(반려동물 프로필) · `area/auth`(로그인·계정·동의) · `area/moderation`(신고·차단) · `area/push`(알림) · `area/ai` · `area/release`(스토어 출시) · `area/ops`(운영·배포·보안) · `area/design` · `area/dev`(개발 규약·테스트·구조) · `area/analytics` · `area/affiliate` · `area/supply`
- 브랜치와 커밋은 [브랜치와 커밋](docs/quality/tooling.md#브랜치와-커밋)을 따릅니다.
- 공개 저장소입니다. 비밀값 · 키 ID · 개인 경로 · 허용 IP 를 이슈 · PR · 문서에 쓰지 않습니다.
