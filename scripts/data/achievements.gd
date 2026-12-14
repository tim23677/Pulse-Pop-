class_name Achievements
extends RefCounted
## 32 achievements. Each one unlocks when stats[stat] >= value.

const LIST: Array = [
	["first_pulse", "First Pulse", "Fire your first pulse.", "pulses", 1],
	["first_pop", "First Pop", "Pop your first group.", "cleared", 3],
	["first_combo", "First Combo", "Trigger a chain of 2.", "best_chain", 2],
	["chain_3", "Chain Reaction", "Trigger a chain of 3.", "best_chain", 3],
	["chain_4", "Domino", "Trigger a chain of 4.", "best_chain", 4],
	["chain_5", "Combo Master", "Trigger a chain of 5.", "best_chain", 5],
	["chain_7", "Overload", "Trigger a chain of 7.", "best_chain", 7],
	["score_1k", "1,000 Points", "Score 1,000 points in one run.", "best_score", 1000],
	["score_5k", "5,000 Points", "Score 5,000 points in one run.", "best_score", 5000],
	["score_10k", "10,000 Points", "Score 10,000 points in one run.", "best_score", 10000],
	["score_25k", "25,000 Points", "Score 25,000 points in one run.", "best_score", 25000],
	["score_50k", "50,000 Points", "Score 50,000 points in one run.", "best_score", 50000],
	["rounds_10", "Regular", "Play 10 rounds.", "rounds", 10],
	["rounds_50", "Dedicated", "Play 50 rounds.", "rounds", 50],
	["rounds_200", "Devoted", "Play 200 rounds.", "rounds", 200],
	["pulses_100", "Hundred Pulses", "Fire 100 pulses.", "pulses", 100],
	["pulses_1000", "Thousand Pulses", "Fire 1,000 pulses.", "pulses", 1000],
	["cleared_100", "Popper", "Pop 100 stones.", "cleared", 100],
	["cleared_1000", "Demolition", "Pop 1,000 stones.", "cleared", 1000],
	["streak_3", "Daily Streak", "Play Daily Pulse 3 days in a row.", "best_streak", 3],
	["streak_7", "Week of Pulses", "Play Daily Pulse 7 days in a row.", "best_streak", 7],
	["streak_30", "Month of Pulses", "Play Daily Pulse 30 days in a row.", "best_streak", 30],
	["daily_1", "Daily Player", "Play Daily Pulse once.", "daily_played", 1],
	["challenge_1", "Challenger", "Win a challenge.", "challenges_won", 1],
	["challenge_10", "Challenge Seeker", "Win 10 challenges.", "challenges_won", 10],
	["challenge_25", "Challenge Hunter", "Win 25 challenges.", "challenges_won", 25],
	["challenge_50", "Perfect Challenge", "Win all 50 challenges.", "challenges_won", 50],
	["clean_slate", "Clean Slate", "Clear the whole board.", "perfect_total", 1],
	[
		"endless_50",
		"Endless Survivor",
		"Fire 50 pulses in one Endless run.",
		"endless_best_pulses",
		50
	],
	["time_2k", "Speed Demon", "Score 2,000 points in Time Attack.", "time_best", 2000],
	["level_5", "Rising Star", "Reach player level 5.", "level", 5],
	["level_10", "Veteran", "Reach player level 10.", "level", 10],
]

const BIG := [
	"score_25k",
	"score_50k",
	"chain_7",
	"streak_30",
	"challenge_50",
	"rounds_200",
	"pulses_1000",
	"cleared_1000",
	"level_10",
	"challenge_25"
]


## Coin reward for unlocking an achievement.
static func reward(id: String) -> int:
	return 100 if id in BIG else 25


## [current, target] for progress bars.
static func progress(stats: Dictionary, a: Array) -> Array:
	return [mini(int(stats.get(a[3], 0)), int(a[4])), int(a[4])]


static func newly_unlocked(stats: Dictionary, already: Dictionary) -> Array:
	var out: Array = []
	for a in LIST:
		if already.has(a[0]):
			continue
		if int(stats.get(a[3], 0)) >= int(a[4]):
			out.append(a)
	return out
