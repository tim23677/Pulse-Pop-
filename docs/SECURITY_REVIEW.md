# Security and privacy review

Scope: this repository at the commit named in docs/TEST_REPORT.md. Self-review, not an external audit. Nothing was tested on a device.

| Topic | Status |
|---|---|
| Network | The game makes no network calls. OnlineService exists but needs a configuration file that is not shipped; with the default transport every call returns offline. HTTP transport for a real device is NOT IMPLEMENTED. |
| Secrets in the repository | tools/security_check.sh (run in CI) scans tracked files for private keys, cloud tokens, JWT-like strings, Supabase secret keys, the string service_role outside markdown, key and certificate files, and `\|\| true` in workflows. Last run: no findings. The scan is pattern based and cannot prove absence. |
| Service role key | Never used or referenced in client code. The Edge Function reads the platform secret from its environment. Clients have no write path to scores. |
| Save file | Checksum, atomic write, backup, quarantine of damaged files, sanitising on load (TESTED). Editable by the device owner, so it is not a trust anchor. |
| Cloud save | Compare-and-set function with revision, size limit, row level security (SQL not run against a real database). Merge never adds currency from two devices (TESTED with mock). |
| Leaderboards | Replay verification (Edge Function `submit-score`, TypeScript rules port, strict tap checks, server day, rate limit, duplicate protection) is IMPLEMENTED and TESTED locally, not deployed. Client submission is NOT IMPLEMENTED. Migration 0002 removes the public read of user ids and tap logs that 0001 allowed, and the profile deletion that would have permitted resubmitting. |
| Daily Pulse and rewards | The day comes from the device clock. The daily reward and quests use an effective day that never goes backwards (TESTED). A player can still advance the clock forward. Online boards must use server time. |
| Purchases | An entitlement is granted only when a verification callback says valid for the same product and transaction id, and a transaction id is applied once (TESTED with a test provider). The real verifier and store plugin do not exist, so no real purchase is possible. |
| Rewarded ads | Reward only after a completed view with an unused token (TESTED with a test provider). Default provider never completes. |
| Analytics | Consent gate, allow-list of events and properties, bounded buffer, no identifiers (TESTED). No endpoint, no consent screen, therefore inactive. |
| Privacy text in the game | States that the game works offline and collects nothing. Must be revised before any online, ad or analytics feature is switched on. |
| GDPR | Nothing personal is processed in this version. Before online features: privacy policy, consent flow, account deletion button (SQL function exists), processor agreement with the backend provider. |
| Age rating | No violence, chance or real-money content in the game as built. Store questionnaires must be answered by the publisher. |
