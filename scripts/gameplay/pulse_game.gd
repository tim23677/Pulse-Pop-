class_name PulseGame
extends RefCounted
## Deterministic rules core of Pulse Pop. No nodes, no rendering, no globals.
## Every rule is documented in docs/GAMEPLAY_RULES.md. Given the same seed, config and
## sequence of taps the game always produces exactly the same events and score.

const SIZE := 7
const CELLS := 49
const EMPTY := -1
const MAX_COLORS := 6
const MIN_GROUP := 3
const PERFECT_BONUS := 500
const MAX_CHAIN := 64
## up, right, down, left as (row, col) deltas. The order is part of the rules.
const DIRS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]

var grid := PackedInt32Array()
var rng: PulseRng
var cfg: Dictionary = {}
var score := 0
var pulses_left := 0
var pulses_used := 0
var best_chain := 0
var total_cleared := 0
var groups_cleared := 0
var cleared_by_color: Array[int] = [0, 0, 0, 0, 0, 0]
var perfect_clears := 0
var game_over := false
var over_reason := ""


static func default_config() -> Dictionary:
	return {
		"range": 4,     # how far a pulse travels along each of the four rays
		"pulses": 14,   # pulses available at the start
		"spawn": 3,     # new stones after every pulse
		"colors": 5,    # number of colours in play (3..6)
		"fill": 26,     # stones on the starting board
		"ramp": false,  # Endless: more colours and spawns as the run goes on
		"bonus": true,  # chains of 2+ refund pulses
	}


static func cell_index(row: int, col: int) -> int:
	return row * SIZE + col


static func in_bounds(row: int, col: int) -> bool:
	return row >= 0 and row < SIZE and col >= 0 and col < SIZE


func setup(seed_value: int, config: Dictionary = {}) -> void:
	cfg = default_config()
	cfg.merge(config, true)
	rng = PulseRng.new(seed_value)
	grid.resize(CELLS)
	grid.fill(EMPTY)
	score = 0
	pulses_left = int(cfg["pulses"])
	pulses_used = 0
	best_chain = 0
	total_cleared = 0
	groups_cleared = 0
	cleared_by_color = [0, 0, 0, 0, 0, 0]
	perfect_clears = 0
	game_over = false
	over_reason = ""
	var placed := 0
	while placed < int(cfg["fill"]):
		var cell := _random_empty()
		if cell < 0:
			break
		grid[cell] = _safe_color(cell)
		placed += 1


func clone() -> PulseGame:
	var g := PulseGame.new()
	g.grid = grid.duplicate()
	g.rng = rng.clone()
	g.cfg = cfg
	g.score = score
	g.pulses_left = pulses_left
	g.pulses_used = pulses_used
	g.best_chain = best_chain
	g.total_cleared = total_cleared
	g.groups_cleared = groups_cleared
	g.cleared_by_color = cleared_by_color.duplicate()
	g.perfect_clears = perfect_clears
	g.game_over = game_over
	g.over_reason = over_reason
	return g


func get_cell(row: int, col: int) -> int:
	return grid[row * SIZE + col]


func set_cell(row: int, col: int, color: int) -> void:
	grid[row * SIZE + col] = color


func stone_count() -> int:
	var n := 0
	for v in grid:
		if v != EMPTY:
			n += 1
	return n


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
			if grid[r * SIZE + c] == EMPTY:
				continue
			var fr := row + d.x * (k - 1)
			var fc := col + d.y * (k - 1)
			if grid[fr * SIZE + fc] == EMPTY:
				return true
	return false


func valid_pulses() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in SIZE:
		for c in SIZE:
			if would_move(r, c):
				out.append(Vector2i(r, c))
	return out


## Fires a pulse. Returns {valid, events, gained, game_over, chain}.
## An invalid pulse (nothing would move) costs nothing and changes nothing.
func apply_pulse(row: int, col: int) -> Dictionary:
	if game_over or not would_move(row, col):
		return {"valid": false, "events": [], "gained": 0, "game_over": game_over, "chain": 0}
	var events: Array = []
	var before := score
	events.append({"type": "wave", "cell": Vector2i(row, col), "range": int(cfg["range"])})
	_slide(row, col, int(cfg["range"]), events)
	pulses_used += 1
	pulses_left -= 1
	var chain := _resolve(events)
	if stone_count() == 0:
		score += PERFECT_BONUS
		perfect_clears += 1
		events.append({"type": "perfect", "points": PERFECT_BONUS})
	_spawn(events)
	chain = maxi(chain, _resolve(events))
	if pulses_left <= 0:
		game_over = true
		over_reason = "out_of_pulses"
	elif valid_pulses().is_empty():
		game_over = true
		over_reason = "stuck"
	if game_over:
		events.append({"type": "game_over", "reason": over_reason})
	return {"valid": true, "events": events, "gained": score - before, "game_over": game_over, "chain": chain}


## Moves every stone within `range_len` of the origin along the four rays towards the origin
## until it hits another stone (or the origin cell if that is occupied). Rays are processed in
## DIRS order, nearest stone first. Returns the number of stones moved.
func _slide(row: int, col: int, range_len: int, events: Array, echo: bool = false) -> int:
	var moved := 0
	for d in DIRS:
		for k in range(1, range_len + 1):
			var r := row + d.x * k
			var c := col + d.y * k
			if not in_bounds(r, c):
				break
			var color := grid[r * SIZE + c]
			if color == EMPTY:
				continue
			var dest := k
			while dest > 0 and grid[(row + d.x * (dest - 1)) * SIZE + col + d.y * (dest - 1)] == EMPTY:
				dest -= 1
			if dest < k:
				var tr := row + d.x * dest
				var tc := col + d.y * dest
				grid[r * SIZE + c] = EMPTY
				grid[tr * SIZE + tc] = color
				events.append({"type": "move", "from": Vector2i(r, c), "to": Vector2i(tr, tc), "color": color, "echo": echo})
				moved += 1
	return moved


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
## chain level and multiplies the points of that round. Returns the chain length.
func _resolve(events: Array) -> int:
	var chain := 0
	while chain < MAX_CHAIN:
		var groups := find_groups()
		if groups.is_empty():
			break
		chain += 1
		var removed: Array[int] = []
		for g in groups:
			var n: int = g.size()
			var color := grid[g[0]]
			var points := 10 * n * (n - 2) * chain
			score += points
			total_cleared += n
			groups_cleared += 1
			cleared_by_color[color] += n
			var cells: Array[Vector2i] = []
			for cell in g:
				cells.append(Vector2i(cell / SIZE, cell % SIZE))
				grid[cell] = EMPTY
				removed.append(cell)
			events.append({"type": "clear", "cells": cells, "color": color, "points": points, "chain": chain})
		removed.sort()
		# Echo: every emptied cell pulls its direct neighbours in (range 1).
		for cell in removed:
			_slide(cell / SIZE, cell % SIZE, 1, events, true)
	if chain > best_chain:
		best_chain = chain
	if chain >= 2 and bool(cfg["bonus"]):
		var bonus := 1 if chain < 4 else 2
		pulses_left += bonus
		events.append({"type": "bonus", "pulses": bonus, "chain": chain})
	return chain


func _color_count() -> int:
	var n := int(cfg["colors"])
	if bool(cfg["ramp"]):
		n = mini(MAX_COLORS, n + pulses_used / 12)
	return clampi(n, 3, MAX_COLORS)


func _spawn_count() -> int:
	var n := int(cfg["spawn"])
	if bool(cfg["ramp"]):
		n += mini(2, pulses_used / 20)
	return n


func _spawn(events: Array) -> void:
	for i in _spawn_count():
		var cell := _random_empty()
		if cell < 0:
			break
		var color := _safe_color(cell)
		grid[cell] = color
		# Fairness rule: a spawn may never take away the last possible pulse.
		if valid_pulses().is_empty():
			grid[cell] = EMPTY
			break
		events.append({"type": "spawn", "cell": Vector2i(cell / SIZE, cell % SIZE), "color": color})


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
