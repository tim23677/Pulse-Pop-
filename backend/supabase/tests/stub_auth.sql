-- Minimal stand-in for what Supabase provides, for running the migrations on a plain Postgres.
-- `test_server` plays the role that the server-side secret key maps to.
create role anon nologin;
create role authenticated nologin;
create role test_server nologin bypassrls;
create schema auth;
create table auth.users (id uuid primary key, is_anonymous boolean not null default false);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
grant usage on schema auth to anon, authenticated, test_server;
grant execute on function auth.uid() to anon, authenticated, test_server;
grant usage on schema public to anon, authenticated, test_server;
