-- Restore after a reinstall with a guest account. Apply after 0005_name_moderation.sql.
-- A guest gets a new account after reinstalling, while the store still returns the old receipt. Only the store
-- account that bought the item can obtain that receipt, so a verified one may move the purchase, as long as the
-- previous owner is a guest. Accounts with a linked e-mail are recovered by e-mail instead. Three moves per
-- transaction and 30 days, so that a passed-around receipt cannot serve many players.

create table public.purchase_transfers (
  id bigint generated always as identity primary key,
  purchase_id bigint not null references public.purchases on delete cascade,
  at timestamptz not null default now()
);
create index purchase_transfers_idx on public.purchase_transfers (purchase_id, at);
alter table public.purchase_transfers enable row level security;
revoke all on public.purchase_transfers from anon, authenticated;

-- Returns {status}: recorded | already_owned | transferred | used_by_other
create or replace function public.record_purchase(p_user uuid, p_store text, p_transaction text, p_product text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  owner uuid;
  purchase bigint;
begin
  if p_user is null then raise exception 'not_authenticated'; end if;
  insert into public.purchases (user_id, store, transaction_id, product_id)
    values (p_user, p_store, p_transaction, p_product)
    on conflict (store, transaction_id) do nothing;
  if found then return jsonb_build_object('status', 'recorded'); end if;
  select id, user_id into purchase, owner from public.purchases
    where store = p_store and transaction_id = p_transaction for update;
  if owner = p_user then return jsonb_build_object('status', 'already_owned'); end if;
  if not coalesce((select is_anonymous from auth.users where id = owner), false)
     or (select count(*) from public.purchase_transfers
         where purchase_id = purchase and at > now() - interval '30 days') >= 3 then
    return jsonb_build_object('status', 'used_by_other');
  end if;
  update public.purchases set user_id = p_user where id = purchase;
  insert into public.purchase_transfers (purchase_id) values (purchase);
  return jsonb_build_object('status', 'transferred');
end $$;
revoke all on function public.record_purchase(uuid, text, text, text) from public, anon, authenticated;
