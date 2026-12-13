-- Pulse Pop optional online layer (Supabase / Postgres). Not deployed from this repository.
-- Apply with the Supabase CLI (`supabase db push`) or paste into the SQL editor of YOUR project.
-- The game is fully playable without any of this.

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text not null default 'Player' check (char_length(display_name) between 2 and 20),
  created_at timestamptz not null default now()
);

-- Cloud save. `revision` is increased by the server on every accepted write and used for conflict detection.
create table public.saves (
  user_id uuid primary key references public.profiles on delete cascade,
  revision bigint not null default 0,
  format_version integer not null,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

-- Leaderboard rows. Clients cannot insert here. Rows are written only by a trusted server component
-- (service role, held in server-side secrets, never in the game) after it re-played `tap_log` with the game's rules.
create table public.scores (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles on delete cascade,
  board text not null check (board in ('daily', 'weekly', 'season')),
  period_key text not null,                         -- e.g. daily: '20600', weekly: '2943', season: 's1'
  score integer not null check (score >= 0),
  pulses integer not null check (pulses between 1 and 500),
  tap_log jsonb not null,
  run_nonce uuid not null unique,                   -- replay protection: one run can be submitted once
  verified boolean not null default false,
  created_at timestamptz not null default now(),
  unique (user_id, board, period_key)
);
create index scores_board_idx on public.scores (board, period_key, score desc) where verified;

alter table public.profiles enable row level security;
alter table public.saves enable row level security;
alter table public.scores enable row level security;

create policy "own profile" on public.profiles for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "own save read" on public.saves for select using (auth.uid() = user_id);
-- No insert/update policy on saves: writes go through save_cloud() below.
create policy "verified scores are public" on public.scores for select using (verified);
-- No insert/update/delete policy on scores for clients.

-- Public leaderboard view: no tap logs, no user ids.
create view public.leaderboard as
  select s.board, s.period_key, p.display_name, s.score, s.pulses, s.created_at
  from public.scores s join public.profiles p on p.id = s.user_id
  where s.verified;
grant select on public.leaderboard to anon, authenticated;

-- Compare-and-set save. Returns the new revision, or raises 'revision_conflict' if the caller's revision is stale.
create function public.save_cloud(expected_revision bigint, version integer, data jsonb)
returns bigint language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  current_rev bigint;
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  if octet_length(data::text) > 200000 then raise exception 'payload_too_large'; end if;
  insert into public.profiles (id) values (uid) on conflict do nothing;
  select revision into current_rev from public.saves where user_id = uid for update;
  if current_rev is null then
    if expected_revision <> 0 then raise exception 'revision_conflict'; end if;
    insert into public.saves (user_id, revision, format_version, payload) values (uid, 1, version, data);
    return 1;
  end if;
  if current_rev <> expected_revision then raise exception 'revision_conflict'; end if;
  update public.saves set revision = current_rev + 1, format_version = version, payload = data, updated_at = now()
    where user_id = uid;
  return current_rev + 1;
end $$;
revoke all on function public.save_cloud(bigint, integer, jsonb) from public, anon;
grant execute on function public.save_cloud(bigint, integer, jsonb) to authenticated;

-- Account deletion requested by the user (also required by store policies when accounts exist).
create function public.delete_my_account() returns void language plpgsql security definer set search_path = public, auth as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated'; end if;
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
