class_name RoundSaver
extends RefCounted
## What a round writes to the save file: the finished run and the round to resume.


## Writes the run to the save file, once.
static func record(s: GameScreen, won: bool) -> void:
	if not s._summary.is_empty():
		return
	var run := {
		"mode": s.mode,
		"score": s.game.score,
		"pulses": s.game.pulses_used,
		"cleared": s.game.total_cleared,
		"chain": s.game.best_chain,
		"duration": s.elapsed,
		"perfect": s.game.perfect_clears,
		"specials": s.game.specials_triggered,
		"day": s.day,
		"challenge": int(s.opts.get("level", 0)),
		"won": won,
		"duel": s.opts.has("duel_seed"),
		"stars": Challenges.stars_for(s.level_def, s.game) if won else 0,
		"best_pulse": s.game.best_pulse,
		"great_pulses": s.great_pulses,
		"chain_hist": s.game.chain_hist.duplicate(),
		# an undo from an ad is not in the tap log, so such a run cannot be replayed faithfully
		"taps": [] if s._ad_used else s.game.tap_log.duplicate(),
		"seed": s.game.initial_seed,
		"resume_id": s.run_id,
		"event": s.level_def.get("id", "") if s.mode == "event" else "",
		"event_kind": s.level_def.get("kind", "") if s.mode == "event" else "",
	}
	s._summary = Save.record_run(run)
	_report(s, run)
	# a finished Daily moves the reminder to tomorrow
	if s.mode == "daily":
		ReminderService.refresh(Save)


## Statistics (kept only with consent) and, after a good moment, the question for a store rating.
static func _report(s: GameScreen, run: Dictionary) -> void:
	Services.analytics.track(
		"round_end",
		{
			"mode": s.mode,
			"score": int(run["score"]),
			"pulses": int(run["pulses"]),
			"chain": int(run["chain"]),
			"duration_s": int(run["duration"])
		}
	)
	if s._has_goal():
		Services.analytics.track(
			"challenge_end",
			{"level": int(run["challenge"]), "won": bool(run["won"]), "stars": int(run["stars"])}
		)
	ReviewPolicy.maybe_ask(Save, bool(s._summary["new_best"]) or bool(run["won"]))


static func can_store(s: GameScreen) -> bool:
	return s.started and s._summary.is_empty() and not s.replaying and not s.game.game_over


## Explicit save (leaving the app or the round): replaces whatever round was stored before.
static func store(s: GameScreen) -> void:
	if can_store(s):
		Save.store_resume(s.mode, resume_opts(s), s.game.to_dict(), s.elapsed, s.time_left, s.run_id)


static func autosave(s: GameScreen) -> void:
	if can_store(s):
		Save.autosave_resume(s.mode, resume_opts(s), s.game.to_dict(), s.elapsed, s.time_left, s.run_id)


static func resume_opts(s: GameScreen) -> Dictionary:
	var o := {}
	if s.opts.has("level"):
		o["level"] = int(s.opts["level"])
	if s.mode == "daily" or s.mode == "event":
		o["day"] = s.day
	o["great"] = s.great_pulses
	if s._ad_used:
		o["ad_used"] = 1
	for key in ["duel_seed", "duel_target"]:
		if s.opts.has(key):
			o[key] = int(s.opts[key])
	if s.opts.has("ranked_seed"):
		o["ranked_seed"] = int(s.opts["ranked_seed"])
	return o
