# Security review of the engineering branch

Scope covers client persistence and consent, diagnostic uploads, entitlement decisions, Edge Function requests and CI credentials. This is a focused defensive review. Real store, deployment and device behavior remain unverified.

| Boundary | Change | Evidence |
|---|---|---|
| Local saves | Validate a staged backup before replacement. Abort when rotation fails. | A blocked staging path reproduced four failed assertions before the fix. The save suite now passes. |
| Store | Require boolean success, nonempty string receipts and transaction IDs, matching product and transaction. Skip malformed restore items. | Service tests include a string-valued false response. Store consoles were unavailable. |
| Consent | Subsequent edits keep the prior age group. Choice updates still require the adult group. | Consent suite and repeated UI save. |
| Diagnostics | Restrict restored fields, count and size. Redact private paths. Acknowledge only queued occurrences that were sent. | Regression tests cover malformed entries, recording during send and distinct script sources. |
| Server | Reject redirects, set an eight-second timeout per outbound call, check RPC result structure and omit exception text from logs. | 34 Node tests passed with simulated upstream responses. |
| Database | Existing migrations 0001–0007 applied in throwaway PostgreSQL. | 184 successful assertions across legacy and explicit privilege configurations. |
| CI | Pin actions and disable checkout credential persistence. Limit signing cleanup to the profile installed by the job. | Syntax and local test checks only. Hosted runners remain unverified. |

Both the secret scanner and its self-tests passed. No live database, production credential or global user setting was changed. The 200 generated replay vectors matched the committed file byte for byte. Replay validation cannot establish human input or trustworthy device time. The local checksum detects accidental damage only.

## Residual risk

Free-form diagnostics can still contain identifying strings. Treat the upload as sensitive. Review redaction, retention, payload byte limits and consent withdrawal during an active request before enabling it. Check real receipt revocation, OAuth failures and account transfers in store sandboxes. Confirm production grants and function configuration independently. Audit SDK binaries and signing provenance before enabling native providers.
