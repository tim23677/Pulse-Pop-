-- Unique default names, a word filter and reports for display names. Apply after 0004_ranked_seeds.sql.
-- The filter is a first barrier with a short list. The publisher extends public.blocked_name_parts and reviews
-- public.name_reports in the dashboard; nothing is hidden automatically, so reports cannot be used against
-- other players.

alter table public.profiles add column public_id uuid not null default gen_random_uuid();
create unique index profiles_public_id_key on public.profiles (public_id);

-- Matched against the name with everything but letters and digits removed.
create table public.blocked_name_parts (part text primary key check (part = lower(part) and char_length(part) >= 3));
alter table public.blocked_name_parts enable row level security;
revoke all on public.blocked_name_parts from anon, authenticated;
insert into public.blocked_name_parts (part) values
  ('fuck'), ('shit'), ('cunt'), ('bitch'), ('nigger'), ('faggot'), ('rapist'), ('hitler'),
  ('arschloch'), ('fotze'), ('hurensohn'), ('wichser'), ('schlampe'), ('heilhitler');

create function public.check_display_name()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  plain text := regexp_replace(lower(new.display_name), '[^[:alnum:]]', '', 'g');
  own text := 'Player-' || left(replace(new.public_id::text, '-', ''), 6);
begin
  if new.display_name = 'Player' then
    new.display_name := own;
  elsif new.display_name ~* '^player-[0-9a-f]{6}$' and new.display_name <> own then
    raise check_violation using message = 'reserved_name';
  elsif exists (select 1 from public.blocked_name_parts b where position(b.part in plain) > 0) then
    raise check_violation using message = 'blocked_name';
  end if;
  return new;
end $$;
create trigger profiles_check_name before insert or update of display_name on public.profiles
  for each row execute function public.check_display_name();

update public.profiles set display_name = 'Player' where display_name = 'Player';

-- Players change their name only; the public id stays.
revoke update on public.profiles from authenticated;
grant update (display_name) on public.profiles to authenticated;

create or replace view public.leaderboard as
  select s.board, s.period_key, p.display_name, s.score, s.pulses, s.created_at, s.mode, p.public_id as player
  from public.scores s join public.profiles p on p.id = s.user_id
  where s.verified;

create table public.name_reports (
  id bigint generated always as identity primary key,
  reporter uuid not null references auth.users on delete cascade,
  target uuid not null references public.profiles on delete cascade,
  reported_name text not null,
  created_at timestamptz not null default now(),
  unique (reporter, target)
);
alter table public.name_reports enable row level security;
revoke all on public.name_reports from anon, authenticated;

create function public.report_player(p_public_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  found_id uuid;
  found_name text;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  select id, display_name into found_id, found_name from public.profiles where public_id = p_public_id;
  if found_id is null then raise exception 'unknown_player'; end if;
  perform pg_advisory_xact_lock(hashtextextended(uid::text, 4));
  if (select count(*) from public.name_reports where reporter = uid and created_at > now() - interval '1 day') >= 10 then
    raise exception 'rate_limited';
  end if;
  insert into public.name_reports (reporter, target, reported_name) values (uid, found_id, found_name)
    on conflict (reporter, target) do nothing;
end $$;
revoke all on function public.report_player(uuid) from public, anon;
grant execute on function public.report_player(uuid) to authenticated;
