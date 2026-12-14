---
name: supabase-development
description: "Use when working on the optional online layer of Pulse Pop - Supabase migrations in backend/supabase/, row level security, the save_cloud and score verification design, OnlineService/SaveMerge client code, or deploying to a Supabase project."
---

# Supabase for Pulse Pop (optional online layer)

Status: IMPLEMENTED as SQL (`backend/supabase/migrations/0001_init.sql`) and client code, TESTED only against
a mock transport.
Nothing is deployed, there is no sign-in UI, and score replay verification is NOT IMPLEMENTED
(docs/KNOWN_LIMITATIONS.md).
The game must stay fully playable offline.

## Existing schema (0001_init.sql)
- `profiles` (display_name 2-20 chars), `saves` (one row per user, `revision`, `format_version`, `payload`
  jsonb),
  `scores` (board daily/weekly/season, `period_key`, `tap_log`, unique `run_nonce`, `verified` default false),
view `leaderboard`
  (verified rows only, no tap logs, no user ids).
- RLS on all tables. Clients can read their own save and verified scores; they have NO insert/update/delete on
  `scores` or `saves`.
- `save_cloud(expected_revision, version, data)`: SECURITY DEFINER, `search_path` fixed, compare-and-set,
  200,000-byte limit,
  raises `revision_conflict`. `delete_my_account()` deletes the auth user (cascade). Both revoked from
`public, anon`.

## Client code
`scripts/services/online_service.gd` (config from `user://online_config.json`: `url`, `anon_key`; `Transport`
abstraction),
`scripts/services/save_merge.gd` (merge never adds currency from two devices), tests in
`tests/suite_online.gd`.
Real HTTP transport is NOT IMPLEMENTED; implement it as a `Transport` subclass using `HTTPRequest`, with
timeouts, TLS only, no
retries that duplicate writes (use `run_nonce` / `expected_revision` for idempotency).

## Rules for any new migration
1. New file `backend/supabase/migrations/NNNN_description.sql`; never edit an applied migration.
2. Enable RLS on every new table in `public` in the same migration; write explicit policies; default deny.
3. Functions: `security definer` only with `set search_path = ...`, `revoke ... from public, anon`, `grant` to
   the minimum role,
   validate `auth.uid()` and input sizes. Index columns used in policies and leaderboard queries.
4. Never expose `auth.users` data; views must not leak ids. No service-role key in the client or repo (CI scan
   enforces this).
5. Score writes come from a trusted component (Edge Function with service role in server secrets) that
   re-plays `tap_log` with the
   same rules version and rejects reused `run_nonce`s. The rules core being deterministic and node-free
(`PulseGame.replay`) is what
   makes this possible; the server needs either a GDScript headless replay or a faithful port, plus a
`rules_version` column.
6. Daily boards use server time (UTC day number), not the device clock.

## Tooling
- Supabase CLI via `npx --yes supabase ...` (needs network). Local stack requires Docker, which is not
  available in this container:
  `supabase start`, `supabase db reset`, `supabase db lint`, `supabase migration new <name>`.
- Remote project work: the Supabase MCP connector (`apply_migration`, `get_advisors` for security/perf
  advisories, `list_tables`).
  Do not create or modify a remote project without the owner's explicit go-ahead (cost, data).
- Check advisors after every schema change; fix missing RLS or mutable search_path findings.

## Verify
`tools/run_all_tests.sh` (mock-transport suite) and `tools/security_check.sh`. For SQL, say plainly if it was
not executed
against Postgres. Update docs/SECURITY_REVIEW.md when a row changes status.
