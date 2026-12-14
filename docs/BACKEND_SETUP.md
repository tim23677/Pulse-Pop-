# Backend setup: score verification

Optional. The game is fully playable without any of this, and nothing here is deployed from this repository.

Status: IMPLEMENTED and TESTED locally (Node, Deno, a plain Postgres with a stub of the auth schema).
Not tested on a Supabase project. The game client (guest sign-in, sync, submission, leaderboards, account deletion) is
IMPLEMENTED and tested against mocks and a local stub server only.

## What is here

| Path under backend/supabase/ | Purpose |
|---|---|
| migrations/0001_init.sql | Profiles, cloud save, score table, leaderboard view |
| migrations/0002_score_verification.sql | Submission ledger, rate limit, server-side write function, tighter privileges |
| migrations/0003_names_and_purchases.sql | Display name rules, purchase records |
| migrations/0004_ranked_seeds.sql | Single-use seeds for ranked rounds; deploy together with the matching game and function |
| migrations/0005_name_moderation.sql | Unique default names, word filter, name reports (review `name_reports`, extend `blocked_name_parts`) |
| migrations/0006_purchase_transfer.sql | Moves a verified purchase to the new guest account after a reinstall |
| migrations/0007_crash_reports.sql | Anonymous error reports (review `crash_reports`); rows expire after 90 days |
| functions/crash-report/ | Edge Function: stores error reports of consenting players; deploy with `--no-verify-jwt` |
| functions/verify-purchase/ | Edge Function: records purchases a store confirmed. No store verifier is wired, so it answers `not_configured` |
| functions/submit-score/ | Edge Function: authenticates, re-plays the run, records it |
| functions/_shared/ | TypeScript port of the rules and the verifier |
| functions/tests/ | Parity vectors from the GDScript rules, verifier and handler tests |
| tests/ | Row level security tests on a local Postgres |

## Deploying (operator, on your own project)

0. In the dashboard, enable anonymous sign-ins (guest accounts).

1. Apply all migrations (`supabase db push`).
2. If your project does not grant privileges to the server role automatically (the default for new projects,
   and for new objects in all projects since 30 October 2026), run this once in the SQL editor. Without it the
   function answers `server_error`:

   ```sql
   grant execute on function public.register_score_attempt(uuid) to service_role;
   grant execute on function public.record_verified_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer)
     to service_role;
   grant execute on function public.record_purchase(uuid, text, text, text) to service_role;
   grant execute on function public.record_crash_reports(text, text, jsonb) to service_role;
   grant execute on function public.record_ranked_score(uuid, uuid, text, text, integer, integer, integer, jsonb, integer, integer)
     to service_role;
   ```

   These lines are here and not in the migration because tools/security_check.sh rejects that role name in any
   non-documentation file.
3. Deploy the function (`supabase functions deploy submit-score`), with JWT verification left on.
4. Keys: the function reads `SUPABASE_URL` and the `default` entry of `SUPABASE_SECRET_KEYS`, both provided by
   the platform. Create the secret API key in the dashboard if the project has none. Put no key in this
   repository or in the game.
5. Run the database advisors and check them. The leaderboard view runs with its owner's rights on purpose (it
   exposes only the listed columns).

## Display names and account recovery

Names are checked for length and characters only. There is no profanity filter and no report function, so plan how you
remove offensive names before the leaderboard is public.

Recovery uses one-time codes by e-mail. In the dashboard enable the e-mail provider and put `{{ .Token }}` into the
"Change email address" and "Magic link" templates, otherwise the mail only carries a link and the game cannot use it.
The built-in mail sender has a very low rate limit: configure your own SMTP server for real use. None of this was tried
against a real project.

## Purchases

`verify-purchase` takes `{store, product_id, transaction_id, receipt}` from a signed-in player. To go live, replace
`verifier: null` in `functions/verify-purchase/index.ts` with a call to the Google Play Developer API and the App Store
Server API using your own credentials, stored as function secrets. The game client has no billing plugin and does not
call the function yet.

## Switching the game client on

The client stays invisible until `user://online_config.json` holds `{"url": "https://<ref>.supabase.co", "anon_key": "<public key>"}`.
For a release build the publisher also has to enable the Android `INTERNET` permission, change the in-game privacy text
(`scripts/data/help_texts.gd`), update the privacy policy and redo the store data forms. A release configuration that ships
the two public values with the app is NOT IMPLEMENTED.

## Request

`POST /functions/v1/submit-score` with `Authorization: Bearer <player access token>`:

```json
{
  "mode": "classic",
  "rules_version": 2,
  "run_nonce": "a random UUID per run",
  "seed": 123456,
  "score": 1120,
  "tap_log": [10, 24, -1, 31]
}
```

- `tap_log` is `PulseGame.tap_log` (cell index, -1 for an undo), at most 2000 entries, body at most 32 KiB.
- Daily Pulse sends `day` (UTC day number) instead of `seed`. The server derives the seed and accepts the
  current day, or the previous day during the first 30 minutes after midnight UTC.
- Any other field is refused. The rule configuration always comes from the mode name.

Answers: 200 `recorded` or `not_improved` with `verified`; 400 malformed; 401 no valid user; 409
`duplicate_run` or `already_submitted`; 413 too large; 422 the replay does not support the run; 429 more than
6 attempts a minute or 100 a day; 500 server error.

## Boards

- daily: mode `daily`, period key is the UTC day number; the first accepted run of the day counts.
- weekly and season: the other ranked modes, best run per player and mode. Period keys follow the game:
  weeks and 56-day seasons counted from 2026-01-01 (`7`, `s0`, ...).
- The `leaderboard` view has a `mode` column. A client must filter on it (`&mode=eq.classic`), otherwise modes
  are mixed. `OnlineService.fetch_leaderboard` does this.

## What verification does not prove

A replay shows that the score is reachable with these taps from this seed under the current rules. It does not
show:

- **Time Attack.** The clock is not part of the tap log. Such runs are rule-checked, stored with
  `verified = false`, and never appear on the public leaderboard.
- **Seed choice.** Except for Daily Pulse the client picks the seed, so a player can retry seeds until one is
  good. Closing this needs seeds issued by the server before a run (NOT IMPLEMENTED).
- **A human player.** The rules are deterministic and public, so a program can search for the best taps,
  including for future daily boards, and submit a run that verifies.
- **First try.** The server keeps the first submitted daily run, but cannot know how often it was practised
  offline.
- **One person, one account.** Anonymous accounts are free to create. The same run cannot be submitted twice,
  from any account, but different runs from extra accounts can.

Known differences to the game:

- Runs that used an undo granted by a rewarded ad (`add_undo_charges`) are rejected, because the grant is not in
  the tap log. The game offers the rewarded undo only in modes that never reach a leaderboard, and only when an ad provider is plugged in.
- After resuming a saved round the game cannot undo pulses made before the resume; the server would accept that.

## Keeping the port in step

After any change to the rules (`pulse_game.gd`, `pulse_rng.gd`, `game_modes.gd`, the daily seed): bump
`RULES_VERSION` if results change, port the change, regenerate the vectors and run the tests. CI fails if the
committed vectors are stale.

```sh
godot --headless --path . -s tools/make_vectors.gd
node --experimental-strip-types --test backend/supabase/functions/tests/*.test.ts
backend/supabase/tests/run_rls_tests.sh   # needs a local Postgres server package; not part of CI
```

The server accepts only its own rules version, so deploy the function together with the game release that
changes the rules.

## Store verification (verify-purchase)

Set these as function secrets (`supabase secrets set NAME=value`), never in a file of this repository:

| Secret | Content |
|---|---|
| GOOGLE_PLAY_PACKAGE | the app id in Google Play |
| GOOGLE_PLAY_SERVICE_ACCOUNT | JSON key of a service account with access to the app in the Play Console |
| APPLE_BUNDLE_ID | the bundle id |
| APPLE_ISSUER_ID, APPLE_KEY_ID, APPLE_PRIVATE_KEY | an in-app purchase key from App Store Connect |

The `transaction_id` the game sends is the order id (Google) or the transaction id (Apple); `receipt` is the
purchase token on Google. The function does not acknowledge Google purchases; the billing plugin in the game
has to do that within three days, otherwise Google refunds them. Not tested against the real stores.
