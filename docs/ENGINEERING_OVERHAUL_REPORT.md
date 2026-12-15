# Pulse Pop engineering progress

**Partial implementation, ready for review.** Base ee325a6c96fef1f9bea1566ffe269fb3f952097b on main. Work branch engineering/ultimate-overhaul. The integrated code and tools end at a88a523. The documentation commit follows. No merge or deployment.

## Scope and priorities

The initial recursive inventory contained 381 files including 101 GDScript files, 18 TypeScript files, 12 SQL files, three scenes and three workflows. The review focused on storage, gameplay, input, diagnostics, consent, store responses, remote calls and release jobs. This was not a line-by-line certification of every dependency or asset. No confirmed P0 production incident was observed.

| Priority | Commit | Work reviewed and implemented |
|---|---|---|
| P1 | 11f0c8f | SaveStore stages and verifies backup rotation before replacing either generation. |
| P1 | 1be2b71 | Consent edits preserve the existing age group. The UI allocates a birth year field only during initial entry. |
| P1 | b981a4d | CrashLog filters damaged records and preserves newly queued occurrences during upload. PurchaseService rejects ambiguous verifier and provider data. |
| P1 | f86c68c | Server HTTP wrapper, bounded body reads, strict replies, safe error logs and regression tests. |
| P2 | 368a8e5 | MoveHint worker, cancellation, exact cache, gesture tracking, score animation opt-out and UI tests. |
| P2 | f47fd05 | Workflow pins, nightly checks, isolated signing cleanup and positive completion markers. |
| P3 | a88a523 | Balance and profiling tools, Codex project instructions, read-only regression reviewer and replay parity skill. |

Use `git diff --name-status ee325a6...HEAD` for the file list. No rule constants, reference solutions, export identities or live settings changed. Architecture and known limitations were updated. The existing project agent and skill library remains available.

## Evidence

- Godot 4.5 stable on Linux. A reduced integrated run used 40 random games and 30 mode games. Unit and simulation output reported 1,395 passed and zero failed. The run started on a changing working tree. The later consent, purchase, save and diagnostic code was checked together again with zero failed assertions.
- UI smoke passed 349 checks in the integrated run and again under Godot 4.5 at fixed 30 simulation frames per second. Before the consent fix, verbose shutdown listed eight unparented SpinBox instances. After the fix there were none. Two timers and five function states remained. This is a lifecycle issue to investigate. The fixed simulation rate is not a device performance result.
- Local HTTP stub passed 14 checks. Node passed 34 tests. PostgreSQL passed both privilege variants. All 200 generated vectors matched. GDScript lint, workflow parsing, shared TypeScript strict checks, shell syntax, scanner self-tests and secret scan passed.
- A preliminary 4.7.2 run used an unwritable default user directory and failed storage checks. It was stopped and excluded. An early backup fault test failed four assertions before the fix. An intermediate consent edit failed to parse and was corrected before the final UI run. No failures were waived in the checked-in runner.
- Android resource-pack export succeeded. Mobile binaries and hosted Actions are unverified. Local tools included Godot 4.5, gdtoolkit 4.8 and PostgreSQL 17 in workspace scratch directories. CI pins its own toolkit version. No mandatory game dependency was added.

## Continuation

1. Run the default CI matrix on the exact branch tip and investigate the remaining shutdown warnings. Verify interruption, stale callbacks and save replacement on real filesystems. Profile larger saves before splitting SaveStore further.
2. Run the full paired simulation in disjoint ranges. Check the chapter transition with people. Extend profiling to audio, particles, UI, memory and networking. See [measurements](PERFORMANCE_COMPARISON.md).
3. Complete locale-specific number, date and plural handling, review longer translated text on narrow screens and measure contrast. Existing language checks cover keys and format tokens.
4. Review sync conflicts, server replay limits, store lifecycle and privacy on staging. Complete native provider wiring and mobile signing only with publisher configuration. See [security review](SECURITY_AUDIT_FINAL.md) and [release gates](RELEASE_READINESS_FINAL.md).
