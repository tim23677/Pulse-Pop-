-- Display names and server-recorded purchases. Apply after 0002_score_verification.sql.

-- ---- display names ---------------------------------------------------------------------------------------
-- 2 to 20 letters, digits, spaces, dots, underscores or hyphens, no leading or trailing space.
-- NOT VALID: rows written before this migration are left alone, every later write is checked.
-- This is a format check. It is not moderation: a publisher needs a way to rename or remove offensive names.
alter table public.profiles add constraint profiles_display_name_format
  check (display_name ~ '^[[:alnum:]_.-][[:alnum:] _.-]{0,18}[[:alnum:]_.-]$') not valid;

create function public.set_display_name(new_name text)
returns text language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then raise exception 'not_authenticated'; end if;
  begin
    insert into public.profiles (id, display_name) values (uid, new_name)
      on conflict (id) do update set display_name = excluded.display_name;
  exception when check_violation then
    raise exception 'invalid_name';
  end;
  return new_name;
end $$;
revoke all on function public.set_display_name(text) from public, anon;
grant execute on function public.set_display_name(text) to authenticated;

-- ---- purchases -------------------------------------------------------------------------------------------
-- Written only by the verify-purchase function after the store confirmed the receipt.
-- One store transaction can belong to one account only.

create table public.purchases (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  store text not null check (store in ('google', 'apple')),
  transaction_id text not null check (char_length(transaction_id) between 1 and 200),
  product_id text not null check (product_id in ('remove_ads', 'season_pass')),
  created_at timestamptz not null default now(),
  unique (store, transaction_id)
);
create index purchases_user_idx on public.purchases (user_id);
alter table public.purchases enable row level security;
revoke all on public.purchases from anon, authenticated;
grant select on public.purchases to authenticated;
create policy "own purchases read" on public.purchases for select to authenticated using (auth.uid() = user_id);

-- Returns {status}: recorded | already_owned | used_by_other
create function public.record_purchase(p_user uuid, p_store text, p_transaction text, p_product text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  owner uuid;
begin
  if p_user is null then raise exception 'not_authenticated'; end if;
  insert into public.purchases (user_id, store, transaction_id, product_id)
    values (p_user, p_store, p_transaction, p_product)
    on conflict (store, transaction_id) do nothing;
  if found then return jsonb_build_object('status', 'recorded'); end if;
  select user_id into owner from public.purchases where store = p_store and transaction_id = p_transaction;
  return jsonb_build_object('status', case when owner = p_user then 'already_owned' else 'used_by_other' end);
end $$;
revoke all on function public.record_purchase(uuid, text, text, text) from public, anon, authenticated;
