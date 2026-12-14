class_name Progression
extends RefCounted
## Quests, daily login rewards and seasons. Pure functions over the save dictionary; the caller
## passes the current UTC day number, so everything is deterministic and testable.

const EPOCH_DAY := 20454  # 2026-01-01 (days since 1970-01-01); season 0 starts here
const SEASON_DAYS := 56
const SEASON_TIERS := 30
const SEASON_XP_PER_TIER := 150
const DAILY_REWARD_COINS := [20, 30, 40, 60, 80, 100, 200]
const MAX_FREEZES := 2

# metric: "sum" accumulates over runs, "max" keeps the best single run.
const DAILY_POOL: Array = [
	["d_rounds2", "Play 2 rounds", "rounds", "sum", 2, 15, 1],
	["d_score500", "Score 500 in one round", "score", "max", 500, 20, 1],
	["d_pop30", "Pop 30 stones", "cleared", "sum", 30, 20, 1],
	["d_chain2", "Trigger a chain of 2", "chain", "max", 2, 20, 1],
	["d_chain3", "Trigger a chain of 3", "chain", "max", 3, 40, 2],
	["d_score1000", "Score 1,000 in one round", "score", "max", 1000, 40, 2],
	["d_pop80", "Pop 80 stones", "cleared", "sum", 80, 40, 2],
	["d_special3", "Fire 3 special stones", "specials", "sum", 3, 40, 2],
	["d_chain4", "Trigger a chain of 4", "chain", "max", 4, 70, 3],
	["d_score2000", "Score 2,000 in one round", "score", "max", 2000, 70, 3],
	["d_perfect", "Clear the whole board", "perfect", "sum", 1, 80, 3],
	["d_daily", "Play Daily Pulse", "daily", "sum", 1, 30, 1],
]
const WEEKLY_POOL: Array = [
	["w_rounds15", "Play 15 rounds", "rounds", "sum", 15, 100, 1],
	["w_pop300", "Pop 300 stones", "cleared", "sum", 300, 120, 2],
	["w_chain5", "Trigger a chain of 5", "chain", "max", 5, 150, 3],
	["w_score3000", "Score 3,000 in one round", "score", "max", 3000, 150, 3],
	["w_challenge3", "Win 3 challenges", "challenge", "sum", 3, 120, 2],
	["w_daily5", "Play Daily Pulse on 5 days", "daily", "sum", 5, 150, 2],
	["w_special20", "Fire 20 special stones", "specials", "sum", 20, 120, 2],
	["w_pulses150", "Fire 150 pulses", "pulses", "sum", 150, 100, 1],
]


static func week_number(day: int) -> int:
	return (day - EPOCH_DAY) / 7


# ---- quests ----------------------------------------------------------------------------------


static func _pick(pool: Array, tier: int, rng: PulseRng) -> Array:
	var options: Array = []
	for q in pool:
		if q[6] == tier:
			options.append(q)
	return options[rng.next_int(options.size())]


static func _item(q: Array) -> Dictionary:
	return {"id": q[0], "progress": 0, "claimed": false}


static func refresh_quests(data: Dictionary, day: int) -> void:
	var quests: Dictionary = data["quests"]
	if int(quests["daily"]["day"]) != day:
		var rng := PulseRng.new(day * 31 + 7)
		quests["daily"] = {
			"day": day,
			"items":
			[
				_item(_pick(DAILY_POOL, 1, rng)),
				_item(_pick(DAILY_POOL, 2, rng)),
				_item(_pick(DAILY_POOL, 3, rng))
			]
		}
	var week := week_number(day)
	if int(quests["weekly"]["week"]) != week:
		var rng2 := PulseRng.new(week * 131 + 11)
		quests["weekly"] = {
			"week": week,
			"items":
			[
				_item(_pick(WEEKLY_POOL, 1, rng2)),
				_item(_pick(WEEKLY_POOL, 2, rng2)),
				_item(_pick(WEEKLY_POOL, 3, rng2))
			]
		}


static func quest_def(id: String) -> Array:
	for q in DAILY_POOL + WEEKLY_POOL:
		if q[0] == id:
			return q
	return []


## run: {rounds, score, cleared, chain, specials, perfect, daily, challenge, pulses}
static func apply_run(data: Dictionary, run: Dictionary) -> void:
	for scope in ["daily", "weekly"]:
		for it in data["quests"][scope]["items"]:
			var q := quest_def(it["id"])
			if q.is_empty() or it["claimed"]:
				continue
			var value := int(run.get(q[2], 0))
			if q[3] == "sum":
				it["progress"] = mini(int(q[4]), int(it["progress"]) + value)
			else:
				it["progress"] = mini(int(q[4]), maxi(int(it["progress"]), value))


static func quest_done(it: Dictionary) -> bool:
	var q := quest_def(it["id"])
	return not q.is_empty() and int(it["progress"]) >= int(q[4])


## Returns {ok, coins} and marks the quest as claimed.
static func claim_quest(data: Dictionary, scope: String, index: int) -> Dictionary:
	var items: Array = data["quests"][scope]["items"]
	if index < 0 or index >= items.size():
		return {"ok": false}
	var it: Dictionary = items[index]
	if it["claimed"] or not quest_done(it):
		return {"ok": false}
	it["claimed"] = true
	var coins: int = quest_def(it["id"])[5]
	Inventory.add_coins(data, coins)
	return {"ok": true, "coins": coins}


# ---- daily login reward ---------------------------------------------------------------------------


## The effective day never goes backwards: winding the device clock back gives no new reward.
static func effective_day(data: Dictionary, device_day: int) -> int:
	return maxi(device_day, int(data["rewards"]["max_day_seen"]))


static func can_claim_daily(data: Dictionary, device_day: int) -> bool:
	return int(data["rewards"]["last_claim_day"]) < effective_day(data, device_day)


## Rules: claiming on consecutive days raises the streak. Missing exactly one day is forgiven if a
## streak freeze is available (one freeze is earned for every 7-day streak, at most 2 are kept).
## Any longer gap resets the streak to 1. Reward cycles through 7 values.
static func claim_daily(data: Dictionary, device_day: int) -> Dictionary:
	var rw: Dictionary = data["rewards"]
	var day := effective_day(data, device_day)
	rw["max_day_seen"] = day
	var last: int = rw["last_claim_day"]
	if last >= day:
		return {"ok": false}
	var used_freeze := false
	if last == day - 1:
		rw["streak"] = int(rw["streak"]) + 1
	elif last == day - 2 and int(rw["freezes"]) > 0:
		rw["freezes"] = int(rw["freezes"]) - 1
		rw["streak"] = int(rw["streak"]) + 1
		used_freeze = true
	else:
		rw["streak"] = 1
	var earned_freeze := false
	if int(rw["streak"]) % 7 == 0 and int(rw["freezes"]) < MAX_FREEZES:
		rw["freezes"] = int(rw["freezes"]) + 1
		earned_freeze = true
	rw["last_claim_day"] = day
	var coins: int = DAILY_REWARD_COINS[(int(rw["streak"]) - 1) % DAILY_REWARD_COINS.size()]
	Inventory.add_coins(data, coins)
	return {
		"ok": true,
		"coins": coins,
		"streak": rw["streak"],
		"used_freeze": used_freeze,
		"earned_freeze": earned_freeze
	}


## The coins the next claim on `device_day` would pay (0 if there is nothing to claim).
static func preview_daily(data: Dictionary, device_day: int) -> int:
	var res := claim_daily(data.duplicate(true), device_day)
	return int(res["coins"]) if bool(res["ok"]) else 0


# ---- seasons ------------------------------------------------------------------------------------------

const SEASON_NAMES := ["Neon Dawn", "Deep Tide", "Ember Night", "Frost Pulse"]


static func season_index(day: int) -> int:
	return maxi(0, (day - EPOCH_DAY) / SEASON_DAYS)


static func season_info(day: int) -> Dictionary:
	var idx := season_index(day)
	var start := EPOCH_DAY + idx * SEASON_DAYS
	return {
		"index": idx,
		"id": "s%d" % idx,
		"name": SEASON_NAMES[idx % SEASON_NAMES.size()],
		"start": start,
		"end": start + SEASON_DAYS,
		"days_left": start + SEASON_DAYS - day
	}


static func season_tier(season_xp: int) -> int:
	return mini(SEASON_TIERS, season_xp / SEASON_XP_PER_TIER)


## Free-track reward of a tier: coins every tier, an exclusive item on tiers 10, 20 and 30.
static func season_reward(season_idx: int, tier: int) -> Dictionary:
	var items := Cosmetics.season_set(season_idx)
	var coins := 20 + tier * 2
	var item := ""
	match tier:
		10:
			item = items[0]
		20:
			item = items[1]
		30:
			item = items[2]
	return {"coins": coins, "item": item}


## Premium track: more coins on every tier and one exclusive frame on the last one. Cosmetic only.
static func premium_reward(season_idx: int, tier: int) -> Dictionary:
	var item := ""
	if tier == SEASON_TIERS:
		item = "premium_" + ["a", "b", "c", "d"][season_idx % 4]
	return {"coins": 10 + tier, "item": item}


static func ensure_season(data: Dictionary, day: int) -> void:
	var info := season_info(day)
	if data["season"]["id"] == info["id"]:
		return
	# rewards that were reached but not collected are paid out when a season ends
	var old_id := String(data["season"]["id"])
	if old_id.begins_with("s") and old_id.substr(1).is_valid_int() and old_id.substr(1).to_int() < int(info["index"]):
		for tier in range(1, season_tier(int(data["season"]["xp"])) + 1):
			_pay_tier(data, old_id.substr(1).to_int(), tier)
	data["season"] = {"id": info["id"], "xp": 0, "claimed": {}}


## Pays whatever of a tier is still open: the free reward, and the premium one for owners of the season pass.
## Returns {ok, coins, item, premium_item}.
static func _pay_tier(data: Dictionary, season_idx: int, tier: int) -> Dictionary:
	var claimed: Dictionary = data["season"]["claimed"]
	var out := {"ok": false, "coins": 0, "item": "", "premium_item": ""}
	var tracks := [["", season_reward(season_idx, tier), "item"]]
	if PurchaseService.owns(data, "season_pass"):
		tracks.append(["p", premium_reward(season_idx, tier), "premium_item"])
	for track in tracks:
		var key: String = track[0] + str(tier)
		if claimed.has(key):
			continue
		var rw: Dictionary = track[1]
		claimed[key] = true
		out["ok"] = true
		out["coins"] += int(rw["coins"])
		Inventory.add_coins(data, int(rw["coins"]))
		if rw["item"] != "":
			out[track[2]] = rw["item"]
			Inventory.grant(data, rw["item"])
	return out


## Number of rewards (free and premium) that can be claimed right now.
static func claimable_count(data: Dictionary) -> int:
	var n := 0
	for tier in range(1, season_tier(int(data["season"]["xp"])) + 1):
		if not data["season"]["claimed"].has(str(tier)):
			n += 1
		if PurchaseService.owns(data, "season_pass") and not data["season"]["claimed"].has("p%d" % tier):
			n += 1
	return n


static func add_season_xp(data: Dictionary, day: int, xp: int) -> void:
	ensure_season(data, day)
	data["season"]["xp"] = int(data["season"]["xp"]) + maxi(0, xp)


static func claim_season_tier(data: Dictionary, device_day: int, tier: int) -> Dictionary:
	var day := effective_day(data, device_day)
	ensure_season(data, day)
	if tier < 1 or tier > SEASON_TIERS or tier > season_tier(int(data["season"]["xp"])):
		return {"ok": false}
	return _pay_tier(data, season_index(day), tier)
