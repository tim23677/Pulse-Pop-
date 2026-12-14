class_name Mastery
extends RefCounted
## Combo mastery: every pulse that starts a chain earns mastery points, longer chains earn more.
## Ranks pay a one-time coin reward. Purely a progress display, it never changes rules or score.

## Points per pulse whose chain reached length 2, 3, 4, 5 and 6 or more.
const WEIGHTS := [1, 3, 6, 12, 20]
## [name, points needed, coins]
const RANKS := [
	["Spark", 10, 30],
	["Ripple", 50, 60],
	["Surge", 150, 100],
	["Storm", 400, 150],
	["Supernova", 1000, 300],
]


## `counts` maps "2".."6" to the number of pulses with that chain length ("6" means 6 or more).
static func points(counts: Dictionary) -> int:
	var total := 0
	for i in WEIGHTS.size():
		total += WEIGHTS[i] * int(counts.get(str(i + 2), 0))
	return total


## Number of ranks reached (0 to RANKS.size()).
static func rank(pts: int) -> int:
	var n := 0
	for r in RANKS:
		if pts >= int(r[1]):
			n += 1
	return n


## Adds the chain histogram of a finished round (PulseGame.chain_hist) to the save and pays new ranks.
## Returns the names of the ranks reached by this round.
static func record(data: Dictionary, hist: Array) -> Array:
	var counts: Dictionary = data["chain_counts"]
	for length in range(2, mini(hist.size(), 7)):
		var n := maxi(0, int(hist[length]))
		if n > 0:
			counts[str(length)] = int(counts.get(str(length), 0)) + n
	var reached: Array = []
	for i in range(int(data["mastery_paid"]), rank(points(counts))):
		Inventory.add_coins(data, int(RANKS[i][2]))
		reached.append(RANKS[i][0])
		data["mastery_paid"] = i + 1
	return reached
