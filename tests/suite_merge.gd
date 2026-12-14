class_name SuiteMerge
extends RefCounted
## Cloud merge: spending, rewards, streaks, quests and the other per-field rules.


func run(t: Object) -> void:
	_spending(t)
	_daily_reward(t)
	_daily_streak(t)
	_quests(t)
	_replays_history_equipped(t)


func _pair() -> Array:
	var a := SaveStore.default_data()
	var b := SaveStore.default_data()
	a["xp"] = 5000
	b["xp"] = 800
	return [a, b]


func _priced_item() -> String:
	for id in Cosmetics.ITEMS:
		if Cosmetics.item(id).has("price"):
			return id
	return ""


func _spending(t: Object) -> void:
	print("[merge: spending]")
	var p := _pair()
	var a: Dictionary = p[0]
	var b: Dictionary = p[1]
	var id := _priced_item()
	var price := int(Cosmetics.item(id)["price"])
	a["inventory"]["coins"] = price + 50
	b["inventory"]["coins"] = price
	t.check(bool(Inventory.buy(b, id, 100)["ok"]), "device B buys a look")
	var m := SaveMerge.merge(a, b)
	t.check(m["inventory"]["owned"].has(id), "bought look is kept")
	t.check(Inventory.coins(m) == 50, "coins spent on the other device are taken off (got %d)" % Inventory.coins(m))
	t.check(Inventory.coins(SaveMerge.merge(m, b)) == 50, "a second merge does not charge again")
	t.check(Inventory.coins(SaveMerge.merge(b, m)) == 50, "same result with swapped arguments")
	a["inventory"]["coins"] = price - 1
	t.check(Inventory.coins(SaveMerge.merge(a, b)) == 0, "coins never go negative")
	a["inventory"]["coins"] = price + 50
	a["inventory"]["owned"][id] = true
	t.check(Inventory.coins(SaveMerge.merge(a, b)) == price + 50, "an item both sides own is not charged twice")


func _daily_reward(t: Object) -> void:
	print("[merge: daily reward]")
	var p := _pair()
	var a: Dictionary = p[0]
	var b: Dictionary = p[1]
	a["rewards"] = {"last_claim_day": 100, "streak": 10, "freezes": 1, "max_day_seen": 100}
	b["rewards"] = {"last_claim_day": 101, "streak": 11, "freezes": 1, "max_day_seen": 101}
	var m := SaveMerge.merge(a, b)
	t.check(not Progression.can_claim_daily(m, 101), "a reward claimed on the other device cannot be claimed again")
	t.check(int(m["rewards"]["streak"]) == 11, "the newer streak wins")
	# a device that did not know the series claims the next day
	b["rewards"] = {"last_claim_day": 101, "streak": 1, "freezes": 0, "max_day_seen": 101}
	m = SaveMerge.merge(a, b)
	t.check(int(m["rewards"]["streak"]) == 11, "a series continued on a fresh device is not lost")
	t.check(int(m["rewards"]["freezes"]) == 1, "freezes follow the series")
	b["rewards"] = {"last_claim_day": 110, "streak": 2, "freezes": 0, "max_day_seen": 110}
	m = SaveMerge.merge(a, b)
	t.check(int(m["rewards"]["streak"]) == 2, "a series broken by a gap stays broken")
	b["rewards"] = {"last_claim_day": 100, "streak": 10, "freezes": 0, "max_day_seen": 130}
	m = SaveMerge.merge(a, b)
	t.check(int(m["rewards"]["freezes"]) == 0, "a freeze used on the same day stays used")
	t.check(int(m["rewards"]["max_day_seen"]) == 130, "clock guard takes the later day")
	t.check(SaveMerge.merge(b, a)["rewards"] == m["rewards"], "reward merge is symmetric")


func _daily_streak(t: Object) -> void:
	print("[merge: daily pulse streak]")
	var p := _pair()
	var a: Dictionary = p[0]
	var b: Dictionary = p[1]
	a["stats"]["daily_streak"] = 6
	a["stats"]["last_daily"] = 200
	b["stats"]["daily_streak"] = 1
	b["stats"]["last_daily"] = 201
	var m := SaveMerge.merge(a, b)
	t.check(int(m["stats"]["last_daily"]) == 201, "latest daily board is remembered")
	t.check(int(m["stats"]["daily_streak"]) == 7, "streak continued on the other device")
	t.check(int(m["stats"]["best_streak"]) == 7, "best streak covers the joined series")
	b["stats"]["last_daily"] = 220
	t.check(int(SaveMerge.merge(a, b)["stats"]["daily_streak"]) == 1, "gap breaks the daily streak")


func _quests(t: Object) -> void:
	print("[merge: quests]")
	var p := _pair()
	var a: Dictionary = p[0]
	var b: Dictionary = p[1]
	Progression.refresh_quests(a, 300)
	Progression.refresh_quests(b, 300)
	a["quests"]["daily"]["items"][0]["progress"] = 1
	b["quests"]["daily"]["items"][0]["progress"] = 2
	b["quests"]["daily"]["items"][0]["claimed"] = true
	b["quests"]["weekly"]["items"][1]["progress"] = 5
	var m := SaveMerge.merge(a, b)
	t.check(int(m["quests"]["daily"]["items"][0]["progress"]) == 2, "best quest progress kept")
	t.check(bool(m["quests"]["daily"]["items"][0]["claimed"]), "a claimed quest stays claimed")
	t.check(int(m["quests"]["weekly"]["items"][1]["progress"]) == 5, "weekly progress kept")
	Progression.refresh_quests(b, 301)
	m = SaveMerge.merge(a, b)
	t.check(int(m["quests"]["daily"]["day"]) == 301, "the newer quest day wins")


func _replays_history_equipped(t: Object) -> void:
	print("[merge: replays, history, equipped]")
	var p := _pair()
	var a: Dictionary = p[0]
	var b: Dictionary = p[1]
	a["replays"]["classic"] = {"seed": 1, "level": 0, "score": 100, "taps": [1]}
	b["replays"]["classic"] = {"seed": 2, "level": 0, "score": 900, "taps": [2]}
	b["replays"]["zen"] = {"seed": 3, "level": 0, "score": 50, "taps": [3]}
	a["inventory"]["history"] = [{"id": "frame_gold", "day": 5, "price": 10}]
	b["inventory"]["history"] = [{"id": "rainbow", "day": 3, "price": 20}]
	a["inventory"]["equipped"]["theme"] = "neon"
	b["inventory"]["equipped"]["theme"] = "sunset"
	var m := SaveMerge.merge(a, b)
	t.check(int(m["replays"]["classic"]["seed"]) == 2, "replay of the better score is kept")
	t.check(m["replays"].has("zen"), "replay from the other side is added")
	var ids: Array = m["inventory"]["history"].map(func(e: Dictionary) -> String: return e["id"])
	t.check(ids == ["rainbow", "frame_gold"], "purchase history united and ordered by day (%s)" % [ids])
	t.check(m["inventory"]["equipped"]["theme"] == "neon", "equipped look follows the save with more xp")
