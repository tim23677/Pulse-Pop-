class_name SuiteEvents
extends RefCounted
## Offline events, shop history and the challenge chapters.

const TMP := "user://test_events.dat"
const DAY := 20700


func run(t: Object) -> void:
	print("[events]")
	_definitions(t)
	_rewards(t)
	_history(t)
	for suffix in ["", ".bak", ".tmp", ".corrupt", ".future"]:
		DirAccess.remove_absolute(TMP + suffix)


func _definitions(t: Object) -> void:
	for kind in Events.KINDS:
		# the seasonal event only exists at its time of year, so it is checked on a winter day
		var day := DAY if kind != "seasonal" else int(Time.get_unix_time_from_datetime_string("2026-12-14") / 86400)
		var now := Events.current(kind, day)
		t.check(now == Events.current(kind, day), "%s event is deterministic" % kind)
		var later := Events.current(kind, day + Events.days_left(kind, day))
		t.check(later["id"] != now["id"], "%s event changes when its time is over" % kind)
		t.check(
			Events.current(kind, day + Events.days_left(kind, day) - 1)["id"] == now["id"],
			"%s event lasts until then" % kind
		)
	for number in Events.WEEKLY.size() + Bosses.COUNT:
		var kind := "weekly" if number < Events.WEEKLY.size() else "monthly"
		var level := Events.get_event(kind, number)
		var goal := func(g: PulseGame) -> bool: return Challenges.goal_met(level, g)
		var progress := func(g: PulseGame) -> float: return float(Challenges.progress(level, g))
		var found := PulseBots.search(int(level["seed"]), level["cfg"], goal, progress, 30)
		t.check(not found.is_empty(), "%s event %d can be won" % [kind, number])


func _run_of(event: Dictionary, won: bool, stars: int = 2) -> Dictionary:
	return {
		"mode": "event",
		"event": event["id"],
		"event_kind": event["kind"],
		"score": 100,
		"pulses": 5,
		"cleared": 5,
		"chain": 1,
		"duration": 20.0,
		"won": won,
		"stars": stars,
		"today": DAY
	}


func _rewards(t: Object) -> void:
	var s := SaveStore.new()
	s.path = TMP
	DirAccess.remove_absolute(TMP)
	s.load_data()
	var weekly := Events.current("weekly", DAY)
	var lost := s.record_run(_run_of(weekly, false, 0))
	t.check(int(lost["event_coins"]) == 0 and s.data["events"].is_empty(), "no reward for a loss")
	var first := s.record_run(_run_of(weekly, true))
	t.check(int(first["event_coins"]) == 150, "winning the weekly event pays its reward")
	var again := s.record_run(_run_of(weekly, true, 3))
	t.check(int(again["event_coins"]) == 0, "an event pays only once")
	t.check(int(s.data["events"][weekly["id"]]) == 3, "the better star rating is kept")
	var old := Events.get_event("weekly", Events.period("weekly", DAY) - 1)
	var stale := s.record_run(_run_of(old, true))
	t.check(int(stale["event_coins"]) == 0, "an event that is over pays nothing")
	s.data["events"]["bogus"] = 9
	s.save()
	var s2 := SaveStore.new()
	s2.path = TMP
	s2.load_data()
	t.check(
		int(s2.data["events"].get(weekly["id"], 0)) == 3 and not s2.data["events"].has("bogus"),
		"event results survive loading, unknown keys are dropped"
	)
	var other := SaveStore.default_data()
	other["events"] = {"m3": 1}
	var merged := SaveMerge.merge(s2.data, other)
	t.check(merged["events"].has("m3") and merged["events"].has(weekly["id"]), "cloud merge keeps both")
	s.free()
	s2.free()


func _history(t: Object) -> void:
	var d := SaveStore.default_data()
	d["inventory"]["coins"] = 1000
	Inventory.buy(d, "ember", DAY)
	Inventory.buy(d, "ember", DAY)
	var history: Array = d["inventory"]["history"]
	t.check(
		history.size() == 1 and history[0]["id"] == "ember" and int(history[0]["price"]) == 300,
		"a purchase is listed once with its price"
	)
