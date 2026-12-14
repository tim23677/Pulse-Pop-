\set ON_ERROR_STOP on
\set A '''aaaaaaaa-0000-0000-0000-000000000001'''
\set B '''bbbbbbbb-0000-0000-0000-000000000002'''
create schema test;
create function test.ok(cond boolean, label text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'FAIL: %', label; end if;
  raise notice 'ok: %', label;
end $$;
create function test.denied(statement text) returns boolean language plpgsql as $$
begin
  execute statement;
  return false;
exception when insufficient_privilege then
  return true;
end $$;
create function test.invalid(statement text) returns boolean language plpgsql as $$
begin
  execute statement;
  return false;
exception when raise_exception or check_violation then
  return true;
end $$;
create function test.today() returns integer language sql as
  $$ select (floor(extract(epoch from now()))::bigint / 86400)::integer $$;
create function test.record(u uuid, nonce int, hash int, mode text, day int, score int) returns text
language sql as $$
  select public.record_verified_score(u, ('00000000-0000-0000-0000-' || lpad(nonce::text, 12, '0'))::uuid,
    lpad(hash::text, 64, '0'), mode, day, score, 14, '[1,2,3]'::jsonb, 2) ->> 'status'
$$;
grant usage on schema test to public;
grant execute on all functions in schema test to public;
insert into auth.users values (:A), (:B);

-- ---- the server role ----------------------------------------------------------------------------------
set role test_server;
select test.ok(test.record(:A, 1, 1, 'daily', test.today(), 700) = 'recorded', 'daily run recorded');
select test.ok(test.record(:A, 2, 2, 'daily', test.today(), 900) = 'already_submitted', 'only the first daily run counts');
select test.ok(test.record(:B, 3, 1, 'daily', test.today(), 700) = 'duplicate_run', 'same run under a second account refused');
select test.ok(test.record(:B, 1, 3, 'daily', test.today(), 100) = 'duplicate_run', 'reused nonce refused');
select test.ok(test.record(:B, 4, 4, 'daily', test.today() - 3, 100) = 'wrong_day', 'old daily day refused');
select test.ok(test.record(:B, 5, 5, 'daily', test.today() + 1, 100) = 'wrong_day', 'future daily day refused');
select test.ok(test.record(:B, 6, 6, 'daily', test.today(), 500) = 'recorded', 'second player daily run recorded');
select test.ok(test.record(:A, 7, 7, 'classic', test.today(), 1000) = 'recorded', 'classic run recorded');
select test.ok(test.record(:A, 8, 8, 'classic', test.today(), 400) = 'not_improved', 'worse run does not replace');
select test.ok(test.record(:A, 9, 9, 'classic', test.today(), 1500) = 'recorded', 'better run replaces');
select test.ok(test.record(:A, 10, 10, 'endless', test.today(), 200) = 'recorded', 'second mode has its own row');
select test.ok(test.record(:A, 11, 11, 'time_attack', test.today(), 9999) = 'recorded', 'time attack stored');
reset role;  -- the server role writes through the functions only and needs no table privilege
select test.ok((select count(*) from public.scores where user_id = :A and mode = 'classic') = 2,
  'classic is on the weekly and the season board');
select test.ok((select bool_and(score = 1500) from public.scores where user_id = :A and mode = 'classic'), 'best kept');
select test.ok((select bool_and(not verified) from public.scores where mode = 'time_attack'), 'time attack unverified');
select test.ok((select period_key from public.scores where user_id = :A and mode = 'classic' and board = 'weekly')
  = ((test.today() - 20454) / 7)::text, 'weekly period key from server day');
select test.ok((select period_key from public.scores where user_id = :A and mode = 'classic' and board = 'season')
  = 's' || ((test.today() - 20454) / 56)::text, 'season period key from server day');
set role test_server;
select test.ok((select bool_and((public.register_score_attempt(:A) ->> 'allowed')::boolean)
  from generate_series(1, 6)), 'six attempts in a minute allowed');
select test.ok(not (public.register_score_attempt(:A) ->> 'allowed')::boolean, 'seventh attempt refused');
select test.ok((public.register_score_attempt(:B) ->> 'allowed')::boolean, 'limit is per player');
reset role;
update public.score_attempts set at = now() - interval '2 minutes' where user_id = :A;
insert into public.score_attempts select :A, now() - interval '2 hours' from generate_series(1, 94);
set role test_server;
select test.ok(not (public.register_score_attempt(:A) ->> 'allowed')::boolean, 'daily attempt limit');
reset role;
update public.score_attempts set at = now() - interval '2 days' where user_id = :A;
set role test_server;
select test.ok((public.register_score_attempt(:A) ->> 'allowed')::boolean, 'old attempts expire');
reset role;

-- ---- ranked seeds -------------------------------------------------------------------------------------
create function test.ranked(u uuid, nonce int, seed int) returns text language sql as $$
  select public.record_ranked_score(u, ('00000000-0000-0000-0000-' || lpad(nonce::text, 12, '0'))::uuid,
    lpad(nonce::text, 64, '0'), 'survival', test.today(), 10, 14, '[1,2,3]'::jsonb, 2, seed) ->> 'status'
$$;
create table test.seeds (n serial, seed int);
grant all on test.seeds to public;
grant usage on sequence test.seeds_n_seq to public;
grant execute on function test.ranked(uuid, int, int) to public;
set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-0000-0000-000000000001';
insert into test.seeds (seed) select (public.issue_ranked_seed('survival') ->> 'seed')::int;
insert into test.seeds (seed) select (public.issue_ranked_seed('survival') ->> 'seed')::int;
insert into test.seeds (seed) select (public.issue_ranked_seed('survival') ->> 'seed')::int;
select test.ok((select count(distinct seed) from test.seeds) = 3, 'every request gets a fresh seed');
select test.ok(test.invalid($q$select public.issue_ranked_seed('zen')$q$), 'no seed for an unranked mode');
select test.ok(test.denied('select * from public.ranked_seeds'), 'cannot read the seed table');
select test.ok(test.denied($q$select test.ranked(auth.uid(), 70, 1)$q$), 'cannot call record_ranked_score');
reset role;
set role test_server;
select test.ok(test.ranked(:A, 71, (select seed from test.seeds where n = 1)) = 'unknown_seed',
  'only the two newest seeds of a mode stay open');
select test.ok(test.ranked(:B, 72, (select seed from test.seeds where n = 3)) = 'unknown_seed',
  'a seed belongs to one player');
select test.ok(test.ranked(:A, 73, (select seed from test.seeds where n = 3)) = 'recorded', 'issued seed accepted');
select test.ok(test.ranked(:A, 74, (select seed from test.seeds where n = 3)) = 'unknown_seed', 'a seed works once');
select test.ok(test.ranked(:A, 73, (select seed from test.seeds where n = 3)) = 'duplicate_run',
  'repeating a recorded run is still reported as such');
reset role;
update public.ranked_seeds set issued_at = now() - interval '25 hours' where used_at is null;
set role test_server;
select test.ok(test.ranked(:A, 75, (select seed from test.seeds where n = 2)) = 'unknown_seed', 'seeds expire');
reset role;
insert into public.ranked_seeds (user_id, mode, seed, used_at) select :A, 'classic', g, now() from generate_series(1, 30) g;
set role authenticated;
select test.ok(public.issue_ranked_seed('classic') ->> 'error' = 'rate_limited', 'seeds are rate limited');
reset role;

-- ---- anonymous visitor --------------------------------------------------------------------------------
set role anon;
select test.ok((select count(*) from public.leaderboard) > 0, 'anon reads the leaderboard view');
select test.ok((select count(*) from public.leaderboard where mode = 'time_attack') = 0, 'no unverified rows in view');
select test.ok(test.denied('select tap_log from public.scores'), 'anon cannot read tap logs');
select test.ok(test.denied('select user_id from public.scores'), 'anon cannot read user ids');
select test.ok(test.denied('select * from public.saves'), 'anon cannot read saves');
select test.ok(test.denied('select * from public.score_submissions'), 'anon cannot read the ledger');
select test.ok(test.denied('select * from public.score_attempts'), 'anon cannot read attempts');
select test.ok(not has_table_privilege('public.leaderboard', 'insert, update, delete'),
  'anon has no write privilege on the view');
select test.ok(test.denied($q$select public.register_score_attempt('aaaaaaaa-0000-0000-0000-000000000001')$q$),
  'anon cannot call register_score_attempt');
select test.ok(test.denied($q$select test.record('aaaaaaaa-0000-0000-0000-000000000001', 50, 50, 'classic', 1, 1)$q$),
  'anon cannot call record_verified_score');
reset role;

set role anon;
select test.ok(test.denied($q$select public.issue_ranked_seed('classic')$q$), 'anon gets no seed');
reset role;

-- ---- signed-in player A -------------------------------------------------------------------------------
set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-0000-0000-000000000001';
select test.ok((select count(*) > 0 and bool_and(user_id = auth.uid()) from public.scores), 'reads own scores only');
select test.ok(test.denied($q$insert into public.scores (user_id, board, period_key, mode, score, pulses, tap_log,
  run_nonce, rules_version, verified) values (auth.uid(), 'daily', 'x', 'daily', 1, 1, '[]', gen_random_uuid(), 2, true)$q$),
  'cannot insert a score');
select test.ok(test.denied('update public.scores set score = 999999'), 'cannot update a score');
select test.ok(test.denied('delete from public.scores'), 'cannot delete a score');
select test.ok(test.denied('delete from public.profiles'), 'cannot delete the profile to reset scores');
select test.ok(test.denied('select * from public.score_submissions'), 'cannot read the ledger');
select test.ok(test.denied('delete from public.score_attempts'), 'cannot reset the rate limit');
select test.ok(test.denied($q$select test.record(auth.uid(), 60, 60, 'classic', test.today(), 999999)$q$),
  'cannot call record_verified_score');
select test.ok(test.denied('select public.register_score_attempt(auth.uid())'), 'cannot call register_score_attempt');
select test.ok((select display_name ~ '^Player-[0-9a-f]{6}$' from public.profiles), 'new profiles get a unique name');
update public.profiles set display_name = 'Player A';
select test.ok((select display_name from public.profiles) = 'Player A', 'updates own profile');
select test.ok(test.denied($q$insert into public.profiles (id) values ('cccccccc-0000-0000-0000-000000000003')$q$),
  'cannot create a profile for someone else');
select test.ok(public.save_cloud(0, 1, '{"a":1}') = 1, 'save_cloud still works');
select test.ok(test.denied('update public.saves set revision = 99'), 'cannot write saves directly');
set request.jwt.claim.sub = 'bbbbbbbb-0000-0000-0000-000000000002';
select test.ok((select count(*) from public.saves) = 0, 'B cannot read the save of A');
select test.ok((select bool_and(user_id = auth.uid()) from public.scores), 'B reads own scores only');
select test.ok((select count(*) from public.profiles) = 1, 'B sees only the own profile');
-- ---- names and purchases --------------------------------------------------------------------------
set request.jwt.claim.sub = 'aaaaaaaa-0000-0000-0000-000000000001';
select test.ok(public.set_display_name('Puls Fan_1') = 'Puls Fan_1', 'sets the own display name');
select test.ok(test.invalid($q$select public.set_display_name('xX F.u_c-k Xx')$q$), 'blocked word refused');
select test.ok(test.invalid($q$update public.profiles set display_name = 'Arschloch'$q$), 'filter covers direct updates');
select test.ok(test.invalid($q$select public.set_display_name('Player-000000')$q$), 'default names are reserved');
select test.ok(public.set_display_name('Essex Fan') = 'Essex Fan', 'harmless words pass');
select test.ok(test.denied('update public.profiles set public_id = gen_random_uuid()'), 'cannot change the public id');
select test.ok(test.invalid($q$select public.set_display_name(' x ')$q$), 'rejects padded names');
select test.ok(test.invalid($q$select public.set_display_name('<script>')$q$), 'rejects markup');
select test.ok(test.invalid($q$update public.profiles set display_name = E'a\nb'$q$), 'constraint also covers updates');
select test.ok(test.denied($q$insert into public.purchases (user_id, store, transaction_id, product_id)
  values (auth.uid(), 'google', 'x', 'season_pass')$q$), 'cannot insert a purchase');
select test.ok(test.denied($q$select public.record_purchase(auth.uid(), 'google', 'x', 'season_pass')$q$),
  'cannot call record_purchase');
reset role;
set role test_server;
select test.ok(public.record_purchase(:A, 'google', 'tx-1', 'season_pass') ->> 'status' = 'recorded', 'records a purchase');
select test.ok(public.record_purchase(:A, 'google', 'tx-1', 'season_pass') ->> 'status' = 'already_owned', 'repeat is harmless');
select test.ok(public.record_purchase(:B, 'google', 'tx-1', 'season_pass') ->> 'status' = 'used_by_other', 'no sharing');
-- a reinstalled guest has a new account; the store receipt moves the purchase along
reset role;
update auth.users set is_anonymous = true where id = :A;
set role test_server;
select test.ok(public.record_purchase(:B, 'google', 'tx-1', 'season_pass') ->> 'status' = 'transferred', 'guest purchase moves');
reset role;
select test.ok((select user_id from public.purchases where transaction_id = 'tx-1') = :B, 'new owner stored');
update auth.users set is_anonymous = true where id = :B;
set role test_server;
select test.ok(public.record_purchase(:A, 'google', 'tx-1', 'season_pass') ->> 'status' = 'transferred', 'second move');
select test.ok(public.record_purchase(:B, 'google', 'tx-1', 'season_pass') ->> 'status' = 'transferred', 'third move');
select test.ok(public.record_purchase(:A, 'google', 'tx-1', 'season_pass') ->> 'status' = 'used_by_other', 'moves are limited');
reset role;
update public.purchases set user_id = :A where transaction_id = 'tx-1';
reset role;
set role authenticated;
set request.jwt.claim.sub = 'bbbbbbbb-0000-0000-0000-000000000002';
select test.ok((select count(*) from public.purchases) = 0, 'B cannot see purchases of A');
-- ---- reports -------------------------------------------------------------------------------------
reset role;
create table test.target as select public_id from public.profiles where id = :B;
grant select on test.target to authenticated;
set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-0000-0000-000000000001';
select test.ok((select count(player) > 0 from public.leaderboard), 'leaderboard rows carry a public id');
select public.report_player((select public_id from test.target));
select public.report_player((select public_id from test.target));
select test.ok(test.invalid('select public.report_player(gen_random_uuid())'), 'unknown player');
select test.ok(test.denied('select * from public.name_reports'), 'cannot read reports');
reset role;
select test.ok((select count(*) from public.name_reports) = 1, 'one report per reporter and player');
set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-0000-0000-000000000001';
select public.delete_my_account();
reset role;
select test.ok((select count(*) from public.scores where user_id = :A) = 0
  and (select count(*) from public.score_submissions where user_id = :A) = 0
  and (select count(*) from public.score_attempts where user_id = :A) = 0, 'account deletion removes everything');

-- ---- crash reports -------------------------------------------------------------------------------
reset role;
grant execute on function public.record_crash_reports(text, text, jsonb) to test_server;
create function test.crash() returns text language sql as $$
  select public.record_crash_reports('1.0.0', 'Android',
    '[{"file":"res:a.gd","line":3,"function":"f","message":"boom","count":2}]') ->> 'status'
$$;
grant execute on function test.crash() to public;
set role anon;
select test.ok(test.denied('select * from public.crash_reports'), 'players cannot read crash reports');
select test.ok(test.denied('select test.crash()'), 'players cannot write crash reports directly');
set role test_server;
select test.ok(test.crash() = 'recorded', 'the server stores a report');
reset role;
insert into public.crash_reports (app_version, platform, file, line, function_name, message, occurrences)
  select 'x', 'x', 'x', 1, 'x', 'x', 1 from generate_series(1, 500);
set role test_server;
select test.ok(test.crash() = 'full', 'hourly ceiling');
reset role;
update public.crash_reports set created_at = now() - interval '91 days';
set role test_server;
select test.ok(test.crash() = 'recorded', 'accepts again later');
reset role;
select test.ok((select count(*) from public.crash_reports) = 1, 'old reports expire');
