---
name: pulse-parity
description: Check Pulse Pop Godot replay determinism against committed TypeScript server vectors after rule, seed, undo or score verifier changes.
---

Run from the checkout root with Godot 4.5 and Node 22.18+ in an isolated writable environment.

1. Import with `godot --headless --import`. Inspect the log for script errors even on exit zero.
2. Set `scratch_dir=$(mktemp -d)` and run `godot --headless -s tools/make_vectors.gd -- --out="$scratch_dir/vectors.json"`.
3. Run `cmp "$scratch_dir/vectors.json" backend/supabase/functions/tests/vectors.json`. On mismatch, identify the first game, seed and divergent action. Compare score, remaining pulses, hash and RNG consumption. Preserve both inputs for diagnosis. Do not bless changed vectors automatically.
4. Run `node --experimental-strip-types --test backend/supabase/functions/tests/*.test.ts`. If a migration or grant changed, also run `bash backend/supabase/tests/run_rls_tests.sh` against its temporary local cluster.
5. Report engine and Node versions, comparison result, tests run and any unverified modes. A planned rule change needs a coordinated rules version, server, client, save and replay compatibility review.
