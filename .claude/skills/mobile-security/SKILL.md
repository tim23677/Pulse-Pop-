---
name: mobile-security
description: Security rules for Pulse Pop: secrets, save integrity, purchases, ads, analytics, online services, privacy. Use for any change touching data, network or money.
---

# Mobile security

- No secrets in git. `tools/security_check.sh` scans for keys, tokens and service-role strings and runs in CI. Keystores come from CI secrets only.
- The client never holds a Supabase service-role key. Only the public anon key may be configured, outside the repository (`user://online_config.json`).
- Never trust the client for scores, purchases or rewards that matter online. Scores count only after server replay of the tap log. Entitlements come only from server verification, never from a local flag.
- Rewarded ads grant only after a completed view with an unused token.
- The local save has a checksum for accident detection only. It is not tamper proof.
- Analytics: consent first, allow-listed events, no identifiers, bounded buffer, off by default.
- Keep docs/SECURITY_REVIEW.md and the in-game privacy text in line with what the code really does.
