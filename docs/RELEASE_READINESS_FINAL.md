# Release decision

**Hold publication.** The offline client has a successful Godot 4.5 Android resource pack export. The pack cannot be installed on a phone. No signed APK, AAB, IPA, device test or live service verification was produced in this run.

| Area | Evidence and next gate |
|---|---|
| TESTED locally | Godot unit and UI checks, mock HTTP, Node, replay vectors, temporary PostgreSQL, lint and scanner. See ENGINEERING_OVERHAUL_REPORT.md for scope. |
| IMPLEMENTED | Snapshot hints, input cancellation, staged saves, consent edit fix, bounded upstream requests, CI pins and scheduled profiling. Run hosted CI before merging. |
| BLOCKED Android | This Linux image lacks Android build-tools. Configure the SDK and export templates, confirm final application ID and signing credentials, then test upgrade and recovery on hardware. |
| BLOCKED iOS | Archive using macOS, Xcode, an Apple team and provisioning. Test restore, interruptions and safe areas. |
| NOT IMPLEMENTED in this pass | Full native provider integration, production telemetry and an exhaustive mobile performance lab. Keep external providers disabled by default. |
| VERIFIED on device | None in this run. Follow DEVICE_TEST_PLAN.md and PLAYTEST_PLAN.md. |

Before rollout, the publisher must approve store identities, age and privacy disclosures, retention, products and support links. Validate purchases, refunds and restore in both store sandboxes. Deploy compatible rules and migrations to staging first. Test offline launch, account deletion, conflict recovery and rollback using disposable accounts. Keep a last-known-good build and an export of test saves. A binary rollback must preserve newer files in read-only mode.
