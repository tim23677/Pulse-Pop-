## Picks the move for the hint button. Only the part of a pulse before new stones spawn is evaluated, so the
## random state is never used. Ties go to the board with more same-colour neighbours left over, then to the
## first cell.
class_name MoveHint
extends RefCounted


static func best_move(game: PulseGame) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_value := -1
	for m in game.valid_pulses():
		var probe := game.clone()
		var events: Array = []
		probe._slide(m.x, m.y, int(game.cfg["range"]), events)
		probe._magnet_pull(events)
		probe._resolve(events, true)
		var gain := probe.score - game.score
		if probe.stone_count() == 0:
			gain += PulseGame.PERFECT_BONUS
		# 1000 keeps the tie-break (at most 84 neighbour pairs) below one point
		var refund := (probe.pulses_left - game.pulses_left) * 40
		var value := (gain + refund) * 1000 + _neighbour_pairs(probe)
		if value > best_value:
			best_value = value
			best = m
	return best


static func _neighbour_pairs(game: PulseGame) -> int:
	var size := PulseGame.SIZE
	var n := 0
	for cell in PulseGame.CELLS:
		if game.grid[cell] == PulseGame.EMPTY:
			continue
		if cell % size < size - 1 and game.grid[cell + 1] == game.grid[cell]:
			n += 1
		if cell < PulseGame.CELLS - size and game.grid[cell + size] == game.grid[cell]:
			n += 1
	return n
