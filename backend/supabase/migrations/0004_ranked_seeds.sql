-- Seeds for ranked rounds come from the server and work once. Apply after 0003_names_and_purchases.sql.
-- The Daily board is not affected: its seed follows from the day.
-- Limit of this measure: the rules are public, so a player can still search good moves offline for a seed they
-- have been given. What it takes away is picking the seed, and the number of seeds to pick from is rate limited.

create table public.ranked_seeds (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  mode text not null check (mode in ('classic', 'time_attack', 'endless', 'survival')),
  seed integer not null check (seed between 0 and 2147483646),
  issued_at timestamptz not null default now(),
  used_at timestamptz
);
create index ranked_seeds_user_idx on public.ranked_seeds (user_id, mode, issued_at);
alter table public.ranked_seeds enable row level security;
revoke all on public.ranked_seeds from anon, authenticated;

-- Returns {seed} or {error: 'rate_limited'}. Two seeds per mode stay open: the one the running round was built
-- with and the one the game has fetched for the next round.
create function public.issue_ranked_seed(p_mode text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  fresh integer;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  if p_mode is null or p_mode not in ('classic', 'time_attack', 'endless', 'survival') then
    raise exception 'mode_not_ranked';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(uid::text, 3));
  delete from public.ranked_seeds where user_id = uid and issued_at <= now() - interval '1 day';
  if (select count(*) from public.ranked_seeds
      where user_id = uid and issued_at > now() - interval '1 hour') >= 30 then
    return jsonb_build_object('error', 'rate_limited');
  end if;
  -- Kept rows count for the rate limit, so superseded seeds are closed, not deleted.
  update public.ranked_seeds set used_at = now() where id in (
    select id from public.ranked_seeds where user_id = uid and mode = p_mode and used_at is null
    order by id desc offset 1);
  fresh := (('x' || substr(md5(gen_random_uuid()::text), 1, 8))::bit(32)::bigint % 2147483647)::integer;
  insert into public.ranked_seeds (user_id, mode, seed) values (uid, p_mode, fresh);
  return jsonb_build_object('seed', fresh);
end $$;
revoke all on function public.issue_ranked_seed(text) from public, anon;
grant execute on function public.issue_ranked_seed(text) to authenticated;

-- record_verified_score() plus the seed check, in one transaction. p_seed is null for Daily.
create function public.record_ranked_score(
  p_user uuid, p_run_nonce uuid, p_run_hash text, p_mode text, p_day integer,
  p_score integer, p_pulses integer, p_tap_log jsonb, p_rules_version integer, p_seed integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  seed_id bigint;
begin
  if p_user is null then raise exception 'not_authenticated'; end if;
  if p_mode <> 'daily' then
    perform pg_advisory_xact_lock(hashtextextended(p_user::text, 3));
    select id into seed_id from public.ranked_seeds
      where user_id = p_user and mode = p_mode and seed = p_seed and used_at is null
        and issued_at > now() - interval '1 day'
      limit 1;
    if seed_id is null then
      if exists (select 1 from public.score_submissions where user_id = p_user and run_nonce = p_run_nonce) then
        return jsonb_build_object('status', 'duplicate_run');
      end if;
      return jsonb_build_object('status', 'unknown_seed');
    end if;
    update public.ranked_seeds set used_at = now() where id = seed_id;
  end if;
  return public.record_verified_score(
    p_user, p_run_nonce, p_run_hash, p_mode, p_day, p_score, p_pulses, p_tap_log, p_rules_version);
end $$;
revoke all on function public.record_ranked_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer, integer)
  from public, anon, authenticated;
