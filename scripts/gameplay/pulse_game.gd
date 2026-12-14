class_name PulseGame
extends RefCounted
## Deterministic rules core of Pulse Pop. No nodes, no rendering, no globals.
## Every rule is documented in docs/GAMEPLAY_RULES.md. Given the same seed, config and
## sequence of taps (and undos) the game always produces exactly the same events and score.

const SIZE := 7
const CELLS := 49
const EMPTY := -1
const MAX_COLORS := 6
const MIN_GROUP := 3
const PERFECT_BONUS := 500
const MAX_CHAIN := 64
const MAX_HISTORY := 5
## up, right, down, left as (row, col) deltas. The order is part of the rules.
const DIRS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]

# Special stone kinds (stored in `special`, parallel to `grid`).
const NONE := 0
const BOMB := 1
const BOLT_H := 2  # clears its row when popped
const BOLT_V := 3  # clears its column when popped
const MULT := 4  # +1 to the multiplier of the popping round
const CHAMELEON := 5  # changes colour at the end of every pulse
const MAGNET := 6  # never slides; pulls same-colour stones two cells away next to it
const PRISM := 7  # joins the neighbouring colour that gives it the biggest group
const NOVA := 8  # when popped clears every stone within `nova_radius` (diamond shape)
const TIME := 9  # when popped refunds one pulse and adds seconds in Time Attack
const FREEZE := 10  # when popped the next spawn is skipped (the board is never left empty)
const GRAVITY := 11  # when popped pulls stones within GRAVITY_RANGE cells towards its cell
const MAX_SPECIAL := 11
const GRAVITY_RANGE := 2
const TIME_SECONDS := 3.0
const MAX_FREEZE_CHARGES := 2
## Special stones introduced with rules version 2. Their spawn weights live in `special_weights2`
## so that configurations that do not mention them (challenges, stored replays) behave exactly as before.
const RULES_VERSION := 2
const NEW_SPECIAL_WEIGHTS: Array = [2, 1, 1, 1, 2]  # prism, nova, time, freeze, gravity
const MAX_LOG := 20000
const MAX_SCORE := 1000000000

var grid := PackedInt32Array()
var special := PackedInt32Array()
var initial_seed := 0
var rng: PulseRng
var cfg: Dictionary = {}
var score := 0
var pulses_left := 0
var pulses_used := 0
var best_chain := 0
var total_cleared := 0
var groups_cleared := 0
var cleared_by_color: Array[int] = [0, 0, 0, 0, 0, 0]
var specials_triggered := 0
var perfect_clears := 0
var undo_charges := 0
## Freeze stones popped but not yet spent: each one skips one spawn.
var freeze_charges := 0
## Seconds earned from Time stones during the whole run (the UI adds them to the Time Attack clock).
var time_earned := 0.0
var best_pulse := 0
## chain_hist[n] = pulses whose chain reached n (index 6 means 6 or more).
var chain_hist: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var game_over := false
var over_reason := ""
## Every accepted action: cell index of a valid pulse, or -1 for an undo. Replayable by a server.
var tap_log: Array[int] = []
var _history: Array[Dictionary] = []


static func default_config() -> Dictionary:
	return {
		"range": 4,  # how far a pulse travels along each of the four rays
		"pulses": 14,  # pulses available at the start
		"spawn": 3,  # new stones after every pulse
		"colors": 5,  # number of colours in play (3..6)
		"fill": 26,  # stones on the starting board
		"ramp": false,  # Endless: more colours and spawns as the run goes on
		"bonus": true,  # chains of 2+ refund pulses
		"undo": 1,  # undo charges at the start
		"special_rate": 8,  # percent of spawned stones that are special
		"special_after": 2,  # no specials during the first N pulses
		"special_weights": [3, 2, 2, 2, 2],  # bomb, bolt, multiplier, chameleon, magnet
		"special_weights2": [0, 0, 0, 0, 0],  # prism, nova, time, freeze, gravity (rules version 2)
		"bomb_radius": 1,
		"nova_radius": 2,
		"ramp_speed": 1,  # how fast `ramp` adds colours and spawns (Survival uses 2)
	}


## Returns a complete, valid configuration built from untrusted input. Unknown keys are dropped, numbers are
## clamped, wrong types fall back to the default. Used for stored games, replays and anything from a server.
static func sanitize_config(src: Variant) -> Dictionary:
	var out := default_config()
	if not (src is Dictionary):
		return out
	var limits := {
		"range": [1, 6],
		"pulses": [1, 9999],
		"spawn": [0, 8],
		"colors": [3, 6],
		"fill": [0, 40],
		"undo": [0, 20],
		"special_rate": [0, 100],
		"special_after": [0, 10000],
		"bomb_radius": [1, 3],
		"nova_radius": [1, 4],
		"ramp_speed": [1, 4]
	}
	for k in limits:
		if src.has(k) and typeof(src[k]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(src[k])):
			out[k] = clampi(int(src[k]), int(limits[k][0]), int(limits[k][1]))
	for k in ["ramp", "bonus"]:
		if src.has(k) and typeof(src[k]) == TYPE_BOOL:
			out[k] = src[k]
	for k in ["special_weights", "special_weights2"]:
		var w: Variant = src.get(k)
		if w is Array and w.size() == 5:
			var ok := true
			var clean: Array = []
			for v in w:
				if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)):
					clean.append(clampi(int(v), 0, 100))
				else:
					ok = false
			if ok:
				out[k] = clean
	return out


static func cell_index(row: int, col: int) -> int:
	return row * SIZE + col


static func in_bounds(row: int, col: int) -> bool:
	return row >= 0 and row < SIZE and col >= 0 and col < SIZE


func setup(seed_value: int, config: Dictionary = {}) -> void:
	initial_seed = seed_value
	cfg = sanitize_config(config)
	rng = PulseRng.new(seed_value)
	grid.resize(CELLS)
	grid.fill(EMPTY)
	special.resize(CELLS)
	special.fill(NONE)
	score = 0
	pulses_left = int(cfg["pulses"])
	pulses_used = 0
	best_chain = 0
	total_cleared = 0
	groups_cleared = 0
	cleared_by_color = [0, 0, 0, 0, 0, 0]
	specials_triggered = 0
	perfect_clears = 0
	undo_charges = int(cfg["undo"])
	freeze_charges = 0
	time_earned = 0.0
	best_pulse = 0
	chain_hist = [0, 0, 0, 0, 0, 0, 0]
	game_over = false
	over_reason = ""
	tap_log = []
	_history = []
	var placed := 0
	while placed < int(cfg["fill"]):
		var cell := _random_empty()
		if cell < 0:
			break
		grid[cell] = _safe_color(cell)
		placed += 1


## Re-plays a recorded action list (cell indices, -1 = undo) on a fresh game. Used by tests and
## by the server-side score check (which implements the same rules).
static func replay(seed_value: int, config: Dictionary, log: Array) -> PulseGame:
	var g := PulseGame.new()
	g.setup(seed_value, config)
	for entry in log:
		var a := int(entry)
		if a == -1:
			g.undo()
		else:
			g.apply_pulse(a / SIZE, a % SIZE)
	return g


func clone() -> PulseGame:
	var g := PulseGame.new()
	g.grid = grid.duplicate()
	g.special = special.duplicate()
	g.rng = rng.clone()
	g.cfg = cfg
	g.score = score
	g.pulses_left = pulses_left
	g.pulses_used = pulses_used
	g.best_chain = best_chain
	g.total_cleared = total_cleared
	g.groups_cleared = groups_cleared
	g.cleared_by_color = cleared_by_color.duplicate()
	g.specials_triggered = specials_triggered
	g.perfect_clears = perfect_clears
	g.undo_charges = undo_charges
	g.freeze_charges = freeze_charges
	g.time_earned = time_earned
	g.best_pulse = best_pulse
	g.chain_hist = chain_hist.duplicate()
	g.tap_log = tap_log.duplicate()
	g.game_over = game_over
	g.over_reason = over_reason
	return g


# ---- state save / restore / undo ---------------------------------------------------------


## JSON-safe snapshot of the complete game state (the rng state is a string because JSON
## numbers lose precision above 2^53).
func to_dict() -> Dictionary:
	return {
		"grid": Array(grid),
		"special": Array(special),
		"rng": str(rng.state if rng != null else 1),
		"cfg": cfg,
		"score": score,
		"pulses_left": pulses_left,
		"pulses_used": pulses_used,
		"best_chain": best_chain,
		"total_cleared": total_cleared,
		"groups_cleared": groups_cleared,
		"cleared_by_color": cleared_by_color.duplicate(),
		"specials_triggered": specials_triggered,
		"perfect_clears": perfect_clears,
		"undo_charges": undo_charges,
		"freeze_charges": freeze_charges,
		"time_earned": time_earned,
		"best_pulse": best_pulse,
		"chain_hist": chain_hist.duplicate(),
		"game_over": game_over,
		"over_reason": over_reason,
		"tap_log": tap_log,
		"rules": RULES_VERSION,
		"seed": initial_seed,
	}


## Reads a number from untrusted data. Returns `fallback` for missing values and wrong types.
static func _num(d: Dictionary, key: String, lo: int, hi: int, fallback: int = 0) -> int:
	var v: Variant = d.get(key)
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(v)):
		return clampi(int(v), lo, hi)
	return fallback


## Restores a state produced by to_dict(). The data may come from a damaged or edited file, so every
## field is type-checked and range-checked first. Returns false (and leaves the game untouched)
## if the data is malformed or describes an impossible board.
func from_dict(d: Dictionary) -> bool:
	if not (d.get("grid") is Array and d.get("special") is Array and d.get("cfg") is Dictionary):
		return false
	if d["grid"].size() != CELLS or d["special"].size() != CELLS or not (d.get("rng") is String):
		return false
	var g := PackedInt32Array()
	var s := PackedInt32Array()
	for i in CELLS:
		var gv: Variant = d["grid"][i]
		var sv: Variant = d["special"][i]
		if not (typeof(gv) in [TYPE_INT, TYPE_FLOAT] and typeof(sv) in [TYPE_INT, TYPE_FLOAT]):
			return false
		var v := int(gv)
		var sp := int(sv)
		if (
			v < EMPTY
			or v >= MAX_COLORS
			or sp < NONE
			or sp > MAX_SPECIAL
			or (v == EMPTY and sp != NONE)
		):
			return false
		g.append(v)
		s.append(sp)
	var rng_text: String = d["rng"]
	if not rng_text.is_valid_int() or _num(d, "rules", 0, 100000, 1) > RULES_VERSION:
		return false
	var log_in: Variant = d.get("tap_log", [])
	var new_log: Array[int] = []
	if not (log_in is Array) or log_in.size() > MAX_LOG:
		return false
	for v in log_in:
		if not (typeof(v) in [TYPE_INT, TYPE_FLOAT]) or int(v) < -1 or int(v) >= CELLS:
			return false
		new_log.append(int(v))
	var new_cbc: Array[int] = [0, 0, 0, 0, 0, 0]
	var cbc: Variant = d.get("cleared_by_color", [])
	if cbc is Array:
		for i in mini(6, cbc.size()):
			if typeof(cbc[i]) in [TYPE_INT, TYPE_FLOAT]:
				new_cbc[i] = clampi(int(cbc[i]), 0, MAX_SCORE)
	var new_hist: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var hist: Variant = d.get("chain_hist", [])
	if hist is Array:
		for i in mini(7, hist.size()):
			if typeof(hist[i]) in [TYPE_INT, TYPE_FLOAT]:
				new_hist[i] = clampi(int(hist[i]), 0, MAX_SCORE)
	var seed_probe := PulseRng.new(1)
	seed_probe.state = rng_text.to_int()
	cfg = sanitize_config(d["cfg"])
	grid = g
	special = s
	rng = seed_probe
	score = _num(d, "score", 0, MAX_SCORE)
	pulses_left = _num(d, "pulses_left", 0, 99999)
	pulses_used = _num(d, "pulses_used", 0, 99999)
	best_chain = _num(d, "best_chain", 0, MAX_CHAIN)
	total_cleared = _num(d, "total_cleared", 0, MAX_SCORE)
	groups_cleared = _num(d, "groups_cleared", 0, MAX_SCORE)
	cleared_by_color = new_cbc
	specials_triggered = _num(d, "specials_triggered", 0, MAX_SCORE)
	perfect_clears = _num(d, "perfect_clears", 0, MAX_SCORE)
	undo_charges = _num(d, "undo_charges", 0, 99)
	freeze_charges = _num(d, "freeze_charges", 0, MAX_FREEZE_CHARGES)
	var te: Variant = d.get("time_earned", 0.0)
	time_earned = (
		clampf(float(te), 0.0, 100000.0)
		if typeof(te) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(te))
		else 0.0
	)
	best_pulse = _num(d, "best_pulse", 0, MAX_SCORE)
	chain_hist = new_hist
	game_over = typeof(d.get("game_over")) == TYPE_BOOL and d["game_over"]
	var reason: Variant = d.get("over_reason", "")
	over_reason = reason if reason is String and reason in ["", "out_of_pulses", "stuck"] else ""
	tap_log = new_log
	initial_seed = _num(d, "seed", 0, 2147483647)
	_history = []
	return true


## True if a pulse of this session can be taken back, whether or not a charge is left.
func has_history() -> bool:
	return not _history.is_empty() and not game_over


func can_undo() -> bool:
	return undo_charges > 0 and not _history.is_empty() and not game_over


## Reverts the last valid pulse, spending one undo charge. Returns false if not possible.
func undo() -> bool:
	if not can_undo():
		return false
	var charges := undo_charges - 1
	var saved_log := tap_log.duplicate()
	var hist := _history.duplicate()
	var prev: Dictionary = hist.pop_back()
	if not from_dict(prev):
		return false
	_history = hist
	undo_charges = charges
	tap_log = saved_log
	tap_log.append(-1)
	return true


func add_undo_charges(n: int) -> void:
	undo_charges += maxi(0, n)


# ---- queries -------------------------------------------------------------------------------------


func get_cell(row: int, col: int) -> int:
	return grid[row * SIZE + col]


func get_special(row: int, col: int) -> int:
	return special[row * SIZE + col]


func set_cell(row: int, col: int, color: int, kind: int = NONE) -> void:
	grid[row * SIZE + col] = color
	special[row * SIZE + col] = kind if color != EMPTY else NONE


func stone_count() -> int:
	var n := 0
	for v in grid:
		if v != EMPTY:
			n += 1
	return n


func _movable(cell: int) -> bool:
	return grid[cell] != EMPTY and special[cell] != MAGNET


## True if a pulse at (row, col) would move at least one stone.
## A stone moves exactly when the cell right in front of it (towards the origin) is empty.
func would_move(row: int, col: int) -> bool:
	if not in_bounds(row, col):
		return false
	var range_len: int = cfg["range"]
	for d in DIRS:
		for k in range(1, range_len + 1):
			var r := row + d.x * k
			var c := col + d.y * k
			if not in_bounds(r, c):
				break
			if not _movable(r * SIZE + c):
				continue
			if grid[(row + d.x * (k - 1)) * SIZE + col + d.y * (k - 1)] == EMPTY:
				return true
	return false


func valid_pulses() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in SIZE:
		for c in SIZE:
			if would_move(r, c):
				out.append(Vector2i(r, c))
	return out


## Cells whose stones a pulse at (row, col) would move, and where they end up (preview, no changes).
func preview_moves(row: int, col: int) -> Array[Dictionary]:
	var probe := clone()
	var events: Array = []
	probe._slide(row, col, int(cfg["range"]), events)
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == "move":
			out.append({"from": e["from"], "to": e["to"]})
	return out


## Best immediate move judged by what the player can see, or (-1, -1) if none. Only the part of a pulse before
## new stones spawn is evaluated, so the random state is never used. Ties go to the board with more same-colour
## neighbours left over, then to the first cell.
func suggest() -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_value := -1
	for m in valid_pulses():
		var probe := clone()
		var events: Array = []
		probe._slide(m.x, m.y, int(cfg["range"]), events)
		probe._magnet_pull(events)
		probe._resolve(events, true)
		var gain := probe.score - score
		if probe.stone_count() == 0:
			gain += PERFECT_BONUS
		# 1000 keeps the tie-break (at most 84 neighbour pairs) below one point
		var value := (gain + (probe.pulses_left - pulses_left) * 40) * 1000 + probe._neighbour_pairs()
		if value > best_value:
			best_value = value
			best = m
	return best


func _neighbour_pairs() -> int:
	var n := 0
	for cell in CELLS:
		if grid[cell] == EMPTY:
			continue
		if cell % SIZE < SIZE - 1 and grid[cell + 1] == grid[cell]:
			n += 1
		if cell < CELLS - SIZE and grid[cell + SIZE] == grid[cell]:
			n += 1
	return n


# ---- the pulse ---------------------------------------------------------------------------------------


## Fires a pulse. Returns {valid, events, gained, game_over, chain}.
## An invalid pulse (nothing would move) costs nothing and changes nothing.
func apply_pulse(row: int, col: int) -> Dictionary:
	if game_over or not would_move(row, col):
		return {"valid": false, "events": [], "gained": 0, "game_over": game_over, "chain": 0}
	_history.append(_snapshot())
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
	tap_log.append(row * SIZE + col)
	var events: Array = []
	var before := score
	events.append({"type": "wave", "cell": Vector2i(row, col), "range": int(cfg["range"])})
	_slide(row, col, int(cfg["range"]), events)
	_magnet_pull(events)
	pulses_used += 1
	pulses_left -= 1
	var time_before := time_earned
	var chain := _resolve(events, true)
	if stone_count() == 0:
		score += PERFECT_BONUS
		perfect_clears += 1
		events.append({"type": "perfect", "points": PERFECT_BONUS})
	_spawn(events)
	chain = maxi(chain, _resolve(events, false))
	if _cycle_chameleons(events):
		chain = maxi(chain, _resolve(events))
	if time_earned > time_before:
		events.append({"type": "time", "seconds": time_earned - time_before, "pulses": 0})
	chain_hist[mini(chain, 6)] += 1
	best_pulse = maxi(best_pulse, score - before)
	if pulses_left <= 0:
		game_over = true
		over_reason = "out_of_pulses"
	elif valid_pulses().is_empty():
		game_over = true
		over_reason = "stuck"
	if game_over:
		events.append({"type": "game_over", "reason": over_reason})
	return {
		"valid": true,
		"events": events,
		"gained": score - before,
		"game_over": game_over,
		"chain": chain,
		"summary": summarize(events)
	}


## Condenses the events of one pulse into numbers for the combo breakdown shown after a pulse.
static func summarize(events: Array) -> Dictionary:
	var out := {
		"groups": 0,
		"stones": 0,
		"chain": 0,
		"best_group": 0,
		"mult": 1,
		"specials": 0,
		"bonus_pulses": 0,
		"perfect": false,
		"seconds": 0.0,
		"points": 0,
		"frozen": false
	}
	for e in events:
		match String(e["type"]):
			"clear":
				out["groups"] += 1
				out["stones"] += e["cells"].size()
				out["chain"] = maxi(out["chain"], int(e["chain"]))
				out["best_group"] = maxi(out["best_group"], e["cells"].size())
				out["mult"] = maxi(out["mult"], int(e["mult"]))
				out["points"] += int(e["points"])
			"blast":
				out["specials"] += 1
				out["stones"] += e["cells"].size()
				out["points"] += int(e["points"])
			"bonus":
				out["bonus_pulses"] += int(e["pulses"])
			"perfect":
				out["perfect"] = true
				out["points"] += int(e["points"])
			"time":
				out["seconds"] += float(e["seconds"])
			"freeze":
				out["frozen"] = true
	return out


func _snapshot() -> Dictionary:
	var d := to_dict()
	d["tap_log"] = []
	return d


## Moves every movable stone within `range_len` of the origin along the four rays towards the
## origin until it hits another stone (or the origin cell if that is occupied). Rays are
## processed in DIRS order, nearest stone first. Returns the number of stones moved.
func _slide(row: int, col: int, range_len: int, events: Array, echo: bool = false) -> int:
	var moved := 0
	for d in DIRS:
		for k in range(1, range_len + 1):
			var r := row + d.x * k
			var c := col + d.y * k
			if not in_bounds(r, c):
				break
			var from := r * SIZE + c
			if not _movable(from):
				continue
			var dest := k
			while (
				dest > 0 and grid[(row + d.x * (dest - 1)) * SIZE + col + d.y * (dest - 1)] == EMPTY
			):
				dest -= 1
			if dest < k:
				var tr := row + d.x * dest
				var tc := col + d.y * dest
				_move_stone(from, tr * SIZE + tc)
				events.append(
					{
						"type": "move",
						"from": Vector2i(r, c),
						"to": Vector2i(tr, tc),
						"color": grid[tr * SIZE + tc],
						"special": special[tr * SIZE + tc],
						"echo": echo
					}
				)
				moved += 1
	return moved


func _move_stone(from: int, to: int) -> void:
	grid[to] = grid[from]
	special[to] = special[from]
	grid[from] = EMPTY
	special[from] = NONE


## Each magnet pulls a stone of its own colour from two cells away into the free cell next to it.
func _magnet_pull(events: Array) -> void:
	for cell in CELLS:
		if special[cell] != MAGNET:
			continue
		var r := cell / SIZE
		var c := cell % SIZE
		for d in DIRS:
			var r1 := r + d.x
			var c1 := c + d.y
			var r2 := r + d.x * 2
			var c2 := c + d.y * 2
			if not in_bounds(r2, c2) or grid[r1 * SIZE + c1] != EMPTY:
				continue
			var far := r2 * SIZE + c2
			if grid[far] == grid[cell] and special[far] != MAGNET:
				_move_stone(far, r1 * SIZE + c1)
				events.append(
					{
						"type": "move",
						"from": Vector2i(r2, c2),
						"to": Vector2i(r1, c1),
						"color": grid[r1 * SIZE + c1],
						"special": special[r1 * SIZE + c1],
						"echo": true,
						"magnet": Vector2i(r, c)
					}
				)


## Finds all connected same-colour groups of at least MIN_GROUP stones (row-major scan order).
func find_groups() -> Array:
	var seen := PackedByteArray()
	seen.resize(CELLS)
	var groups: Array = []
	for start in CELLS:
		if grid[start] == EMPTY or seen[start] == 1:
			continue
		var color := grid[start]
		var members := PackedInt32Array()
		var stack: Array[int] = [start]
		seen[start] = 1
		while not stack.is_empty():
			var cur: int = stack.pop_back()
			members.append(cur)
			var r := cur / SIZE
			var c := cur % SIZE
			for d in DIRS:
				var nr := r + d.x
				var nc := c + d.y
				if not in_bounds(nr, nc):
					continue
				var ni := nr * SIZE + nc
				if seen[ni] == 0 and grid[ni] == color:
					seen[ni] = 1
					stack.append(ni)
		if members.size() >= MIN_GROUP:
			members.sort()
			groups.append(members)
	return groups


func group_size_at(cell: int) -> int:
	var color := grid[cell]
	if color == EMPTY:
		return 0
	var seen := PackedByteArray()
	seen.resize(CELLS)
	var stack: Array[int] = [cell]
	seen[cell] = 1
	var n := 0
	while not stack.is_empty():
		var cur: int = stack.pop_back()
		n += 1
		var r := cur / SIZE
		var c := cur % SIZE
		for d in DIRS:
			var nr := r + d.x
			var nc := c + d.y
			if not in_bounds(nr, nc):
				continue
			var ni := nr * SIZE + nc
			if seen[ni] == 0 and grid[ni] == color:
				seen[ni] = 1
				stack.append(ni)
	return n


## Clears groups repeatedly until the board is stable. Every round after the first is one
## chain level. The round multiplier is the chain level plus one per multiplier stone popped in
## that round. Special stones inside a popping group fire once (bombs, bolts), possibly
## triggering further special stones they remove. Returns the chain length.
func _resolve(events: Array, adopt_prism: bool = true) -> int:
	var chain := 0
	while chain < MAX_CHAIN:
		if adopt_prism:
			_prism_adopt(events)
		var groups := find_groups()
		if groups.is_empty():
			break
		chain += 1
		var cleared := {}
		var group_cells: Array = []
		var queue: Array[int] = []
		for g in groups:
			for cell in g:
				cleared[cell] = true
				if special[cell] != NONE:
					queue.append(cell)
		var mult_bonus := 0
		var blasts: Array[Dictionary] = []
		var gravity_origins: Array[int] = []
		var qi := 0
		while qi < queue.size():
			var origin: int = queue[qi]
			qi += 1
			var kind := special[origin]
			var r := origin / SIZE
			var c := origin % SIZE
			var targets: Array[int] = []
			match kind:
				BOMB:
					var rad: int = cfg["bomb_radius"]
					for dr in range(-rad, rad + 1):
						for dc in range(-rad, rad + 1):
							if in_bounds(r + dr, c + dc):
								targets.append((r + dr) * SIZE + c + dc)
				BOLT_H:
					for cc in SIZE:
						targets.append(r * SIZE + cc)
				BOLT_V:
					for rr in SIZE:
						targets.append(rr * SIZE + c)
				MULT:
					mult_bonus += 1
				NOVA:
					var nr: int = cfg["nova_radius"]
					for dr in range(-nr, nr + 1):
						for dc in range(-nr, nr + 1):
							if absi(dr) + absi(dc) <= nr and in_bounds(r + dr, c + dc):
								targets.append((r + dr) * SIZE + c + dc)
				TIME:
					pulses_left += 1
					time_earned += TIME_SECONDS
				FREEZE:
					freeze_charges = mini(MAX_FREEZE_CHARGES, freeze_charges + 1)
				GRAVITY:
					gravity_origins.append(origin)
			specials_triggered += 1
			var newly: Array[int] = []
			for t in targets:
				if grid[t] != EMPTY and not cleared.has(t):
					cleared[t] = true
					newly.append(t)
					if special[t] != NONE:
						queue.append(t)
			blasts.append({"kind": kind, "origin": origin, "cells": newly})
		var mult := chain + mult_bonus
		var removed: Array[int] = []
		for g in groups:
			var n: int = g.size()
			var color := grid[g[0]]
			var points := 10 * n * (n - 2) * mult
			score += points
			total_cleared += n
			groups_cleared += 1
			cleared_by_color[color] += n
			var cells: Array[Vector2i] = []
			var spec_cells: Array[Dictionary] = []
			for cell in g:
				cells.append(Vector2i(cell / SIZE, cell % SIZE))
				if special[cell] != NONE:
					spec_cells.append(
						{"cell": Vector2i(cell / SIZE, cell % SIZE), "kind": special[cell]}
					)
				removed.append(cell)
			group_cells.append(g)
			events.append(
				{
					"type": "clear",
					"cells": cells,
					"color": color,
					"points": points,
					"chain": chain,
					"mult": mult,
					"specials": spec_cells
				}
			)
		for b in blasts:
			if b["kind"] == MULT:
				var oc: int = b["origin"]
				events.append(
					{
						"type": "blast",
						"kind": MULT,
						"cell": Vector2i(oc / SIZE, oc % SIZE),
						"cells": [],
						"colors": [],
						"points": 0,
						"chain": chain,
						"mult": mult
					}
				)
				continue
			var cells: Array[Vector2i] = []
			var colors: Array[int] = []
			var pts := 0
			for t in b["cells"]:
				cells.append(Vector2i(t / SIZE, t % SIZE))
				colors.append(grid[t])
				cleared_by_color[grid[t]] += 1
				total_cleared += 1
				pts += 10 * mult
				removed.append(t)
			score += pts
			var oc: int = b["origin"]
			events.append(
				{
					"type": "blast",
					"kind": b["kind"],
					"cell": Vector2i(oc / SIZE, oc % SIZE),
					"cells": cells,
					"colors": colors,
					"points": pts,
					"chain": chain,
					"mult": mult
				}
			)
		for cell in removed:
			grid[cell] = EMPTY
			special[cell] = NONE
		removed.sort()
		# Echo: every emptied cell pulls its direct neighbours in (range 1).
		for cell in removed:
			_slide(cell / SIZE, cell % SIZE, 1, events, true)
		gravity_origins.sort()
		for origin in gravity_origins:
			_slide(origin / SIZE, origin % SIZE, GRAVITY_RANGE, events, true)
	if chain > best_chain:
		best_chain = chain
	if chain >= 2 and bool(cfg["bonus"]):
		var bonus := 1 if chain < 4 else 2
		pulses_left += bonus
		events.append({"type": "bonus", "pulses": bonus, "chain": chain})
	return chain


## Prism stones that are not part of a group yet take the neighbouring colour that gives them the largest
## group (at least MIN_GROUP). Ties go to the lower colour index, stones are handled in cell order.
func _prism_adopt(events: Array) -> void:
	for cell in CELLS:
		if special[cell] != PRISM or grid[cell] == EMPTY or group_size_at(cell) >= MIN_GROUP:
			continue
		var own := grid[cell]
		var r := cell / SIZE
		var c := cell % SIZE
		var candidates: Array[int] = []
		for d in DIRS:
			var nr := r + d.x
			var nc := c + d.y
			if in_bounds(nr, nc):
				var nv := grid[nr * SIZE + nc]
				if nv != EMPTY and not candidates.has(nv):
					candidates.append(nv)
		candidates.sort()
		var best_color := own
		var best_size := 0
		for col in candidates:
			grid[cell] = col
			var n := group_size_at(cell)
			if n >= MIN_GROUP and n > best_size:
				best_size = n
				best_color = col
		grid[cell] = best_color
		if best_color != own:
			events.append(
				{"type": "recolor", "cell": Vector2i(r, c), "color": best_color, "prism": true}
			)


## Chameleon stones step to the next colour at the end of every pulse (after spawning, so the
## player always sees the colour they will have on their next move). Returns true if any changed.
func _cycle_chameleons(events: Array) -> bool:
	var n := _color_count()
	var changed := false
	for cell in CELLS:
		if special[cell] == CHAMELEON and grid[cell] != EMPTY:
			grid[cell] = (grid[cell] + 1) % n
			changed = true
			events.append(
				{"type": "recolor", "cell": Vector2i(cell / SIZE, cell % SIZE), "color": grid[cell]}
			)
	return changed


func _color_count() -> int:
	var n := int(cfg["colors"])
	if bool(cfg["ramp"]):
		n = mini(MAX_COLORS, n + pulses_used * int(cfg["ramp_speed"]) / 12)
	return clampi(n, 3, MAX_COLORS)


func _spawn_count() -> int:
	var n := int(cfg["spawn"])
	if bool(cfg["ramp"]):
		n += mini(2 + int(cfg["ramp_speed"]) - 1, pulses_used * int(cfg["ramp_speed"]) / 20)
	return n


func _spawn(events: Array) -> void:
	# A popped Freeze stone skips one spawn, but never leaves the board empty.
	if freeze_charges > 0 and stone_count() > 0:
		freeze_charges -= 1
		events.append({"type": "freeze"})
		return
	for i in _spawn_count():
		var cell := _random_empty()
		if cell < 0:
			break
		var color := _safe_color(cell)
		grid[cell] = color
		var kind := _roll_special()
		special[cell] = kind
		# Fairness rule: a spawn may never take away the last possible pulse.
		if valid_pulses().is_empty():
			grid[cell] = EMPTY
			special[cell] = NONE
			break
		events.append(
			{
				"type": "spawn",
				"cell": Vector2i(cell / SIZE, cell % SIZE),
				"color": color,
				"special": kind
			}
		)


## Draws a special stone kind (or NONE). Consumes random numbers only when specials are possible.
func _roll_special() -> int:
	if int(cfg["special_rate"]) <= 0 or pulses_used <= int(cfg["special_after"]):
		return NONE
	if rng.next_int(100) >= int(cfg["special_rate"]):
		return NONE
	var weights: Array = cfg["special_weights"] + cfg["special_weights2"]
	var total := 0
	for w in weights:
		total += int(w)
	if total <= 0:
		return NONE
	var pick := rng.next_int(total)
	var kind_index := 0
	for i in weights.size():
		pick -= int(weights[i])
		if pick < 0:
			kind_index = i
			break
	match kind_index:
		0:
			return BOMB
		1:
			return BOLT_H if rng.next_int(2) == 0 else BOLT_V
		2:
			return MULT
		3:
			return CHAMELEON
		4:
			return MAGNET
		5:
			return PRISM
		6:
			return NOVA
		7:
			return TIME
		8:
			return FREEZE
	return GRAVITY


func _random_empty() -> int:
	var empties: Array[int] = []
	for i in CELLS:
		if grid[i] == EMPTY:
			empties.append(i)
	if empties.is_empty():
		return -1
	return empties[rng.next_int(empties.size())]


## Picks a colour for a new stone that does not complete a group of three, if possible.
func _safe_color(cell: int) -> int:
	var n := _color_count()
	var start := rng.next_int(n)
	for i in n:
		var color := (start + i) % n
		grid[cell] = color
		if group_size_at(cell) < MIN_GROUP:
			return color
	grid[cell] = EMPTY
	return start
