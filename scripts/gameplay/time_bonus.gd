class_name TimeBonus
extends RefCounted
## Time Attack: seconds added to the clock after a pulse. Pure function so it can be tested.

const PERFECT_SECONDS := 5.0
const MAX_CLOCK := 90.0


## best_chain: highest chain level reached by this single pulse (0 if nothing popped).
static func seconds_for(best_chain: int, perfect: bool) -> float:
	var s := 0.0
	match best_chain:
		0, 1:
			s = 0.0
		2:
			s = 1.0
		3:
			s = 2.0
		4:
			s = 3.0
		_:
			s = 5.0
	if perfect:
		s += PERFECT_SECONDS
	return s


static func add(time_left: float, best_chain: int, perfect: bool) -> float:
	return minf(MAX_CLOCK, time_left + seconds_for(best_chain, perfect))


## Highest chain level and perfect flag found in an event list.
static func summarize(events: Array) -> Dictionary:
	var chain := 0
	var perfect := false
	for e in events:
		if e["type"] == "clear":
			chain = maxi(chain, int(e["chain"]))
		elif e["type"] == "perfect":
			perfect = true
	return {"chain": chain, "perfect": perfect}
