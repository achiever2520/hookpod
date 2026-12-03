# HOOKPOD · 훅팟 — 외부 웹(PWA) 배포판

**라이브: https://achiever2520.github.io/hookpod/** (GitHub Pages, `gh-pages` 브랜치 루트, HTTPS)
저장소: https://github.com/achiever2520/hookpod (`main`·`gh-pages` 같은 내용)

피클 미니앱(`mini-apps/hookpod/index.html`)을 일반 브라우저에서 단독 실행할 수 있게 정리한 배포용 페이지. 빌드·번들러 없이 정적 파일만으로 동작한다.

## 구성

| 파일 | 역할 |
| --- | --- |
| `index.html` | 앱 전체(HTML·CSS·JS 인라인). 미니앱과 기능 동일 |
| `manifest.webmanifest` | PWA 설치 정보(이름·아이콘·테마색·standalone) |
| `sw.js` | 서비스 워커. 앱 껍데기 캐시 + 네트워크 우선 화면 로드 |
| `icon.svg`, `icon-192.png`, `icon-512.png`, `icon-maskable-512.png`, `apple-touch-icon-180.png`, `favicon-32.png` | 아이콘 |
| `make_icons.py` | 아이콘 재생성 스크립트(PIL) |
| `.nojekyll` | GitHub Pages에서 Jekyll 처리 없이 그대로 서빙 |


## v2 — UX 개편 + 계정/데이터 저장 (2026-12-03)

### 화면·직관성 개편
- **온보딩 4단계**: 인트로 → **4대 병목 ↔ 4가지 해결 스텝 카드**(① 인풋 부족 → 릴스 레퍼런스 변환 / ② 분석적 감 → 4단 바이럴 구조 / ③ 흩어진 아이디어 → 덤프·큐·프롬프터 / ④ 멘탈 → 4인 팟·주간 인증 보드, 순차 페이드인) → 프로필 → 맞춤 환영.
- **오늘의 1분 실행 가이드**: 대시보드 최상단 고정 배너. `기획 → 촬영 → 인증` 3단계를 누르면 해당 탭으로 이동하고, 실제로 해내면 자동으로 `✓` 처리(하루 단위로 초기화). 접기/펼치기 상태 저장.
- **탭별 "지금 이 탭에서 할 일" 1줄** + 핵심 카드마다 **"이럴 때 써요"** 가이드 배지.
- **1초 체험**: `🎬 샘플 릴스 링크로 1초 체험` / `💡 생각 한 줄로 체험` 버튼. 입력란에 인스타 릴스 링크를 넣으면 링크를 인식해 4단 기획본으로 변환(데모 로직).
- **투어 7단계**(탭 이동 포함) + 헤더 `❓ 사용법 보기` 버튼으로 언제든 재시작. 마이 탭에 `소개 다시 보기`·`화면 투어 시작`.
- `prefers-reduced-motion` 사용자에게는 애니메이션 최소화.

### 계정 · 저장 (Supabase)
- Supabase 프로젝트: `https://bdppkxapsetbbjjpqmah.supabase.co` (publishable key는 `index.html`의 `SB_KEY`).
- `@supabase/supabase-js@2`(jsDelivr UMD) 로드 후 `createClient`. CDN 차단·오프라인이면 앱은 게스트 모드로 그대로 동작.
- **이메일+비밀번호 회원가입/로그인**, **Google OAuth**(`redirectTo: https://achiever2520.github.io/hookpod/`), 로그아웃. 게스트도 모든 기능을 쓸 수 있고, 저장 배너·마이 탭·온보딩 환영에서 로그인을 유도한다.
- **이중 저장**: ① `auth.updateUser({ data: { hookpod_state } })` → 계정 메타데이터(항상 동작) ② `public.hookpod_states` 테이블 upsert(있으면). ③ localStorage는 게스트/오프라인 캐시.
- 로그인 시 `hookpod_states` → 메타데이터 순으로 조회해 복원하고, 로컬과 원격 중 `updatedAt`이 최신인 쪽을 쓴다. 모든 저장은 1.2초 디바운스로 클라우드에 반영.

#### `hookpod_states` 테이블 (선택, 만들면 2차 백업 활성화)
```sql
create table if not exists public.hookpod_states (
  user_id uuid primary key references auth.users(id) on delete cascade,
  state jsonb not null,
  updated_at timestamptz not null default now()
);
alter table public.hookpod_states enable row level security;
create policy "own state select" on public.hookpod_states for select using (auth.uid() = user_id);
create policy "own state insert" on public.hookpod_states for insert with check (auth.uid() = user_id);
create policy "own state update" on public.hookpod_states for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
```
테이블이 없으면 앱은 에러 없이 메타데이터+localStorage로만 동작한다(콘솔 에러 없음).

#### 확인된 프로젝트 설정 (2026-12-03)
- 이메일 로그인/가입: 켜짐, **이메일 인증 필요**(`mailer_autoconfirm: false`).
- **Google 제공자: 꺼짐** → 버튼을 누르면 "아직 준비 중" 안내만 표시. 켜려면 Supabase → Authentication → Providers → Google.
- `hookpod_states` 테이블: 아직 없음(PGRST205).

## 미니앱과 다른 점

- `<title>`을 `HOOKPOD · 훅팟 — 크리에이터 실행 팟`으로, `data-wide`(미니앱 전용 속성) 제거.
- `href="prompt:…"`(피클에게 피드백 요청) 링크 제거 → `📋 기획본 텍스트 복사하기` 버튼으로 대체. 외부 방문자에게는 피클이 없으므로.
- `localStorage` 직접 호출을 전부 안전 래퍼(`store`)로 교체. 시크릿 모드·저장소 차단·`file://`에서도 에러 없이 메모리 폴백으로 동작하고, 그럴 때만 안내 토스트를 띄운다.
- PWA 메타(theme-color, apple-mobile-web-app-*, manifest, og/twitter)와 서비스 워커 등록 추가(HTTPS·localhost에서만).
- 웹폰트 CDN 미사용: `Pretendard → Apple SD Gothic Neo → Malgun Gothic → Noto Sans KR` 시스템 폰트 스택. 네트워크 없이도 동일하게 보이도록.
- 한국어 시스템 폰트 스택, 탭 ARIA(`role=tab`, `aria-selected`), `<noscript>` 안내 추가.

## 배포 (GitHub Pages)

```bash
cd projects/hookpod-web
git add -A
git commit -m "..."
git push origin main
git push origin main:gh-pages
```

`gh-pages` 브랜치를 처음 푸시할 때 GitHub이 Pages를 자동으로 켰다(소스 `gh-pages` / 루트, `https_enforced: true`). 이후에는 `gh-pages` 푸시만으로 30초 안에 재배포된다.

참고: 이 작업 환경의 GitHub 연결(App)에는 Pages 설정 권한이 없어 `POST /repos/…/pages`는 403이었다. Pages 설정을 바꿔야 한다면 저장소 Settings → Pages에서 직접 해야 한다.

## 갱신

미니앱을 고치면 이 폴더의 `index.html`에도 같은 수정을 반영하고 `git push origin main:gh-pages`로 다시 올린다. 반영 여부는 `curl -s https://achiever2520.github.io/hookpod/ | md5sum`을 로컬 파일 해시와 비교해 확인한다. `sw.js`의 `CACHE` 이름을 올리면 방문자 캐시가 확실히 갈린다.
