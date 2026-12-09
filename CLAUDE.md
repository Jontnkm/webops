# AI WebOps(가칭) — Claude Code 작업 안내

웹사이트 주소를 넣으면 기능 결함·접근성·로딩 속도·검색 노출을 검사하고, 쉬운 말로 원인과 해결 방법을 보여 주는 제품.
회사(웹에이전시, 주 고객 공공기관·공기업)에 제안하기 위해 만드는 중이다. 사용자는 웹 퍼블리셔이며 서버·DB는 배우는 중이다.

- 기획서(로드맵 1~9단계): https://claude.ai/artifact/7VLzffPvHyKJnBwfa6WnUN
- 작업 인수인계(11/16): https://claude.ai/artifact/9a1QzfcNtQFfwWngPdYviJ
- 작업 기록(11/17): `docs/worklog-2026-11-17.md`
- GitHub: https://github.com/Jontnkm/webops (main)

## 구조

- `runner/` 검사 실행기 (Node.js, ESM). Playwright·axe-core(한국어 locale)·Lighthouse(desktop).
  - `src/scan.js` CLI → `src/scanner.js` 순서 → `src/checks/*` → `src/normalize.js`(표준 JSON, 쉬운 말 설명) → `runner/output/scan-<jobId>.json`
  - 페이지마다: 열기 + 끝까지 스크롤(`checks/scroll.js`) → 접근성 → 링크 → 문제 위치 캡처(`checks/shots.js`, 빨간 상자, `output/shots/<jobId>/`) → 휴대폰 화면(+캡처). Lighthouse는 첫 페이지만.
  - **점검 종류 7가지**(사용자 요청 11/19, `--check`, 서버 `scan/ScanType`, DB `scan_job.check_type`): all 종합점검(기본, 검사 범위 선택 가능) · function 기능 · a11y 웹접근성 · perf 로딩속도(모든 페이지 Lighthouse performance) · seo SEO(모든 페이지 Lighthouse seo) · security 보안(`checks/security.js`: https·HSTS·클릭재킹·nosniff·CSP·서버 버전 노출·쿠키 Secure/HttpOnly + 사이트 한 번 인증서 만료·신뢰·http→https 넘김. 관리자 주소 찔러보기 같은 공격성 검사는 하지 않음) · mobile 모바일환경(처음부터 휴대폰 브라우저로 열고 `inspectMobile`: 가로 밀림·viewport 없음(반응형 아님 안내)·확대 막음·12px 미만 글자, `--mobile-url` 모바일 전용 주소 · DB `mobile_url`). 종합점검 외에는 늘 웹사이트 전체 페이지(서버가 SITE로 강제). `scanner.planOf`가 종류별 단계, `normalize CATEGORIES_BY_CHECK`가 결과 분류를 거름. 결과의 `scope.check`로 화면 영역을 그 분야만 보여 줌. 재검사 비교도 같은 점검 종류끼리.
  - 검사 범위 3가지(종합점검에서만 선택, 기본 SITE. 서버 `scan/ScanScope`, DB 컬럼 없이 url·max_pages로 판단): MAIN 메인 페이지만(`--main`, 주소를 사이트 첫 화면 / 로), PAGE 입력한 현재 페이지, SITE 웹사이트 전체 점검(`--pages <상한> --concurrency <탭 수>`, 안전 상한 `webops.scan.max-pages`=300, 탭 `webops.runner.site-concurrency`=3).
  - 전체 점검 2단계: ① `discoverPages` 그림·글꼴 막고 domcontentloaded로 같은 도메인 링크를 빠르게 훑어 검사할 페이지를 모두 확정(탭 5개, 오류 응답·리다이렉트 중복 제외, 상한 초과분은 남은 주소로). 게시판 글: `templateKey`(nttId·bbsSn 등 게시물 번호 값, 숫자인 id·no·seq·page 등, 숫자 경로 칸을 뺀 주소)가 같으면 같은 모양 → `--posts latest`(기본, 처음 찾은=최신 1개) / `all`. 화면 "상세 옵션", DB `all_posts_yn`(scan_job·site). ② 확정 목록을 탭 여러 개로 검사. `--no-scroll`, `--no-shots`.
  - 진행 막대: 실행기가 `  % 단계 완료수 전체수`(page · discover · scan · lighthouse) 출력 → `ScanService`가 읽어 `ScanJob.getPercent/getStepText/isIndeterminate` → `/api/scans/{id}` → progress.html 막대. progress.html 스크립트(th:inline)에 대괄호 두 개 연속 금지(Thymeleaf 식으로 읽음).
  - 같은 자리 묶기(`normalize.mergeShared`, 사용자 요청: 같은 자리 반복은 1건, 자리가 다르면 따로): 페이지 안·여러 페이지 모두. 링크·이미지·파일·데이터는 같은 주소, 스크립트는 같은 메시지, 접근성은 같은 규칙+같은 **자리**(`checks/a11y.js addPlaces`가 브라우저에서 구한 구조: 태그.클래스 경로, 안정된 id에서 멈춤, 목록 li·표 줄·같은 클래스 블록·문장 안 강조/링크는 몇 번째인지 뺌, 그 밖에는 몇 번째 유지) + 글자색 대비는 같은 색 조합. 휴대폰은 `placeOf(selector)`. 합친 항목 = 1건 + `pages[]` + `occurrences`(실제 발견 횟수). 글자색 대비 description에 대비 값·글자색·배경색·글자 크기. 페이지별 summary도 페이지 안 반복은 묶은 기준. 서버는 `Finding.onPage/pageList/shared/repeated/occurrenceCount`, `RuleGroup.occurrenceTotal` (화면: "같은 자리 n번 반복 · 1건으로 셈").
  - 공공 웹사이트 필수 요소(`checks/essentials.js`, **`--public`(공공기관 검사)일 때만**, 정상으로 열린 페이지마다. 기본은 일반 검사): 개인정보처리방침 링크(없으면 ESS_PRIVACY HIGH) · 이용약관 링크(ESS_TERMS LOW, 서비스 있는 사이트만 필요) · 저작권 표시(ESS_COPYRIGHT LOW). 찾은 문구는 `pages[].essentials`, 여러 페이지에서 빠지면 1건 + pages[].
  - `src/pdf.js` 서버의 `/scans/{id}/print` 화면을 PDF로 (127.0.0.1만).
  - 종료 코드: 0 완료, 1 오류, 2 (첫) 페이지 접속 불가
  - `test-pages/broken.html`에 일부러 넣은 오류 + `test/verify.js`로 검증 (현재 68/68 통과 = Lighthouse 제외 시 63; 게시판 글 최신 1개/모두, 진행 막대 단계, 스크롤 없는 비교 검사, 웹사이트 전체 점검(탭 3개·같은 경로 5개 제한), 안전 상한, 공통 영역 합치기, 같은 자리 묶기·대비 근거, 공공 필수 요소 포함). 기능을 바꾸면 verify에 항목을 추가하고 통과시킬 것. verify는 4173 포트를 쓰므로 테스트 페이지 서버가 떠 있으면 먼저 끌 것.
- `server/` Spring Boot 4.1 + Thymeleaf, Java 17, Jackson 3(`tools.jackson.*`).
  - `scan/ScanService` 실행기를 백그라운드로 `node src/scan.js <url> --job-id <id> --out <dir>` 실행, 진행 메시지("  - ...") 수집, 결과 JSON 읽기. 진행 중에는 메모리, 시작·끝은 DB에 저장(`store/ScanStore`), 메모리에 없으면 DB에서 되살림. 끝나면 `ScanFinishedEvent` 발행.
  - DB: H2 파일(`WebOps\data\webops.mv.db`, git 제외), JPA `ddl-auto=update`. 테이블은 기획서 3장 이름 그대로 `site`·`scan_job`(요약 컬럼 + `report_json` 원본)·`scan_page_result`·`finding` + `alert_log`. 회사 DBMS가 정해지면 드라이버·접속 설정만 교체. 서버 재시작 시 진행 중이던 검사는 FAILED로 정리.
  - 재검사 비교: 같은 url·같은 max_pages의 직전 DONE 검사와 finding.fingerprint로 새로 생김/해결됨/그대로 (`ScanStore.compare` → `scan/Comparison`). 직접 확인 필요 항목은 비교 제외.
  - 정기 검사: `site/SiteService`(등록·수정·지금 검사·`runDue`), `site/SiteScheduler`(30초마다 next_run_at 지난 사이트 검사, DAILY/WEEKLY + 시각), `site/TrendView`(추이 그래프 좌표 0~100%, 선은 SVG non-scaling-stroke, 점·글자는 HTML).
  - 알림: `alert/AlertService`가 ScanFinishedEvent를 받아 사이트 검사만 판단(SITE_DOWN·RECOVERED·NEW_BROKEN_LINK·SCAN_FAILED), `spring.mail.host` 없으면 보내지 않고 alert_log에 SKIPPED. 메일 테스트는 가짜 SMTP(127.0.0.1:2525)로 했음.
  - `scan/UrlGuard` 내부망·localhost 차단(SSRF). 테스트 때만 `--webops.scan.allow-private-targets=true`. 정기 검사는 검사 직전에 다시 확인.
  - `web/ResultView` 결과 화면 데이터(항목별 결과, 속도 지표 그래프 위치, 개선 방안, 지표별 관련 원인, 페이지별 점수표, 비교), `web/RuleGuide` 규칙별 쉬운 안내(title·action·owner·why·fix·example).
  - `web/A11yGuideline` axe 규칙 → KWCAG 2.2 검사항목(번호·이름·원칙) + WCAG 2.2 성공 기준·등급. 팝업·목록 칩·PDF에 표시, "인증 심사 판정과 다를 수 있음" 명시. 새 axe 규칙이 보이면 여기에 추가.
  - `web/Kwcag` KWCAG 2.2 검사항목 33개(4원칙, 항목마다 직접 확인 방법) + `ResultView.kwcag()`: 항목별 문제 있음/확인 필요/자동 검사 이상 없음/직접 확인. 결과 화면 "접근성 지침 검사항목"(문제 항목 누르면 K:번호로 걸러 보기), 보고서 접근성 장에 33개 표 + 확인 체크 칸. 웹 애플리케이션 접근성 준수는 4.2.1. 확인 필요·직접 확인 줄을 누르면 확인 가이드 팝업(`web/KwcagGuide`: 확인할 곳·확인 순서·이런 경우 문제·도구, 확인 필요면 보류된 위치 목록 → 위치 캡처 팝업).
  - 검사 종류: 첫 화면 상세 옵션 "일반 검사(기본) / 공공기관 검사"(폼 `audit`=GENERAL/PUBLIC) → `ScanJob.publicCheck`, DB `scan_job.public_check_yn` → 실행기 `--public`. 정기 검사(site)에는 아직 없음.
  - 접근성 보고서 PDF: `templates/report-a11y.html`(`/scans/{id}/print-a11y`) → `/scans/{id}/a11y-report.pdf`(`output/a11y-<id>.pdf` 재사용). 1쪽 요약(검사항목 결과 막대·원칙별 막대·심각도·먼저 고칠 3가지) → 33개 표+확인 칸 → 접근성 문제 상세 → 자동 판단 못 한 곳. 결과 화면 "접근성 지침 검사항목" 제목 옆 버튼(`a[data-pdf]`, 진행 표시 공용)은 **종합점검일 때만**. 웹접근성 점검(A11Y)은 머리글 "PDF 보고서 다운로드"(`/report.pdf`)가 곧 접근성 보고서(서버가 A11Y면 print-a11y로 만듦).
  - 첫 화면(`index.html`, Figma 6:2): 남색 머리 띠(제목·주소 입력·검사 시작) → 흰 카드가 40px 겹쳐 올라옴(본문 폭 1200px): 점검 종류 카드 7개(44px 아이콘 칸) + 설명 상자 → 종합점검일 때만 "검사 범위" 카드, 모바일환경일 때만 모바일 주소 입력칸(스크립트로 hidden 토글) → 최근 검사 카드. **상세 옵션(공공기관 검사·게시판 글)과 "로딩 속도·SEO 점수도 측정" 체크는 사용자 요청으로 `<!--/* */-->` 주석 보류 중** — 사용자가 위치를 정해 복구 요청하면 풀 것. 그동안 종합점검은 첫 페이지 속도·SEO를 기본 측정.
  - 점검 종류 설명 상자(`.type-detail`): 모든 종류가 같은 구조(이름·설명 → 소제목+작은 안내 → 점검 항목 카드 3개 `.check-items[data-type]`, 종합점검 포함 7가지). 실행기가 실제로 보는 것만 적음 — 검사 내용을 바꾸면 이 문구도 고칠 것. 모바일환경은 카드 아래 모바일 주소 체크.
  - 최근 검사(첫 화면 아래, 좌우 분할은 없앰 · 사용자 결정 12/09): 3열 카드(1100px 이하 2열, 640px 이하 1열), 한 쪽 6개(`RECENT_PER_PAGE`) + 페이지 번호, 제목 줄 오른쪽 주소 검색(`?q=`, url 부분 일치·대소문자 무시, 페이지 번호·삭제 후에도 검색어 유지). 카드: 주소 · 점검 종류 뱃지 / 품질 점수 · 발견된 문제(완료가 아니면 상태 뱃지) / 시계 · 날짜, 삭제는 오른쪽 아래 동그라미 ×. 머리글 메뉴 "최근 검사 기록"은 `/#recent`.
  - 디자인 기준(`DESIGN.md`, Figma I8wvG8eR1WBEjnk1R1RURf): 색·글자·간격·모서리·그림자는 `static/css/tokens.css`의 역할 변수(`--c-*`·`--space-*`·`--radius-*`·`--shadow-*`)만 쓰고 `--p-*`(원색)는 화면 CSS에서 직접 쓰지 않음. 글꼴 Pretendard(`static/fonts/`, OFL). 공통 머리글 높이 64px(`fragments/common :: header(active)`, active = scan/sites/'', 로고는 `:: brand`) → 결과 화면 높이 계산 `calc(100vh - 65px)`.
  - Lighthouse 점수가 여러 페이지면 영역 점수는 평균(`ResultView.lighthouseAverage`), 페이지별 점수표에 "속도 n점 · SEO n점".
  - Thymeleaf 주의: 같은 태그에서 `th:if`가 `th:with`보다 먼저 처리됨 → th:if에서 th:with 변수를 쓰지 말 것.
  - 품질 점수는 WebOps 자체 계산식(`scan/QualityScore`: 페이지마다 문제 종류별 심각20·높음10·보통4·낮음1 감점, 검사 점수는 페이지 평균·안 열린 페이지 0점)이며 화면·PDF에 계산 방법을 밝힌다.
  - 화면 경로: `/sites`(목록·등록), `/sites/{id}`(추이·검사 기록·알림 기록·설정), `/sites/{id}/run`·`/toggle`·`/delete`.
  - 검사 영역 4가지(`ResultView.areas()`/`areaOf`): ① 기능 결함(페이지 접속·깨진 링크·깨진 이미지·파일 불러오기 오류·데이터 불러오기 오류·스크립트 오류) ② 접근성 ③ 로딩 속도 ④ SEO ⑤ 보안 ⑥ 모바일 환경 ⑦ 필수 요소(개인정보처리방침·이용약관·저작권 표시, 공공기관 검사일 때만 — 페이지에 essentials가 있을 때). 결과 화면 왼쪽 "영역별 검사 결과", 유형 선택 상자는 영역별 optgroup(+ `AREA:FUNCTION` 영역 전체), 보고서는 1쪽 영역 카드 + 영역별 장(章). 명칭은 사용자 요청("검색 노출"→"SEO", "링크/이미지"→"깨진 링크/깨진 이미지").
  - **검사 결과 화면**(작업용, `templates/result.html`)과 **PDF 보고서**(고객용, `templates/report.html` → PDF)는 이름·버튼·구성을 구분한다. 결과 화면(Figma 9:257): 제목 줄(검사 결과 · 주소 · 정보) 오른쪽에 원본 데이터(JSON) · 다시 검사 · 새 검사 · "PDF 보고서 다운로드"(`/scans/{id}/report.pdf` 바로 받기, 진행 표시). 왼쪽(남은 폭): 남색 품질 점수 카드 + 숫자 카드 3개 → 지난 검사 비교 띠 → 영역 타일(4열, 누르면 아래 세부 항목 줄) → 접근성 지침 → 로딩 속도 막대. 오른쪽(520px): 심각도 탭 · 유형 칩(맨 위 고정) → 개선 방안(6개 + 더 보기) → 전체 문제. 1000px 이하는 위아래로 쌓음. 팝업 폭 560. 미리 보기는 `/scans/{id}/print`. 결과 화면: 좌우 분할(각각 스크롤), 심각도 탭, 카드·칩 필터, `<template>` + 겹쳐 열리는 비모달 `<dialog>` 팝업, 팝업 안 위치 캡처. 팝업 자리(`autoPlace`, 사용자 요청 11/19): 새 팝업은 열린 팝업을 가리지 않는 빈자리 중 누른 영역 가운데에 가장 가까운 곳(원래 폭 → 560 → 440px 순으로 시도), 자리가 없으면 브라우저 정가운데. 한 번 뜬 팝업은 다른 팝업을 열고 닫아도 안 움직임. 가장 최근에 열거나 누른 팝업이 z-index 맨 위. 제목 줄을 끌어 옮길 수 있음(화면 안으로 제한, 더블클릭 시 빈자리로 다시 놓음). 팝업이 3개 이상이면 오른쪽 아래 고정 빨간 버튼 "모든 팝업 닫기 n개"(`#close-all-popups`, 팝업보다 위).
  - `templates/report.html` + `static/css/report.css` 인쇄용(A4) 보고서. 1쪽(Figma 13:2, `.page-one.p1`): 남색 표지 띠(종이 위·옆 끝까지) → 품질 점수 원형판 + 숫자 3개 + 지난 검사 비교 → 심각도 막대 → 영역별 결과 카드(윗선 색 = 가장 급한 심각도) → 먼저 고칠 것 5가지 → 바닥글. 2쪽부터 페이지별 점수, 이어서 영역별 장(문제가 있는 장은 새 쪽: 세부 항목표/속도 지표 → 할 일 → 문제 상세). 그래프 값은 `web/ReportCharts`(모델 `chart`)가 계산. 쪽 여백은 report.css `@page`가 정함(1쪽 위·옆 0, 아래 16mm 쪽 번호 자리 / 2쪽부터 14·12·16mm, pdf.js `preferCSSPageSize`). 1쪽은 인쇄 시 높이 280mm(약 1058px) 고정·넘치면 잘림 — 요소를 늘리면 미리 보기에서 높이 확인. 접근성 보고서도 같은 표지 띠(`.cover`). `/scans/{id}/report.pdf`가 실행기 `pdf.js`로 PDF 생성(`output/report-<id>.pdf`에 한 번 만들면 재사용).
  - 화면 경로: `/scans/{id}/shots/{name}.jpg` 캡처, `/scans/{id}/print` 인쇄용, `/scans/{id}/report.pdf`.

- `demo/` **12/09부터 GitHub Pages는 `demo/live/index.html`(실제 서버로 넘겨 주는 안내 페이지)만 배포**. 지금은 이 PC의 공개 모드 서버(8090, DB `data/public`, jar `.tools/public/webops.jar`) + Cloudflare 임시 터널 주소라 터널을 다시 켜면 주소 2곳(meta refresh·SERVER)을 바꿔 푸시. Oracle 서버가 생기면 그 주소로. 아래 정적 데모는 보관만 함. (이전) GitHub Pages용 정적 데모(사용자 요청 11/19). `node demo/build-demo.mjs`(서버 켠 상태)가 테스트 페이지 검사만 골라 `demo/site`에 화면·캡처·PDF·JSON을 저장, 주소를 상대 경로로 바꾸고 서버 기능(검사·검색·삭제·정기 검사)은 `demo.js`가 막고 안내. 테스트 페이지(127.0.0.1:4173) 외 주소가 섞인 검사는 넣지 않고 멈춤. 배포는 `.github/workflows/demo-pages.yml`(Settings → Pages → Source: GitHub Actions 필요), 주소 https://jontnkm.github.io/webops/. 화면을 고치면 데모도 다시 만들 것. 자세한 건 `demo/README.md`.

- `deploy/` 외부 공개(사용자 결정 12/09: Oracle Cloud 상시 무료 서버, 로그인 없이, 첫 주소는 GitHub Pages가 서버로 넘겨 줌). 루트 `Dockerfile`(Java 17 + Playwright 이미지, 태그는 runner의 playwright 버전과 같게) + `deploy/docker-compose.yml`(webops + Caddy https, 주소 `<IP>.sslip.io`) + `deploy/setup.sh <공인IP>`(포트·Docker·방화벽·실행) + `deploy/firewall.sh`(컨테이너 → 내부 주소 차단, 리다이렉트 SSRF 방어). 공개 모드 = `application-public.properties`(`--spring.profiles.active=public`): `config/PublicSiteGuard`가 삭제·/sites 막기, IP당 1시간 검사 수 제한(실제로 시작된 검사만 셈), 화면 모델 `publicSite`로 삭제 버튼·정기 검사 메뉴 숨김, h2 콘솔 끔, CSS 내용 해시 주소. 오류 화면 `error/4xx.html`(문구는 `spring.web.error.include-message`, Boot 4 이름). 서버 시작 시 이전 PDF 삭제(`ScanService.clearCachedPdfs`). 이 PC엔 Docker가 없어 이미지는 서버에서 처음 빌드됨. 자세한 건 `deploy/README.md`.

## 실행

```bash
cd runner && npm install && npx playwright install chromium   # 처음 한 번
run-server.cmd                                               # WebOps 폴더에서, http://127.0.0.1:8080
npm run verify                                               # 실행기 검증 (WebOps 폴더에서)
```

- JDK는 시스템에 없음. `WebOps\.tools\jdk-17`(git 제외)을 run-server.cmd가 JAVA_HOME으로 씀. 컴파일 확인: `server`에서 `JAVA_HOME=..\.tools\jdk-17` + `mvnw.cmd -q compile`.
- CSS·HTML·Java 변경은 서버 재시작 후 반영(8080 포트 프로세스 종료 → run-server.cmd).
- DB 보기: http://127.0.0.1:8080/h2-console (JDBC URL `jdbc:h2:file:../data/webops;MODE=LEGACY`, 사용자 `sa`, 비밀번호 없음). 개발용, 운영에서는 `spring.h2.console.enabled=false`.
- H2 파일 DB는 서버가 켜져 있는 동안 잠김 → 그동안 `mvnw test`(컨텍스트 로딩 테스트)는 DB를 못 열어 실패할 수 있음.
- Git Bash에서 curl로 한글 폼 값을 보내면 깨져 400이 남 → 한글 값 테스트는 Node fetch나 브라우저로.

## 이 PC의 함정

- `NoDefaultCurrentDirectoryInExePath=1`: 배치 파일에서 현재 폴더 프로그램을 이름만으로 못 부름 → 전체 경로로 호출.
- `.cmd` 파일은 영문 주석 + CRLF여야 함(`.gitattributes`로 고정). 한글 주석 넣지 말 것.
- WebOps 폴더에서 `node src/scan.js`는 실패 → `npm run scan -- <url>` 사용.

## 지켜야 할 규칙 (사용자 요청)

- 화면 문구는 **일반인도 아는 쉬운 말**. 전문 용어는 괄호로만(예: "정상 (응답 코드 200)").
- 문제 상세 라벨: '원인' · '해결 방법' · '추천 개선 방안(고치기 전 | 고친 후)'. 담당 표시는 화면에 내지 않음.
- 데이터가 없는 수치(예: 웹사이트 평균값)는 지어내지 않는다. 기준선은 Lighthouse 평가 기준이라고 밝힌다.
- 카드 크기 통일, 이상 없는 항목은 누를 수 없게. 팝업은 누른 쪽 영역 가운데(다른 팝업이 있으면 가리지 않는 빈자리), 딤 없이 그림자, 여러 개 겹침, × 로만 닫힘(3개 이상일 때만 "모든 팝업 닫기" 버튼 추가).
- 화면을 바꾸면 브라우저에서 1440 / 1100 / 820 / 375px로 확인하고 가로 넘침이 없는지 본다.
- 고객사 실제 사이트 검사 결과는 서비스 화면에서 직접 확인하기 전에는 근거로 쓰지 않는다. 검사 결과 파일은 git에 올리지 않는다.
- 커밋·푸시는 사용자가 요청할 때만. 커밋 메시지는 한국어.

## 다음 할 일 (순서 권장)

1. 회사 DBMS 확정 후 DB 교체 + 운영용 DDL 관리(ddl-auto=validate), 회사 메일 서버(SMTP) 설정
2. 리다이렉트 후 내부망 주소 재확인 (사이트 전체 검사로 여는 페이지가 늘어 더 중요해짐)
3. 로그인·고객사 구분(기획서 tenant·app_user), 오래된 검사 기록·캡처 정리 정책
4. AI 해석, 시나리오 기능 검사(로그인·검색·글쓰기), WMS 연동

완료(11/17): 문제 위치 화면 캡처, 사이트 전체 검사(최대 20페이지 + 페이지별 점수표), PDF 보고서, 스크롤 후 검사,
검사 기록 DB 저장(H2), 재검사 비교, 정기 검사 + 품질 추이 그래프, 문제 발생 알림 메일.
