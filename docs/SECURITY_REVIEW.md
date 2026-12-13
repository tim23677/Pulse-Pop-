# Security and privacy review (v0.1.0)

Scope: the code in this repository. This is a self-review, not an external audit.

| Topic | Status |
|---|---|
| Network access | None. The client opens no sockets and makes no HTTP requests. |
| Personal data | None collected. No accounts, analytics, ads or identifiers. |
| Local storage | One JSON file in `user://`. Not encrypted, contains only scores and settings. A player (or rooted device) can edit it and cheat locally; irrelevant while there are no online rankings. |
| Secrets | None in the repository. Keystores, certificates and passwords are excluded by `.gitignore`; release workflows read them from GitHub secrets. |
| Corrupt save files | Parsed defensively, falls back to defaults (covered by a test). |
| Daily Pulse | The day is read from the device clock, so a player can change the clock to replay another day's board. Local only; online rankings must take the day from the server. |
| Anti-cheat (online) | Not implemented. Planned design in `backend/supabase/schema.sql`: clients upload the tap log, an Edge Function replays it with the same deterministic rules and writes the score itself; unique (user, day) blocks duplicates. Known limits: bots that play legitimately cannot be detected, replay validation costs server time, rate limiting is still to be configured. |
| In-app purchases / ads | Not implemented. No purchase or ad code exists, so there is nothing to validate yet. |
| GDPR | Nothing personal is processed in this version. Before adding online features: privacy policy, consent, account deletion, data-processing agreement with the backend provider. |
| Age rating | No violence, chance or real-money content. Questionnaires must still be answered by the publisher in each store. |
