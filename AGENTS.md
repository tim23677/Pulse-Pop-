# Pulse Pop engineering

At task start, inspect available agents, plugins, skills and project instructions. Select only applicable guidance. The existing Godot, UI, QA and backend playbooks live under .claude/skills. Read the relevant SKILL.md as project guidance. Do not execute setup hooks or change global settings by default.

Use Godot 4.5 stable with a writable, isolated user directory. Keep deterministic rules and PulseRng independent of the scene tree. Do not read future random values for hints. Preserve offline play, migration compatibility and consent defaults. Use the pulse-parity skill after changes to rules, replay or server verification.

Before submitting, run tools/run_all_tests.sh, tests/security_check_test.sh and tools/security_check.sh. Report actual simulation counts, failures and runtime warnings. Review generated screenshots and reports separately from code. For independent review use the regression_reviewer definition when delegation is authorized. Never expose signing data, upload a build or change a live database as part of local verification.
