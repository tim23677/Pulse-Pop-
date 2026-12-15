# Performance comparison

Godot 4.5 stable 876b29033, headless Linux, shared CPU. A is ee325a6 and B is a88a523. Run the same absolute path to tools/profile_rules.gd with each project imported and a writable isolated HOME. The lower-contention repeat used A, B, B, A after the concurrent simulation process stopped. Each pair of numbers lists both runs in chronological order for that revision. Values are microseconds using nearest rank.

| Operation | A median | B median | A p95 | B p95 |
|---|---:|---:|---:|---:|
| Board setup | 228 / 232 | 218 / 227 | 354 / 523 | 441 / 435 |
| Synchronous suggestion | 4462 / 4659 | 4565 / 4652 | 5504 / 6077 | 6550 / 5889 |
| First pulse | 671 / 707 | 705 / 692 | 986 / 1045 | 1021 / 1020 |
| Chained subset | 695 / 731 | 724 / 737 | 1000 / 951 | 1296 / 1093 |
| One-action replay | 871 / 944 | 913 / 907 | 1118 / 1325 | 1503 / 1336 |
| Save | 517 / 547 | 686 / 728 | 695 / 889 | 1392 / 1001 |

Each run used seeds 1–100 with one suggested move each. All runs had 45 chains and 10,480 total points. Each replay matched its board and score. The save sample includes the first write and 99 subsequent writes of default data. The measured median cost increased by about 0.17–0.18 ms after validating staged backups. Retain the check for recovery reliability and profile larger saves on device.

The UI now dispatches a worker. Synchronous calculation time remained similar. This benchmark does not measure UI scheduling delay or cache hit rate. An earlier concurrent run gave suggestion medians of 10,795 and 11,424 µs. Do not infer frame rate or a general speedup. Godot reported ObjectDB warnings at shutdown on both revisions. Audio, GPU, particles, memory, scene changes and real network timings remain unmeasured.

## Balance sample

Run `godot --headless -s tools/balance.gd -- 30 1`. Two strategies played the same starts. One samples a valid move uniformly. The other evaluates two distinct random moves on clones and prefers the higher immediate score. Each group below contains ten games. No games hit the 500-pulse cap.

| Mode | Random mean score | Two-choice mean score |
|---|---:|---:|
| Classic | 191 | 412 |
| Endless | 434 | 593 |
| Survival | 326 | 338 |

The default invocation schedules 50,000 seed pairs. Only 30 pairs were run here. For disjoint batches pass the pair count followed by the first seed. JSON aggregates include score bins, capped rounds, single-choice starts and chain histograms.

The greedy challenge bot completed 36 of 60 challenges. It won 7/10 in chapter four and 2/10 in chapter five. Median reference solution length rose from six to seven taps. The short score goals lose one pulse as tier rises, and colour targets increase by two. Sample failures include several goal types. Use human playtests on levels 41–43 and 45–48 before changing the curve. All existing reference solutions remain in the test suite.
