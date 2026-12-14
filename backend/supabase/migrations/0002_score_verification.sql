-- Server-side score verification for the submit-score Edge Function. Apply after 0001_init.sql.
-- Scores are written only through record_verified_score(), which only the server-side key may execute.
-- Projects that no longer grant privileges to the server role by default need the two extra grants listed in
-- docs/BACKEND_SETUP.md.

-- ---- scores: one row per player, board, period and mode --------------------------------------------------

alter table public.scores add column mode text not null default 'classic'
  check (mode in ('classic', 'daily', 'time_attack', 'endless', 'survival'));
alter table public.scores alter column mode drop default;
alter table public.scores add column rules_version integer not null default 2;
alter table public.scores alter column rules_version drop default;

alter table public.scores drop constraint scores_user_id_board_period_key_key;
alter table public.scores add constraint scores_user_board_period_mode_key unique (user_id, board, period_key, mode);
-- One run is written to both the weekly and the season board, so its nonce repeats across boards.
-- Replay protection across runs is in score_submissions below.
alter table public.scores drop constraint scores_run_nonce_key;
alter table public.scores add constraint scores_run_nonce_board_key unique (run_nonce, board);
alter table public.scores drop constraint scores_pulses_check;
alter table public.scores add constraint scores_pulses_check check (pulses between 1 and 2000);

drop index public.scores_board_idx;
create index scores_board_idx on public.scores (board, period_key, mode, score desc) where verified;

-- 0001 let everyone read verified rows of the table itself, which includes user ids and tap logs.
-- Public reading goes through the leaderboard view; a player may read their own rows.
drop policy "verified scores are public" on public.scores;
create policy "own scores read" on public.scores for select to authenticated using (auth.uid() = user_id);

create or replace view public.leaderboard as
  select s.board, s.period_key, p.display_name, s.score, s.pulses, s.created_at, s.mode
  from public.scores s join public.profiles p on p.id = s.user_id
  where s.verified;

-- ---- explicit privileges ---------------------------------------------------------------------------------
-- Newer projects grant nothing by default, older ones grant everything. State what clients may do, both ways.

revoke all on public.scores, public.saves, public.profiles, public.leaderboard from anon, authenticated;
grant select on public.leaderboard to anon, authenticated;
grant select on public.scores, public.saves to authenticated;
-- No delete: deleting the profile row would cascade to the scores and allow a board to be re-submitted.
grant select, insert, update on public.profiles to authenticated;

-- ---- submission ledger and rate limit --------------------------------------------------------------------
-- Both reference auth.users (not profiles) so that nothing a client can delete resets them.
-- RLS is on with no policy and no client grant: only the functions below touch them.

create table public.score_submissions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  run_nonce uuid not null unique,
  run_hash text not null unique check (char_length(run_hash) = 64),  -- mode, seed and effective taps
  mode text not null,
  run_day integer not null,
  score integer not null check (score >= 0),
  created_at timestamptz not null default now()
);
create index score_submissions_user_idx on public.score_submissions (user_id);

create table public.score_attempts (
  user_id uuid not null references auth.users on delete cascade,
  at timestamptz not null default now()
);
create index score_attempts_user_idx on public.score_attempts (user_id, at);

alter table public.score_submissions enable row level security;
alter table public.score_attempts enable row level security;
revoke all on public.score_submissions, public.score_attempts from anon, authenticated;

-- Counts an attempt and returns {allowed, server_epoch}. Limits: 6 per minute and 100 per day per player.
create function public.register_score_attempt(p_user uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  last_minute integer;
  last_day integer;
  epoch bigint := floor(extract(epoch from now()))::bigint;
begin
  if p_user is null then raise exception 'not_authenticated'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_user::text, 1));
  delete from public.score_attempts where user_id = p_user and at <= now() - interval '1 day';
  select count(*) filter (where at > now() - interval '1 minute'), count(*)
    into last_minute, last_day from public.score_attempts where user_id = p_user;
  if last_minute >= 6 or last_day >= 100 then
    return jsonb_build_object('allowed', false, 'server_epoch', epoch);
  end if;
  insert into public.score_attempts (user_id) values (p_user);
  return jsonb_build_object('allowed', true, 'server_epoch', epoch);
end $$;

-- Stores a run the Edge Function has already re-played. Returns {status}:
--   recorded | not_improved | already_submitted | duplicate_run | wrong_day
-- Daily: the first accepted run of a day counts. Weekly and season: the best run per mode counts.
-- Period keys follow Progression in the game: week and 56-day season counted from day 20454 (2026-01-01).
create function public.record_verified_score(
  p_user uuid, p_run_nonce uuid, p_run_hash text, p_mode text, p_day integer,
  p_score integer, p_pulses integer, p_tap_log jsonb, p_rules_version integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  epoch bigint := floor(extract(epoch from now()))::bigint;
  today integer := (floor(extract(epoch from now()))::bigint / 86400)::integer;
  -- Time Attack ends by a clock a tap log cannot prove, so it never reaches a public board.
  is_verified boolean := p_mode <> 'time_attack';
  changed integer := 0;
  n integer;
  target record;
begin
  if p_user is null then raise exception 'not_authenticated'; end if;
  if jsonb_typeof(p_tap_log) <> 'array' or jsonb_array_length(p_tap_log) > 2000 then
    raise exception 'bad_tap_log';
  end if;
  -- The Edge Function has checked the day against the same clock; a request may straddle the grace period.
  if p_mode = 'daily' then
    if p_day <> today and not (p_day = today - 1 and epoch % 86400 < 1860) then
      return jsonb_build_object('status', 'wrong_day');
    end if;
  elsif p_day not in (today, today - 1) then
    return jsonb_build_object('status', 'wrong_day');
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_user::text, 2));
  if p_mode = 'daily' and exists (
    select 1 from public.scores
    where user_id = p_user and board = 'daily' and period_key = p_day::text and mode = 'daily') then
    return jsonb_build_object('status', 'already_submitted');
  end if;

  begin
    insert into public.score_submissions (user_id, run_nonce, run_hash, mode, run_day, score)
      values (p_user, p_run_nonce, p_run_hash, p_mode, p_day, p_score);
  exception when unique_violation then
    return jsonb_build_object('status', 'duplicate_run');
  end;

  insert into public.profiles (id) values (p_user) on conflict do nothing;

  for target in
    select * from (values ('daily', p_day::text)) d(board, period_key) where p_mode = 'daily'
    union all
    select * from (values ('weekly', ((p_day - 20454) / 7)::text), ('season', 's' || ((p_day - 20454) / 56)::text)) w
      where p_mode <> 'daily'
  loop
    insert into public.scores as s
      (user_id, board, period_key, mode, score, pulses, tap_log, run_nonce, rules_version, verified)
    values
      (p_user, target.board, target.period_key, p_mode, p_score, p_pulses, p_tap_log, p_run_nonce, p_rules_version,
       is_verified)
    on conflict (user_id, board, period_key, mode) do update
      set score = excluded.score, pulses = excluded.pulses, tap_log = excluded.tap_log,
          run_nonce = excluded.run_nonce, rules_version = excluded.rules_version,
          verified = excluded.verified, created_at = now()
      where excluded.score > s.score;
    get diagnostics n = row_count;
    changed := changed + n;
  end loop;

  return jsonb_build_object('status', case when changed > 0 then 'recorded' else 'not_improved' end);
end $$;

revoke all on function public.register_score_attempt(uuid) from public, anon, authenticated;
revoke all on function public.record_verified_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer)
  from public, anon, authenticated;
