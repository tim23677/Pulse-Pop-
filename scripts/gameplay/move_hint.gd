## Picks the move for the hint button. Only the part of a pulse before new stones spawn is evaluated, so the
## random state is never used. Ties go to the board with more same-colour neighbours left over, then to the
## first cell.
class_name MoveHint
extends RefCounted


const NONE := Vector2i(-1, -1)

var _task := -1
var _key: Array = []
var _hash := 0
var _result := NONE
var _cached := false
var _cancelled := false
var _mutex := Mutex.new()


## Main-thread API. One pending request and one exact-board cache per game screen.
## Hash collisions cannot produce a hit. No seed, RNG, history or SceneTree crosses threads.
func request(game: PulseGame) -> Vector2i:
	if _task >= 0:
		return NONE
	var key := [game.grid, game.special, game.cfg]
	if _cached and hash(key) == _hash and key == _key:
		return _result
	var snapshot := _position(game)
	snapshot.cfg = game.cfg.duplicate(true)
	_key = [snapshot.grid, snapshot.special, snapshot.cfg]
	_hash = hash(_key)
	_cached = false
	_cancelled = false
	_task = WorkerThreadPool.add_task(_compute.bind(snapshot))
	return NONE


func _compute(snapshot: PulseGame) -> void:
	_result = best_move(snapshot, _is_cancelled)


func _is_cancelled() -> bool:
	_mutex.lock()
	var stopped := _cancelled
	_mutex.unlock()
	return stopped


func cancel() -> void:
	_mutex.lock()
	_cancelled = true
	_mutex.unlock()


func pending() -> bool:
	return _task >= 0


func poll(game: PulseGame) -> Vector2i:
	if not pending():
		return NONE
	if _key != [game.grid, game.special, game.cfg]:
		cancel()
	if not WorkerThreadPool.is_task_completed(_task):
		return NONE
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_cached = not _is_cancelled()
	return _result if _cached else NONE


func shutdown() -> void:
	if pending():
		cancel()
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Only deltas are scored. A new probe starts with zero points and zero refunds.
static func _position(game: PulseGame) -> PulseGame:
	var probe := PulseGame.new()
	probe.grid = game.grid.duplicate()
	probe.special = game.special.duplicate()
	probe.cfg = game.cfg
	return probe


## Deterministic work budget: at most CELLS single-ply probes, each bounded by MAX_CHAIN.
static func best_move(game: PulseGame, stopped: Callable = Callable()) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_value := -1
	for m in game.valid_pulses():
		if stopped.is_valid() and stopped.call():
			return NONE
		var probe := _position(game)
		var events: Array = []
		probe._slide(m.x, m.y, int(game.cfg["range"]), events)
		probe._magnet_pull(events)
		probe._resolve(events, true)
		var gain := probe.score
		if probe.stone_count() == 0:
			gain += PulseGame.PERFECT_BONUS
		# 1000 keeps the tie-break (at most 84 neighbour pairs) below one point
		var refund := probe.pulses_left * 40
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
