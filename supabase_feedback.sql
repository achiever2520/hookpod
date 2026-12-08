-- ════════════════════════════════════════════════════════════════════
--  HOOKPOD · 훅팟 — 피드백 덱 DB 세팅 SQL
--  Supabase 대시보드 → SQL Editor → 아래 전체를 붙여넣고 [Run] 한 번만 누르면 끝.
--  (다시 실행해도 안전합니다: create ... if not exists / create or replace)
--
--  포인트 규칙
--    · 남의 글에 피드백 1개 남기기  → +1P   (feedback_reviews insert)
--    · 내가 받은 피드백에 '도움됐어요' → -5P → 상대에게 +5P   (hookpod_send_points)
--    · 내 글 피드백 요청 올리기      → -10P  (feedback_posts insert)
--    · 친구 초대 성사               → +20P  (hookpod_claim_ref)
--    · 가입 첫 포인트               → 20P   (hookpod_ensure_points)
--
--  만드는 것
--    1) feedback_posts  : 내 피드백 요청 글 (훅·본문·기둥)
--    2) feedback_reviews: 받은 평가 (🔥 후킹돼요 / 🤔 좀 아쉬워요 + 한 줄 코멘트)
--    3) user_points     : 포인트 잔액 · 초대 코드
--    4) RLS 정책 + 포인트 함수 4개
-- ════════════════════════════════════════════════════════════════════

create extension if not exists pgcrypto;

-- ───────────────────────── 1. 테이블 ─────────────────────────

-- 내가 올린 피드백 요청 글
create table if not exists public.feedback_posts (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  author_name text not null default '크리에이터',
  pillar      text not null default 'inflow' check (pillar in ('inflow', 'trust', 'convert')),
  hook        text not null,                      -- 후킹 한 줄 (덱 카드 제목)
  body        text,                               -- 본문 요약 (타겟/문제/약속)
  status      text not null default 'open' check (status in ('open', 'closed')),
  created_at  timestamptz not null default now()
);

-- 다른 크리에이터가 남긴 평가
create table if not exists public.feedback_reviews (
  id            uuid primary key default gen_random_uuid(),
  post_id       uuid not null references public.feedback_posts(id) on delete cascade,
  reviewer_id   uuid not null references auth.users(id) on delete cascade,
  reviewer_name text not null default '크리에이터',
  verdict       text not null check (verdict in ('hook', 'meh')),   -- 🔥 후킹돼요 / 🤔 좀 아쉬워요
  comment       text,
  helpful       boolean not null default false,   -- 글쓴이가 '도움됐어요' 누르면 true
  created_at    timestamptz not null default now(),
  unique (post_id, reviewer_id)                   -- 한 글엔 한 번만
);

-- 포인트 잔액 + 내 초대 코드
create table if not exists public.user_points (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  balance     int not null default 20,
  ref_code    text unique,
  referred_by uuid references auth.users(id) on delete set null,
  updated_at  timestamptz not null default now()
);

create index if not exists feedback_posts_open_idx    on public.feedback_posts (status, created_at desc);
create index if not exists feedback_posts_user_idx    on public.feedback_posts (user_id, created_at desc);
create index if not exists feedback_reviews_post_idx  on public.feedback_reviews (post_id);
create index if not exists feedback_reviews_user_idx  on public.feedback_reviews (reviewer_id);

-- ─────────────────── 2. RLS 켜기 ───────────────────

alter table public.feedback_posts   enable row level security;
alter table public.feedback_reviews enable row level security;
alter table public.user_points      enable row level security;

-- ─────────────────── 3. 정책 ───────────────────

-- feedback_posts : 열린 글은 로그인 유저 모두 조회, 내 글은 닫혀도 조회. 쓰기·수정은 내 것만
drop policy if exists feedback_posts_select on public.feedback_posts;
create policy feedback_posts_select on public.feedback_posts
  for select to authenticated
  using (status = 'open' or user_id = auth.uid());

drop policy if exists feedback_posts_insert on public.feedback_posts;
create policy feedback_posts_insert on public.feedback_posts
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists feedback_posts_update on public.feedback_posts;
create policy feedback_posts_update on public.feedback_posts
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists feedback_posts_delete on public.feedback_posts;
create policy feedback_posts_delete on public.feedback_posts
  for delete to authenticated
  using (user_id = auth.uid());

-- feedback_reviews : 내가 쓴 리뷰 + 내 글에 달린 리뷰만 조회
drop policy if exists feedback_reviews_select on public.feedback_reviews;
create policy feedback_reviews_select on public.feedback_reviews
  for select to authenticated
  using (
    reviewer_id = auth.uid()
    or exists (select 1 from public.feedback_posts p where p.id = post_id and p.user_id = auth.uid())
  );

-- 남의 글에만 리뷰를 쓸 수 있고, 내 이름으로만 쓴다
drop policy if exists feedback_reviews_insert on public.feedback_reviews;
create policy feedback_reviews_insert on public.feedback_reviews
  for insert to authenticated
  with check (
    reviewer_id = auth.uid()
    and exists (select 1 from public.feedback_posts p where p.id = post_id and p.user_id <> auth.uid())
  );

-- '도움됐어요'는 글쓴이가, 코멘트 수정은 리뷰어가
drop policy if exists feedback_reviews_update on public.feedback_reviews;
create policy feedback_reviews_update on public.feedback_reviews
  for update to authenticated
  using (
    reviewer_id = auth.uid()
    or exists (select 1 from public.feedback_posts p where p.id = post_id and p.user_id = auth.uid())
  )
  with check (
    reviewer_id = auth.uid()
    or exists (select 1 from public.feedback_posts p where p.id = post_id and p.user_id = auth.uid())
  );

drop policy if exists feedback_reviews_delete on public.feedback_reviews;
create policy feedback_reviews_delete on public.feedback_reviews
  for delete to authenticated
  using (reviewer_id = auth.uid());

-- user_points : 내 잔액 '조회'만 허용.
-- 잔액 쓰기는 아래 security definer 함수만 한다 (클라이언트가 직접 잔액을 바꾸지 못하게).
drop policy if exists user_points_select on public.user_points;
create policy user_points_select on public.user_points
  for select to authenticated
  using (user_id = auth.uid());

drop policy if exists user_points_insert on public.user_points;
drop policy if exists user_points_update on public.user_points;

-- ─────────────────── 4. 포인트 함수 ───────────────────

-- 내 포인트 줄 보장 + 초대 코드 발급 (없으면 20P로 시작)
create or replace function public.hookpod_ensure_points()
returns public.user_points
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.user_points;
  v_try int := 0;
begin
  if auth.uid() is null then
    raise exception '로그인이 필요해요.';
  end if;

  select * into v_row from public.user_points where user_id = auth.uid();
  if v_row.user_id is not null then
    return v_row;
  end if;

  loop
    v_try := v_try + 1;
    begin
      insert into public.user_points (user_id, balance, ref_code)
      values (auth.uid(), 20, upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6)))
      returning * into v_row;
      exit;
    exception when unique_violation then
      if v_try >= 8 then raise; end if;
    end;
  end loop;

  return v_row;
end;
$$;

-- 포인트 더하기/빼기 → 새 잔액 반환 (잔액보다 많이 빼려 하면 예외)
create or replace function public.hookpod_add_points(p_delta int)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_balance int;
begin
  if auth.uid() is null then
    raise exception '로그인이 필요해요.';
  end if;
  -- 허용된 액션 금액만 (+1 리뷰 / -10 요청 / +5·-5 도움됐어요 / 0 재조회 / +20 초대)
  if p_delta is null or p_delta not in (0, 1, -10, 5, -5, 20) then
    raise exception '허용되지 않은 포인트 요청이에요.';
  end if;

  perform public.hookpod_ensure_points();

  update public.user_points
     set balance = balance + p_delta,
         updated_at = now()
   where user_id = auth.uid()
     and balance + p_delta >= 0
  returning balance into v_balance;

  if v_balance is null then
    raise exception '포인트가 부족해요.';
  end if;

  return v_balance;
end;
$$;

-- 도움됐어요: 내가 p_amount 만큼 빼서 상대에게 보내기 → 내 새 잔액 반환
create or replace function public.hookpod_send_points(p_to uuid, p_amount int)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_balance int;
begin
  if auth.uid() is null then
    raise exception '로그인이 필요해요.';
  end if;
  if p_to = auth.uid() then
    raise exception '내 자신에게는 보낼 수 없어요.';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception '보낼 포인트가 올바르지 않아요.';
  end if;

  perform public.hookpod_ensure_points();

  update public.user_points
     set balance = balance - p_amount, updated_at = now()
   where user_id = auth.uid() and balance >= p_amount
  returning balance into v_balance;

  if v_balance is null then
    raise exception '포인트가 부족해요.';
  end if;

  insert into public.user_points (user_id, balance)
  values (p_to, p_amount)
  on conflict (user_id) do update
    set balance = public.user_points.balance + excluded.balance,
        updated_at = now();

  return v_balance;
end;
$$;

-- 친구 초대 코드 사용: 나 +20P, 초대한 사람 +20P (한 번만)
create or replace function public.hookpod_claim_ref(p_code text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner uuid;
  v_mine  public.user_points;
begin
  if auth.uid() is null then
    raise exception '로그인이 필요해요.';
  end if;

  perform public.hookpod_ensure_points();
  select * into v_mine from public.user_points where user_id = auth.uid();

  if v_mine.referred_by is not null then
    return 'already';
  end if;

  select user_id into v_owner
    from public.user_points
   where upper(ref_code) = upper(btrim(coalesce(p_code, '')))
   limit 1;

  if v_owner is null then
    return 'invalid';
  end if;
  if v_owner = auth.uid() then
    return 'self';
  end if;

  update public.user_points
     set referred_by = v_owner, balance = balance + 20, updated_at = now()
   where user_id = auth.uid();

  update public.user_points
     set balance = balance + 20, updated_at = now()
   where user_id = v_owner;

  return 'ok';
end;
$$;

grant execute on function public.hookpod_ensure_points()      to authenticated;
grant execute on function public.hookpod_add_points(int)      to authenticated;
grant execute on function public.hookpod_send_points(uuid, int) to authenticated;
grant execute on function public.hookpod_claim_ref(text)      to authenticated;

-- ─────────────────── 5. 기기 간 동기화 표 (hookpod_states) ───────────────────
-- 훅팟의 기록(큐·설문·피드백·포인트)을 기기끼리 맞추는 표.
-- 앱은 이 표를 먼저 쓰고, 막히면 계정 메타데이터로 자동 우회한다.
create table if not exists public.hookpod_states (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  state      jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.hookpod_states enable row level security;

-- 내 줄만 읽고 쓰기 (앱이 로그인한 사용자로 직접 upsert 한다)
drop policy if exists hookpod_states_all on public.hookpod_states;
create policy hookpod_states_all on public.hookpod_states
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant select, insert, update on public.hookpod_states to authenticated;

-- ─────────────────── 6. 확인 ───────────────────
-- 아래 표 4개가 보이면 성공이에요.
select table_name
  from information_schema.tables
 where table_schema = 'public'
   and table_name in ('feedback_posts', 'feedback_reviews', 'user_points', 'hookpod_states')
 order by table_name;
