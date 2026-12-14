-- Anonymous script error reports, written only by the crash-report function. Apply after 0006_purchase_transfer.sql.
-- No player id, no address. Rows expire after 90 days; a ceiling per hour and in total limits abuse.

create table public.crash_reports (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  app_version text not null check (char_length(app_version) <= 40),
  platform text not null check (char_length(platform) <= 40),
  file text not null check (char_length(file) <= 200),
  line integer not null check (line between 0 and 1000000),
  function_name text not null check (char_length(function_name) <= 80),
  message text not null check (char_length(message) <= 200),
  occurrences integer not null check (occurrences between 1 and 1000000)
);
create index crash_reports_created_at_idx on public.crash_reports (created_at);
alter table public.crash_reports enable row level security;
revoke all on public.crash_reports from anon, authenticated;

create function public.record_crash_reports(p_version text, p_platform text, p_reports jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if jsonb_typeof(p_reports) is distinct from 'array' or jsonb_array_length(p_reports) not between 1 and 20 then
    raise exception 'invalid_reports';
  end if;
  delete from public.crash_reports where created_at < now() - interval '90 days';
  if (select count(*) from public.crash_reports where created_at > now() - interval '1 hour') >= 500
     or (select count(*) from public.crash_reports) >= 20000 then
    return jsonb_build_object('status', 'full');
  end if;
  insert into public.crash_reports (app_version, platform, file, line, function_name, message, occurrences)
    select p_version, p_platform, r.file, r.line, r.function, r.message, r.count
    from jsonb_to_recordset(p_reports) as r(file text, line integer, function text, message text, count integer);
  return jsonb_build_object('status', 'recorded');
end $$;
revoke all on function public.record_crash_reports(text, text, jsonb) from public, anon, authenticated;
