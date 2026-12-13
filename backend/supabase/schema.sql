-- Pulse Pop optional online backend (Supabase / Postgres). NOT deployed, NOT used by the game client yet.
-- The game is fully playable offline; this schema only documents the planned online layer.

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text check (char_length(display_name) between 2 and 20),
  created_at timestamptz not null default now()
);

create table public.daily_scores (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles on delete cascade,
  day integer not null,                      -- days since 1970-01-01 (UTC), set by the server
  score integer not null check (score >= 0),
  pulses integer not null check (pulses between 1 and 500),
  tap_log text not null,                     -- compact list of tapped cells, replayed by the server
  created_at timestamptz not null default now(),
  unique (user_id, day)                      -- blocks double submission
);

create table public.saves (
  user_id uuid primary key references public.profiles on delete cascade,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.daily_scores enable row level security;
alter table public.saves enable row level security;

create policy "own profile" on public.profiles for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "own save" on public.saves for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "read scores" on public.daily_scores for select using (true);
-- No insert policy for clients: scores are written only by an Edge Function using the service role,
-- after it has replayed tap_log with the same deterministic rules (scripts/gameplay/pulse_game.gd).
