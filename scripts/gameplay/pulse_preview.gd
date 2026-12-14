class_name PulsePreview
extends RefCounted
## What the player may see before lifting the finger. Read only: works on a copy of the game.


## Cells that would pop at once after a pulse at (row, col), sorted. Echo chains and spawns are not predicted,
## so this shows nothing that the player could not work out from the visible board.
static func pops(game: PulseGame, row: int, col: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if game.game_over or not game.would_move(row, col):
		return out
	var probe := game.clone()
	var events: Array = []
	probe._slide(row, col, int(game.cfg["range"]), events)
	probe._magnet_pull(events)
	probe._prism_adopt(events)
	for group in probe.find_groups():
		out.append_array(group)
	out.sort()
	return out


## The whole chain a pulse at (row, col) sets off, up to the point where new stones spawn. That part of a pulse
## is deterministic, so the numbers are exact. Returns {"chain", "points", "steps"}: steps[i] holds the cells that
## pop at chain level i + 1 (positions at the moment they pop). Empty result if the pulse moves nothing.
static func chain(game: PulseGame, row: int, col: int) -> Dictionary:
	if game.game_over or not game.would_move(row, col):
		return {"chain": 0, "points": 0, "steps": []}
	var probe := game.clone()
	var events: Array = []
	probe._slide(row, col, int(game.cfg["range"]), events)
	probe._magnet_pull(events)
	var depth := probe._resolve(events, true)
	var steps: Array = []
	for i in depth:
		steps.append(PackedInt32Array())
	for e in events:
		var type := String(e["type"])
		if type != "clear" and type != "blast":
			continue
		for cell in e["cells"]:
			steps[int(e["chain"]) - 1].append(PulseGame.cell_index(cell.x, cell.y))
	var points := probe.score - game.score
	if probe.stone_count() == 0:
		points += PulseGame.PERFECT_BONUS
	return {"chain": depth, "points": points, "steps": steps}
