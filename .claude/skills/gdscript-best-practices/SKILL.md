---
name: gdscript-best-practices
description: Write and review GDScript for Pulse Pop: static typing, lint rules, naming, determinism, safe parsing. Use when writing or reviewing any .gd file.
---

# GDScript best practices

- Type everything: function signatures, `var x: int`, typed arrays. Use `:=` only when the type is obvious.
- Lint: `gdlint scripts tests` must pass (gdlintrc: line length 170; max-returns, max-public-methods and class-definitions-order are disabled on purpose).
- Rules code must be deterministic: only `PulseRng`, never `randi()`, `randf()` or time, inside `scripts/gameplay`.
- Validate at boundaries: JSON from disk or network is untrusted. Check types, clamp ranges, drop unknown ids (see `SaveStore._sanitize`, `PulseGame.from_dict`).
- JSON turns ints into floats and large ints lose precision. Store 64-bit state as strings.
- Do not shadow built-ins (`log`, `range`). Do not leave unused variables.
- Prefer `static func` for pure logic so tests need no nodes (Progression, Inventory, TimeBonus).
- Every fixed bug gets a regression test in `tests/suite_*.gd`. Never weaken or delete a test to make it pass; fix the cause or correct a provably wrong expectation and say so.
