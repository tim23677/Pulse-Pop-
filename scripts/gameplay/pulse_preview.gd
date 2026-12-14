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
