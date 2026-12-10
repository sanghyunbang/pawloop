# 0024. 사업 목표 다섯을 거두고, 운영 품질과 출시에 집중한다

- 상태: 채택
- 날짜: 2026-11-25
- 이슈: [#867](https://github.com/sanghyunbang/pawloop/issues/867) (이 파일이 생기기 전의 기록. 2026-12-10 에 저장소로 옮겼습니다)

## 상황

2026-11-14 에 세운 사업 목표 다섯은 "제휴 링크 수익으로 적자 없이 사용자를 늘린다" 는 전제 위에 있었습니다([#859](https://github.com/sanghyunbang/pawloop/issues/859)).

- 국내외 사례를 찾아봤지만 산책 앱이 광고·제휴로 의미 있는 수익을 낸 곳을 찾지 못했고, 이 수익 모델에 대한 확신이 없어졌습니다.
- 사용자 행동 자료가 없는 채로 수익 장치부터 만들면, 자료 없이 기능을 정하던 지금까지의 방식을 되풀이하게 됩니다.
- 운영 품질 — 이상을 먼저 알고, 데이터를 되살릴 수 있고, 배포 중에도 끊기지 않는 것 — 은 사용자 수와 상관없이 필요하고, 비어 있는 자리였습니다.

## 결정

사업 목표 다섯과 그 아래 작업 13개를 '계획 안 함' 으로 닫습니다.

| 닫는 목표 | 하위 작업 |
|:---|:---|
| [#838](https://github.com/sanghyunbang/pawloop/issues/838) 행동 기록 | [#846](https://github.com/sanghyunbang/pawloop/issues/846) · [#847](https://github.com/sanghyunbang/pawloop/issues/847) · [#848](https://github.com/sanghyunbang/pawloop/issues/848) |
| [#839](https://github.com/sanghyunbang/pawloop/issues/839) 기능 존폐 | [#849](https://github.com/sanghyunbang/pawloop/issues/849) · [#850](https://github.com/sanghyunbang/pawloop/issues/850) · [#851](https://github.com/sanghyunbang/pawloop/issues/851) |
| [#840](https://github.com/sanghyunbang/pawloop/issues/840) 수익원 | [#852](https://github.com/sanghyunbang/pawloop/issues/852) · [#853](https://github.com/sanghyunbang/pawloop/issues/853) · [#854](https://github.com/sanghyunbang/pawloop/issues/854) · [#855](https://github.com/sanghyunbang/pawloop/issues/855) |
| [#841](https://github.com/sanghyunbang/pawloop/issues/841) 수익 측정 | [#856](https://github.com/sanghyunbang/pawloop/issues/856) · [#857](https://github.com/sanghyunbang/pawloop/issues/857) · [#858](https://github.com/sanghyunbang/pawloop/issues/858) |
| [#842](https://github.com/sanghyunbang/pawloop/issues/842) 유입 경로 | (없음) |

대신 운영 품질과 출시에 집중합니다 — 🎯 [#860](https://github.com/sanghyunbang/pawloop/issues/860) 실제 운영과 장애 대응(새로), [#815](https://github.com/sanghyunbang/pawloop/issues/815) 앱스토어 출시, [#816](https://github.com/sanghyunbang/pawloop/issues/816) 채팅 부하 테스트.

| 목표 | 전 | 후 |
|:---|:---|:---|
| 🎯 [#860](https://github.com/sanghyunbang/pawloop/issues/860) 실제 운영과 장애 대응 | — | P1 (새로) |
| [#815](https://github.com/sanghyunbang/pawloop/issues/815) 앱스토어 1.2 재심사 | P1 | 그대로 |
| [#837](https://github.com/sanghyunbang/pawloop/issues/837) 비용 안전장치 | P1 | P3 — 예산 알림 [#843](https://github.com/sanghyunbang/pawloop/issues/843) 은 [#860](https://github.com/sanghyunbang/pawloop/issues/860) 으로 옮김 |
| [#824](https://github.com/sanghyunbang/pawloop/issues/824) 지도·장소 다듬기 | P2 | P3 |
| [#838](https://github.com/sanghyunbang/pawloop/issues/838) ~ [#842](https://github.com/sanghyunbang/pawloop/issues/842) | P1 ~ P3 | 닫음 |
| [#816](https://github.com/sanghyunbang/pawloop/issues/816) · [#817](https://github.com/sanghyunbang/pawloop/issues/817) · [#825](https://github.com/sanghyunbang/pawloop/issues/825) · [#826](https://github.com/sanghyunbang/pawloop/issues/826) | | 그대로 |

## 결과

- 사업 계획 문서 둘(수익화 · 시장과 경쟁)은 2026-12-10 에 [보관함](../archive/README.md)으로 옮겼습니다.
- 되돌리는 비용은 낮습니다. 닫은 이슈는 다시 열면 되고, 설계와 조사는 [#859](https://github.com/sanghyunbang/pawloop/issues/859) 와 각 이슈 본문에 그대로 남아 있습니다.
