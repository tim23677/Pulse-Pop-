---
name: supabase-development
description: Develop the optional Supabase backend for Pulse Pop: migrations, row level security, edge functions, local mocks, deployment files. Use for anything under backend/ or services/online.
---

# Supabase development

- The game works offline. Online code must fail soft and never block play.
- Migrations live in `backend/supabase/migrations/`. Enable RLS on every table, add explicit policies, give clients no write path to scores.
- Cloud save uses compare-and-set on `revision` (`save_cloud`). Merge conflicts with `SaveMerge.merge`, never add currencies from two devices.
- Score verification: an Edge Function replays `tap_log` with the same rules (seed, config, rule version, mode) and only then inserts a verified row with the service role held in server secrets. Reject repeated `run_nonce`.
- Without a project, test against the mock transport (`tests/suite_online.gd`). Do not claim live verification.
- Consult current Supabase documentation before writing SQL or function code. Use the supabase skills and MCP tools when they are available and the user has a project.
