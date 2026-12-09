# WebOps 디자인 작업 메모

디자인 고도화 작업 때 Claude Code가 먼저 읽는 메모. 2026-12-09에 Figma 시안을 만들면서 정한 내용이다.
관련 문서: `CLAUDE.md`(화면 규칙·실행법), Claude Doc "WebOps 디자인 고도화 작업 정리"(현황 조사와 작업 순서).

## 1. Figma 시안

- 파일: https://www.figma.com/design/I8wvG8eR1WBEjnk1R1RURf (팀: 아이웍스인터렉티브, Pro)
- fileKey: `I8wvG8eR1WBEjnk1R1RURf`
- 같은 이름의 thkim's team(Starter) 파일은 MCP 한도로 중간에 멈춘 것이다. 쓰지 않는다.
- Starter 팀은 Figma MCP 호출 한도가 매우 작다. Figma 작업은 반드시 Pro 팀 파일에서 한다.

| 페이지 | 페이지 ID | 내용 |
|---|---|---|
| 01 Foundations | `0:1` | 색·글자·간격·모서리·그림자 기준값 (보드 `2:2`) |
| 02 Components | `1:2` | 공통 부품 (보드 `3:2`) |
| 03 Screens | `1:3` | 첫 화면 `6:2`, 검사 결과 `9:257` (1440px) |
| 04 PDF Report | `1:4` | PDF 보고서 1쪽 A4 `13:2` (794×1123) |

화면과 코드가 다르면 **Figma가 아니라 사용자에게 먼저 확인**한다. 시안은 제안이고 아직 확정이 아니다.

## 2. 디자인 방향

- 사용자가 고른 방향: **새 인상으로 재설계** (지금 모습 정리만 하는 것이 아님)
- 범위: 디자인 기준값 + 공통 부품 + 주요 화면 + PDF 보고서
- 주 색: 회사(오픈브릭스, 전 아이웍스인터렉티브) 브랜드 색 **#0E88D3** (openbricks.kr 사용 색)
- 첫 화면: 진한 남색(#0B2C47) 머리 띠에 큰 주소 입력칸, 그 아래 카드들이 띠 위로 40px 겹쳐 올라옴
- 검사 결과: 좌우 분할 유지. 품질 점수는 남색 카드 + 원형 그래프. 오른쪽은 심각도 탭 → 필터 칩 → 개선 방안 → 전체 문제

## 3. 기준값 (CSS 변수 이름은 Figma 변수의 code syntax와 같음)

### 색 — 역할 이름으로 쓴다

| CSS 변수 | 값 | 쓰임 |
|---|---|---|
| `--c-accent-brand` | #0E88D3 | 그래프·강조선·로고 바탕 (**글자색으로 쓰지 않음**) |
| `--c-bg-brand` | #0A6FB0 | 주 버튼 바탕 (흰 글자 5.4:1) |
| `--c-bg-brand-hover` | #09558A | 주 버튼 눌림 |
| `--c-text-link` | #0A6FB0 | 링크 글자 |
| `--c-text-brand` | #09558A | 선택된 탭·칩 글자 |
| `--c-bg-brand-subtle` | #EAF5FC | 선택된 칸 바탕 |
| `--c-bg-brand-deep` | #0B2C47 | 첫 화면 머리 띠, 점수 카드, 보고서 머리 띠 |
| `--c-accent-brand-soft` | #A7D4F1 | 남색 바탕 위 보조 글자 |
| `--c-bg-canvas` | #F2F5F9 | 화면 바탕 |
| `--c-bg-surface` | #FFFFFF | 카드 바탕 |
| `--c-bg-subtle` | #F8FAFC | 연한 칸 |
| `--c-bg-muted` | #E8EDF3 | 칩·비활성·탭 바탕 |
| `--c-bg-inverse` | #0F1B2D | 번호 동그라미 |
| `--c-text-primary` | #0F1B2D | 본문 (17.3:1) |
| `--c-text-secondary` | #4A5A6E | 보조 글자 (7.1:1) |
| `--c-text-disabled` | #8B99AB | 비활성 (본문 글자에 쓰지 않음) |
| `--c-text-on-brand` | #FFFFFF | 진한 바탕 위 글자 |
| `--c-border-default` | #D6DEE8 | 테두리 |
| `--c-border-strong` | #B7C3D1 | 입력칸·보조 버튼 테두리 |
| `--c-border-brand` | #0E88D3 | 선택된 카드 테두리 |
| `--c-border-focus` | #FFBF47 | 키보드 초점 3px (그대로 유지) |
| `--c-accent-track` | #E8EDF3 | 원형 그래프 바탕 고리 |

심각도·상태 (글자색 = fg, 연한 바탕 = bg, fg는 bg 위에서도 4.5:1 이상):

| 단계 | fg | bg |
|---|---|---|
| 심각 `--c-severity-critical-*` | #C62828 | #FDECEC |
| 높음 `--c-severity-high-*` | #C2410C | #FFF1E8 |
| 보통 `--c-severity-medium-*` | #9A6700 | #FFF7E0 |
| 낮음 `--c-severity-low-*` | #52627A | #EEF1F6 |
| 이상 없음 `--c-status-ok-*` | #0F7A3D | #E8F6EE |

기본 팔레트(primitive)는 `--p-brand-50`~`--p-brand-900`, `--p-gray-0`~`--p-gray-900` 등이다. 화면 CSS에서는 primitive를 직접 쓰지 말고 위의 역할 변수만 쓴다.

### 글자 (지금 17가지 → 11단계 + 코드용 1)

| 스타일 | 크기 / 굵기 / 줄 간격 |
|---|---|
| Display/Score | 44 / Bold / 1.1 (점수 숫자) |
| Heading/H1 | 28 / Bold / 1.35 |
| Heading/H2 | 20 / Bold / 1.4 |
| Heading/H3 | 17 / Bold / 1.45 |
| Body/Large | 16 / Regular / 1.65 |
| Body/Default | 15 / Regular / 1.6 |
| Body/Strong | 15 / Medium / 1.6 |
| Label/Default | 14 / Medium / 1.45 |
| Label/Small | 13 / Medium / 1.4 |
| Caption/Default | 13 / Regular / 1.5 |
| Caption/Micro | 12 / Medium / 1.4 |
| Code/Default | 13 / JetBrains Mono → D2Coding → Consolas |

- 글꼴: 코드에서는 **Pretendard**를 쓴다. Figma에는 Pretendard가 없어서 Noto Sans KR로 대신 그렸을 뿐이다.
- Pretendard 파일은 CDN 말고 `static/fonts/`에 넣어 불러온다 (PDF 실행기·공공기관 내부망 때문). 배포 가능 여부는 아직 사용자 확인 전이다.
- 첫 화면 머리 띠 제목만 40px Bold로 키웠다.

### 간격 · 모서리 · 그림자

- 간격 `--space-N`: 2, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64
- 모서리: `--radius-sm` 6 (칩·뱃지), `--radius-md` 10 (버튼·입력칸·목록 줄), `--radius-lg` 16 (카드·팝업), `--radius-full` 999
- 그림자 (색은 #0F1B2D 기준):
  - Card: `0 1px 2px rgba(15,27,45,.05), 0 1px 3px rgba(15,27,45,.04)`
  - Raised: `0 4px 12px rgba(15,27,45,.06), 0 12px 28px rgba(15,27,45,.08)`
  - Popup: `0 8px 16px rgba(15,27,45,.08), 0 24px 48px rgba(15,27,45,.16)`
- 화면 폭 점검 기준: 1440 · 1100 · 820 · 375px. 첫 화면 본문 폭 1200px, 결과 화면 오른쪽 패널 520px.

## 4. 공통 부품 (02 Components)

| 부품 | Figma ID | 메모 |
|---|---|---|
| Icon/* | `3:15`~`3:67` | 지금 코드 SVG 그대로 + download 아이콘 추가. 점검 종류 아이콘 24px, 선 2px |
| Button | `3:83` | Style=Primary/Secondary/Ghost × Size=Medium/Small |
| Badge/Severity | `3:102` | 심각/높음/보통/낮음/이상 없음. 점 + 글자 (색만으로 구분 안 함) |
| Chip/Filter | `3:112` | Default/Selected, 알약 모양 |
| Input/URL | `3:128` | Default/Focus(3px 노란 테두리) |
| App Header | `4:11` | 높이 64, 흰 바탕 + 아래 테두리 |
| Stat Card | `4:31` | 이름 / 숫자 / 단위 / 설명 |
| Check Type Card | `4:55` | Default/Selected, 아이콘 타일 44px |
| Recent Scan Card | `4:56` | 주소·점검 종류 뱃지 / 점수·문제 수 / 날짜·삭제(동그라미 ×) |
| Area Check Row | `4:120` | Issue(누를 수 있음, 화살표) / OK / Skipped(누를 수 없음) |
| Improvement Item | `4:122` | 번호 동그라미 + 제목 + 심각도 뱃지 |
| Issue Row | `4:134` | 심각도 뱃지 + 유형 + 제목 + 건수 |
| Popup / Issue Detail | `4:148` | 폭 560, 원인 · 해결 방법 · 추천 개선 방안(고치기 전/고친 후) |

## 5. 시안에서 바뀐 점 (코드 반영 시 주의)

1. **결과 화면 동작 버튼 위치**: 시안은 다시 검사·원본 데이터·새 검사·PDF 보고서 다운로드를 머리글이 아니라 **제목 줄 오른쪽**에 두었다. 기존 규칙(머리글 오른쪽 끝)과 다르므로 **코드에 옮기기 전에 사용자에게 확인**한다.
2. 첫 화면 머리글 메뉴: 검사하기 / 정기 검사 / 최근 검사 기록 (선택된 메뉴는 연한 파랑 바탕).
3. 최근 검사: 시안은 3열 카드 6개 + 쪽 넘김이다. 기존 규칙은 "좌우 분할, 한 쪽 6개, 카드 높이 184px"이므로 바꿀지 사용자에게 확인한다.
4. 품질 점수: 원형 그래프 (남색 카드). 지난 검사 대비 증감 뱃지(▼ 7점).
5. 로딩 속도: 지표마다 좋음·개선 필요·나쁨 3구간 막대 + 이 사이트 점. 기준선은 Lighthouse 평가 기준이라고 계속 밝힌다.
6. PDF 1쪽: 남색 머리 띠(회사명 오픈브릭스) → 점수 원형 + 핵심 숫자 3개 + 지난 검사 비교 띠 → 심각도 누적 막대 → 영역별 7칸 → 먼저 고칠 것 5가지 → 바닥 안내. 높이 약 1,005px로 A4 한 장에 들어간다.

## 6. 그대로 지킬 규칙 (CLAUDE.md와 같음)

- 쉬운 말. 전문 용어는 괄호 안에만. 명칭은 "SEO", "깨진 링크 / 깨진 이미지".
- 문제 상세 라벨: '원인' · '해결 방법' · '추천 개선 방안(고치기 전 | 고친 후)'. 담당 표시는 화면에 내지 않는다.
- 카드 크기 통일, 이상 없는 항목은 누를 수 없게.
- 팝업: 누른 영역 가운데, 뒤를 어둡게 하지 않고 그림자만, 여러 개 겹침, ×로만 닫힘, 3개 이상이면 "모든 팝업 닫기 n개".
- 데이터 없는 수치는 지어내지 않는다.
- 작업용 결과 화면과 고객용 PDF 보고서는 이름·버튼·구성을 구분한다.

## 7. 코드에 옮기는 순서

1. `app.css` 맨 위 `:root`에 3장의 변수를 정의한다 (기존 `--c-*` 이름이 바뀌므로 옛 이름은 새 변수를 가리키게 잠시 남겨 둔다).
2. Pretendard를 `static/fonts/`에 넣고 `fragments/common.html`과 보고서 템플릿 2개에서 불러온다.
3. `app.css`의 직접 적은 색 91가지·글자 크기·모서리를 변수로 바꾼다.
4. 공통 부품 → 첫 화면 → 검사 결과 → 정기 검사 → 진행 중 → 404 순서로 시안에 맞춘다. 템플릿 안 `style="…"` 27곳도 이때 없앤다.
5. `report.css`가 같은 변수를 쓰게 하고 PDF 1쪽 높이를 인쇄 미리 보기로 확인한다.
6. `node demo/build-demo.mjs`로 데모를 다시 만든다.

화면을 고칠 때마다: 서버 다시 켜기 → 1440/1100/820/375px 확인 → 키보드 초점 확인 → 글자 대비 4.5:1(큰 글자 3:1) 확인.

## 8. Figma MCP로 시안을 고칠 때

- Pro 팀 파일(`I8wvG8eR1WBEjnk1R1RURf`)만 쓴다.
- 색·크기는 변수/스타일 이름으로 찾아 묶는다 (예: `color/...`가 아니라 `bg/brand`, `text/secondary`, `space/16`, `radius/md`, 텍스트 스타일 `Body/Default`).
- 화면은 부품 인스턴스로 만들고, 새로 반복되는 요소는 02 Components에 부품으로 먼저 만든다.
- 글꼴은 Noto Sans KR(Regular/Medium/Bold)을 먼저 불러와야 글자를 고칠 수 있다.

## 9. 아직 정하지 않은 것

- 결과 화면 동작 버튼 위치 (5장 1번)
- 최근 검사 배치 (5장 3번)
- Pretendard를 서버에 같이 넣어 배포해도 되는지
- 보류 중인 첫 화면 상세 옵션(공공기관 검사·게시판 글, "로딩 속도·SEO 점수도 측정")을 시안에 넣을지
- 정기 검사 목록·상세, 진행 중, 404 화면 시안 (아직 안 만듦)
