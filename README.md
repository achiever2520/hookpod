# HOOKPOD · 훅팟 — 외부 웹(PWA) 배포판

**라이브: https://achiever2520.github.io/hookpod/** (GitHub Pages, `gh-pages` 브랜치 루트, HTTPS)
저장소: https://github.com/achiever2520/hookpod (`main`·`gh-pages` 같은 내용)

피클 미니앱(`mini-apps/hookpod/index.html`)을 일반 브라우저에서 단독 실행할 수 있게 정리한 배포용 페이지. 빌드·번들러 없이 정적 파일만으로 동작한다.

## v8 — 사은 님 피드백 기준 4단 대본 엔진 · 릴스 대본 추출 · 단축어 수신 (2026-12-09)

### 1) 4단 대본 엔진 전면 개편 (`index.html`)
사은 님(성취자) 라이브 피드백 4·7회차 기준을 그대로 엔진에 넣었다. 입력한 메모·링크 + 선택한 기둥(💡 유입·정보성 / 📖 신뢰·스토리 / 🎯 전환·구매)으로 아래 4단이 실제로 뽑힌다.

- **1단 · 3초 후킹 3안 (12대 심리)**: 입력·기둥에 가장 어울리는 심리 3개를 골라 `[번호·이름] + 첫 문장 + → 보는 사람 속마음` 카드로 제안. 카드를 누르면 대본 1단이 그 문장으로 바뀌고, 아래 12개 심리 칩을 누르면 그 심리 버전으로 즉시 교체된다.
  1️⃣ 군중심리 · 2️⃣ 의외성 · 3️⃣ 반응 · 4️⃣ 권위부여 · 5️⃣ 호기심 공백 · 6️⃣ 손실 회피 · 7️⃣ 타겟 호명·공감(모수 넓히기) · 8️⃣ 비밀·희소성 · 9️⃣ 결과 선공개(비포·애프터) · 🔟 비교 · 1️⃣1️⃣ 부정단어 · 1️⃣2️⃣ 과정 보여주기 — 각 심리의 규칙·예시·속마음이 코드에 내장돼 있다(`PSY12`).
- **2단 · 답 감추기 & 과정**: 결론을 먼저 다 주지 않고 "결론은 마지막에" 열린 루프 + 1·2·3 스텝/반전. 여기를 고치면 대본 `[본론]`이 같이 따라간다.
- **3단 · 촬영·몰입 디렉팅**: 주제별(릴스/돈/제품/공부/운동/회사) 소품·배경·의상 무드, 목소리 6 : BGM 4, 모바일 하단 캡션·우측 좋아요 영역을 비우는 자막 안전영역 체크.
- **4단 · 구어체 대본 + 캡션**: 책 읽는 톤(`~습니다`)을 뺀 짧은 끊어 치기 나레이션 + 캡션용 짧은 스토리 + CTA(댓글 키워드·프로필 링크). 가격·입금은 맨 뒤로.
- **빈칸(＿)**: 사실 확인이 필요한 부분은 `___`로 비워 두고 몇 곳인지 배너로 알려 준다(내 얘기로 채우면 바로 촬영).
- **셀프 5초 체크**: ① 12대 심리 들어갔나(자동 ✓) ② 답을 너무 빨리 줬나 ③ 퍼즈·중복 문장 뺐나 ④ 캡션+CTA 붙였나(자동 ✓) — 결과 카드 하단에서 눌러 점검.
- 레퍼런스 링크만 넣으면 "구조 뜯기 3문항(첫 1초 / 결론 위치 / 자막·컷)" 안내와 함께 이식용 4단을 만든다.

### 2) 인스타 릴스 대본 추출 (`extract-reels` Edge Function)
- 입력칸에 `instagram.com/reel/…` 또는 `/p/…` 링크가 들어오면 `🎬 이 릴스 대본 추출` 버튼이 나타난다.
- `POST {SUPABASE_URL}/functions/v1/extract-reels` 에 `{ url }` + `apikey` 헤더로 호출 → 캡션/음성 인식 대본을 `#extractedScriptBox`에 보여 주고 `이 대본으로 4단 만들기`로 바로 4단 생성.
- 함수가 아직 없거나(404·네트워크 오류) `OPENAI_API_KEY`가 없으면 에러 대신 "서버 함수가 아직 Supabase에 연결되지 않았어요. 설정 안내를 확인해 주세요!" 안내만 띄우고, **링크만으로 4단 대본을 만드는 길은 그대로** 동작한다.
- 함수 코드: `supabase/functions/extract-reels/index.ts` (CORS `*`, OPTIONS 처리, 릴스 페이지·embed/captioned 페이지에서 캡션·영상 주소 추출 → Whisper `whisper-1`·`language: ko` 음성 인식, 25MB 초과·차단·비공개는 사유를 JSON으로 반환).

### 3) 아이폰 공유 단축어 수신
- `https://achiever2520.github.io/hookpod/?quick_add=<텍스트 또는 링크>&source=ig` 로 들어오면 온보딩을 건너뛰고 입력칸에 넣은 뒤 4단 대본까지 바로 뽑는다. `mode=queue`를 붙이면 촬영 큐에 바로 담는다. 처리 후 주소창 파라미터는 `history.replaceState`로 정리.
- 단축어 만들기(아이폰): 단축어 앱 → 새 단축어 → ① `공유 시트에서 입력 받기`(URL·텍스트 허용) ② `URL 인코딩` ③ `텍스트`에 `https://achiever2520.github.io/hookpod/?quick_add=` + 인코딩 값 ④ `URL 열기` → 공유 시트에 "훅팟에 담기"로 뜬다.

### 4) 배포·설정 안내 — `extract-reels`
```bash
# 1) Supabase CLI 로그인·프로젝트 연결 (최초 1회)
supabase login
supabase link --project-ref bdppkxapsetbbjjpqmah

# 2) 함수 배포 (웹에서 publishable key 로 부르므로 JWT 검증 끄기)
supabase functions deploy extract-reels --no-verify-jwt

# 3) OpenAI 키를 Secret 으로 넣기 (음성 인식용, 없으면 캡션만)
supabase secrets set OPENAI_API_KEY=sk-...
```
- CLI 없이 하려면 대시보드 → Edge Functions → `Deploy a new function` → 코드 붙여넣기 → Settings에서 `Verify JWT` 끄기 → Secrets에 `OPENAI_API_KEY` 추가.
- 확인: `curl -s -X POST "https://bdppkxapsetbbjjpqmah.supabase.co/functions/v1/extract-reels" -H "apikey: sb_publishable_…" -H "Content-Type: application/json" -d '{"url":"https://www.instagram.com/reel/C9xK2mPvQ1a/"}'`
- 인스타는 서버 IP를 자주 막는다. `fetch_blocked`·`no_media`가 오면 잠시 뒤 재시도하거나 링크 기반 4단으로 넘어가면 된다.

## v5 — 토스식 Step5 · 메모/릴스 인박스 · 기둥 칩 · 피드백 덱 (2026-12-08)

### 바뀐 것
- **Step 5 솔루션 → 토스식 1장 집중 카드**: 목표 1줄 배지(`🎯 한 달 목표`) + 큰 제목 `딱 4가지만 바꾸면 돼요` + 상단 4개 칩 탭(1~4) + 한 장씩 크게 보는 카드(① `1순위 병목` 라벨 ② 굵은 한 줄 문제 ③ `훅팟의 해결책` + 실행 액션 버튼) + `1 / 4` 인디케이터·이전/다음·좌우 스와이프(모바일)·방향키(데스크톱) + 하단 고정 CTA `이 플랜으로 훅팟 시작하기`. 카드의 액션 버튼은 해당 탭(기획/촬영/피드백)으로 바로 이동.
- **기획 탭 = 메모 · 벤치마킹 인박스**: `지금 스친 생각, 여기 한 곳에 던져두세요` / `떠오른 한 줄 메모부터 벤치마킹할 릴스 링크까지, 다듬지 말고 그대로` 안내, 플레이스홀더 예시(카페 릴스 링크 / 월급 300 직장인 아이디어), `🔗 릴스 링크를 그대로 붙여넣어도, 메모만 적어도` 힌트, CTA `이 메모로 4단 대본 만들기`.
- **콘텐츠 기둥 3종 칩**: `💡 유입 · 정보성`(저장·공유) / `📖 신뢰 · 스토리`(비포애프터) / `🎯 전환 · 구매`(신청·판매). 기획 입력에서 고르면 대본 결과·촬영 큐 카드에 기둥 배지가 붙고, `profile.pillar`로 `hookpod_state`(Supabase)에 함께 저장된다. 촬영 큐 아이템에도 `pillar`가 저장된다.
- **팟 탭 → 🃏 피드백 덱 (포인트 경제)**: 4인팟 초대/대기 구조 폐기. 상단 포인트 바(`내 포인트` + `+1 남 피드백 / +5 도움됐어요 / -10 내 글 평가받기` 룰), 소개팅앱식 한 장 덱(기둥 배지 + 후킹 + 본문 요약 + 한 줄 코멘트), 원탭 평가 `🔥 후킹돼요` / `🤔 좀 아쉬워요` → 즉시 `+1P` 토스트 후 다음 카드. DB가 비었거나 로그인 전이면 실제 같은 **샘플 카드 4장**으로 연습(카드당 1회).
- **내 글 피드백 받기(-10P)**: 기획/촬영 큐의 글을 고르거나 새 훅을 적어 기둥과 함께 올린다. 10P 미만이면 "피드백 10개 더 남기거나 친구 초대(+20P)" 안내 시트.
- **받은 피드백**: 내 글 카드마다 `🔥/🤔 + 한 줄 코멘트`와 `💡 도움됐어요 · 5P`(내 5P → 리뷰어 +5P) 버튼.
- **오프라인 모임 공지 카드**: 탭 하단 `이번 주 토요일 오후 2시 · 훅팟 오프라인 팟데이` + 참여 신청(기기 저장).
- **DB**: `supabase_feedback.sql` — `feedback_posts` · `feedback_reviews` · `user_points`(+초대 코드) 테이블, RLS 정책, 포인트 함수 4개(`hookpod_ensure_points`·`hookpod_add_points`·`hookpod_send_points`·`hookpod_claim_ref`). SQL Editor에 붙여넣고 Run 한 번이면 켜진다. 테이블이 없어도 앱은 죽지 않고 샘플 카드·기기 포인트로 동작한다.
- 주간 업로드 보드는 `마이` 탭으로 이동(이번 주 7일 스트립).


## 구성

| 파일 | 역할 |
| --- | --- |
| `index.html` | 앱 전체(HTML·CSS·JS 인라인). 미니앱과 기능 동일 |
| `manifest.webmanifest` | PWA 설치 정보(이름·아이콘·테마색·standalone) |
| `sw.js` | 서비스 워커. 앱 껍데기 캐시 + 네트워크 우선 화면 로드 |
| `icon.svg`, `icon-192.png`, `icon-512.png`, `icon-maskable-512.png`, `apple-touch-icon-180.png`, `favicon-32.png` | 아이콘 |
| `make_icons.py` | 아이콘 재생성 스크립트(PIL) |
| `.nojekyll` | GitHub Pages에서 Jekyll 처리 없이 그대로 서빙 |


## v4 — 토스급 3D 일러스트·모션 리빌드 (2026-12-03)

### 바뀐 것
- **3D 일러스트 3장 직접 생성**(`assets/scene1_consumer`, `scene2_creator`, `scene3_monetize` — WebP + PNG 폴백, `images` 명령으로 제작). 어두운 방 침대의 소비자 / 링라이트·카메라 앞 창작자 / 코인·상승 그래프. 카드 안에서 케인번즈 줌 + 마우스 패럴랙스(포인터 기기).
- **모션 원칙**: `cubic-bezier(.22,1,.36,1)` 스프링 이징, 오버슈트 후 안착, `filter: blur(8px) → 0` 블러 리빌, 장면 진입마다 오버레이 애니메이션 재시작. 배경은 네이비-퍼플 앰비언트 글로우 3겹.
- **장면별 리얼 UI 오버레이**: ① 인스타 릴스 HUD(Reels 칩·좋아요 1,204·댓글·공유·`02:47` 캡션)가 떴다가 스르륵 사라짐 ② `REC ● 00:15`(초 카운트) + `4단 대본 · 15초` 글래스 시트가 HOOK/POINT/PROOF/CTA 순서로 스냅 ③ 토스·은행 푸시 스타일 입금 카드 3장(`전자책 1건 판매 +₩49,000` / `챌린지 10명 정산 +₩1,490,000` / `VOD 3건 판매 +₩87,000`)이 시간차 스프링 팝.
- **9개 수익모델**: 어두운 네모 배지 → **글래스모피즘 듀얼 마퀴**(위/아래 반대 방향, 좌우 마스크 페이드, 호버·터치 시 보라 글로우, 아이콘 타일 컬러 그라데이션).
- **병목(Step 5)**: 밋밋한 리스트 → **스택 카드**. 하나씩 스프링으로 쌓이고 마지막 카드가 강조되며, 카드를 누르면 그 카드로 강조가 이동(`aria-pressed`).
- 유지: A/B 퀴즈, 카카오/Google/이메일 로그인, 설문, 본 화면(v3 Part 2). 캐시는 `hookpod-shell-v4`(3D 이미지 3장 프리캐시).
- 접근성·성능: 비활성 장면 `visibility:hidden` + `aria-hidden`, 이미지 `preload`(webp 총 67KB), `prefers-reduced-motion`에서 오버레이 정적 노출, 가로 스크롤 없음.

### 검수(390×844, Chrome)
- 콘솔 에러 0, 이미지 3장 HTTP 200(WebP 10KB/27KB/29KB).
- 스크린샷: `downloads/hookpod_v4_toss_story.png`(입금 알림 + 3D), `downloads/hookpod_v4_toss_badges.png`(글래스 수익 카드).

## v3 — 스토리 온보딩 + 초미니멀 본 화면 (2026-12-03)

### 도입부(스토리 온보딩, 5단계)
1. **A/B 퀴즈**: `20대가 자기계발하게 된 이유` vs `20대에 <이거> 5개 안하면 무조건 후회합니다.` — 어느 쪽을 눌러도 “축하드려요! 생산자의 시야로 넘어오셨어요”로 이어지고, B처럼 정답을 비우는 것이 후킹 원리라는 1줄을 보여준다.
2. **3단 스토리 애니메이션**(커스텀 SVG + CSS 키프레임, 화면 탭/자동 전환): 침대에서 릴스 보는 소비자 → 노트북·링라이트로 창작 → 콘텐츠에서 코인·그래프가 솟는 수익. 이어 `제휴마케팅·광고·챌린지·커뮤니티·코호트제·1:1 컨설팅·UGC·VOD·전자책` 9개 배지가 둥둥 떠다니고 `한번 시작해 볼까요? →`.
3. **회원가입/로그인**(Supabase 그대로): `카카오로 계속하기`(#FEE500, 최상단) · `Google로 계속하기` · `또는 이메일로` 구분선 아래 이메일+비밀번호 탭(회원가입/로그인) · `게스트로 먼저 둘러보기`. 카카오/구글 제공자가 꺼져 있으면 리다이렉트 대신 "아직 준비 중" 안내만 띄운다.
4. **개인화 설문**: ① 한 달 목표 ② 인스타 링크(옆에 `📸 인스타 열기` — 새 탭으로 instagram.com) ③ 지금 가장 막막한 부분(8개 중복 선택 + 기타 직접입력). 저장은 `localStorage` + Supabase `user_metadata.hookpod_state`/`hookpod_profile` + `hookpod_states`.
5. **병목 → 솔루션**: 고른 항목을 1·2·3·4번 병목으로 순차 애니메이션(고른 것이 앞, 나머지는 기본 4대 병목으로 채움) → “함께하면 멀리 가고, 함께하면 포기하지 않게 됩니다” → `훅팟 입장하기`.

### 본 화면(배민·에이블리식 다이어트)
- **상단 1줄**: `🪝 훅팟` + `이번 주 n/3 🔥` 칩 + 프로필 아이콘. 요일 7칸·사용법·인증 버튼은 헤더에서 제거.
- **안내 박스 4종 삭제**: 1분 실행 가이드(보라), ‘지금 이 탭에서 할 일’(점선), 카드 안 ‘이럴 때 써요’, ‘이 기기에만 저장 중’ 노란 배너. 게스트 저장/인증 시에만 하단 시트로 로그인 유도(하루 1회, 1.5초 뒤).
- **하단 고정 4탭**: `⚡ 기획` · `🎬 촬영(N)` · `🔥 팟` · `👤 마이`.
  - 기획: 큰 제목 `어떤 릴스를 찍을까요?` + 큰 입력창 + 예시 칩 2개 + `4단 대본 만들기` 하나. 결과는 같은 화면 아래에 4단 카드로 펼쳐지고 `촬영 큐에 담기`/`복사`.
  - 팟: 월~일 주간 보드 + `+ 오늘 업로드 인증` + 4인 팟 목록 + 팟 피드(피드백/👍).
  - 마이: 목표·인스타 링크·계정/동기화·`🪝 스토리 다시 보기`(퀴즈부터 초기화), 기록·Pro는 접어 둠.
- `sw.js` 캐시 `hookpod-shell-v3`.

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
- 이메일 로그인/가입: 켜짐, `mailer_autoconfirm: true` → 가입 즉시 로그인(메일 인증 없음).
- **Google 제공자: 꺼짐**, **카카오 제공자: 꺼짐** → 버튼을 누르면 "아직 준비 중" 안내만 표시(깨진 리다이렉트 없음). 켜는 곳: Supabase → Authentication → Providers → Google / Kakao.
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
