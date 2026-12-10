# 보관함

더 고치지 않는 옛 문서입니다. 2026-12-10 에 문서 체계를 다시 짜면서([#891](https://github.com/sanghyunbang/pawloop/issues/891)) 여기로 모았습니다.

- **본문은 그때 그대로입니다.** 링크만 새 자리를 가리키게 고쳤습니다. 그래서 글 속의 경로 · 주소 · 수치는 그때의 것이고, 지금과 다를 수 있습니다.
- **따라 하지 않습니다.** 여기 적힌 서버 구성 · 명령 · 정책은 지금 쓰지 않는 것입니다. 지금의 것은 [문서 지도](../README.md)에서 찾습니다.
- 문서를 지키는 테스트 가운데 구조 검사는 보관함을 보지 않습니다. 개인 경로 검사(`DocsHaveNoLocalPathsTest`)는 보관함도 봅니다 — 옮기면서 남의 홈 경로 두 줄을 가렸습니다.

| 폴더 | 무엇 | 옛 자리 | 왜 보관하나 |
|---|---|---|---|
| [backend-docs/](backend-docs/) | 2026-03 ~ 06 의 운영 전환 계획(맥 미니 · nginx · Cloudflare 터널 · 추천 서버), 3인 팀 GitHub 정책, Qodana · CI/CD 계획, 옛 DB 스키마 | `backend/docs/` | 운영은 AWS EC2 와 Caddy, 블루/그린 배포로 바뀌었고 추천 서버는 지웠습니다([도달성 표](../architecture/app-backend-reachability.md)). 공개 전환 기록은 2026-10-22 로 끝났습니다 |
| [build-2026-09/](build-2026-09/) | 로드맵(M0 ~ M5) · MVP 범위 · 구현 현황 | `docs/05-build/` | 할 일과 진척은 깃헙 🎯 목표와 프로젝트 보드가 대신합니다 |
| [business-2026-09/](business-2026-09/) | 수익화 전략 · 시장과 경쟁 | `docs/00-product/` | 사업 목표를 거두었습니다 — [ADR-0024](../adr/0024-close-business-goals-focus-on-ops.md) |
| [api-audit-2026-08/](api-audit-2026-08/) | API 계약 감사 1부(인증) · 2부(도메인) | `docs/04-api/audit-2026-08/` | 2026-08 에 한 번 한 감사의 기록입니다 |
| [appstore-2.1/](appstore-2.1/) | 애플 심사 Guideline 2.1 답변 문안 · 녹화 대본 | `docs/` | 끝난 심사입니다. 지금 심사(1.2)의 문서는 [release/](../release/)에 있습니다 |
| [heattrip-notes/](heattrip-notes/) | 피벗 전의 공부 메모(OAuth · JWT · S3 · Spring Security)와 옛 앱 README("Heat Trip Flutter") | 소스 폴더 안(`backend/src/main/java/…` · `app/lib/features/auth/`) · `app/README.md` | 소스 폴더에 있던 메모라 지금 코드와 맞는지 아무도 지키지 않았습니다 |

지운 것: `design_refactor/` — 피벗 전 감정 여행 앱의 디자인 인계(HTML · JS). 깃헙의 이력에는 남아 있습니다.
