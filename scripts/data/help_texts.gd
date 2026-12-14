class_name HelpTexts
extends RefCounted
## Long player-facing texts. Each blank-line separated paragraph is one translation message (see Loc.paras).

const ABOUT := (
	"Pulse Pop\n\n"
	+ "One tap. One pulse. A chain reaction.\n\n"
	+ "Tap a cell to send out a pulse. "
	+ "Every stone within reach slides towards the cell until it hits another stone. "
	+ "Three or more connected stones of the same colour pop. "
	+ "Popped cells pull their neighbours in, which can start the next chain. "
	+ "Chains multiply your points and refund pulses.\n\n"
	+ "Built with Godot 4. All sounds are synthesised in the game, all graphics are drawn in code."
)

const PRIVACY := (
	"Pulse Pop works completely offline.\n\n"
	+ "This version does not collect, transmit or share any personal data. It has no accounts, no analytics, no ads and no network access.\n\n"
	+ "Your progress (scores, statistics, settings) is stored in one file on this device. "
	+ "You can delete it any time with 'Reset all progress' in Settings, or by uninstalling the game.\n\n"
	+ "If online features (global leaderboards, cloud saves) are added later, they will be optional, will be described here before release, "
	+ "and the game will stay fully playable without them.\n\n"
	+ "A daily reminder stays on this device and is off until you switch it on. "
	+ "Crash reports are off until you allow them. They contain the failing script line and a shortened message, "
	+ "the game version and the platform, and go to the game's server only if one is set up."
)

const SUPPORT := (
	"Having a problem or an idea?\n\n"
	+ "The support contact for the store release is added by the publisher before the game goes live. "
	+ "Until then, please report problems through the project's issue tracker on GitHub.\n\n"
	+ "When reporting, mention your device, OS version and what you did right before the problem happened."
)

const RULES := (
	"Tap a cell. A pulse runs from it in four directions, 4 cells far. Every stone it reaches slides towards the cell "
	+ "until it meets another stone.\n\n"
	+ "Three or more connected stones of the same colour pop. Score is 10 x n x (n - 2) x chain level for n stones.\n\n"
	+ "Each popped cell pulls its direct neighbours in. New groups pop as the next chain level. "
	+ "A chain of 2 or 3 gives 1 pulse back, a chain of 4 or more gives 2.\n\n"
	+ "Clear the whole board for 500 bonus points. A pulse that moves nothing costs nothing. "
	+ "After each pulse new stones appear. The game ends when you have no pulses left or no pulse can move a stone."
)

const SPECIALS := [
	["Bomb", "Pops the 3 x 3 area around it when it is part of a popped group."],
	["Arrow left and right", "Clears its whole row when popped."],
	["Arrow up and down", "Clears its whole column when popped."],
	["Cross", "Adds 1 to the chain multiplier of that pop."],
	["Ring", "Changes colour after every pulse."],
	["Prism", "Takes the colour of the group it touches, so it always joins the next pop."],
	["Nova", "Pops a diamond with radius 2 around it when it is part of a popped group."],
	["Time", "Gives 1 pulse back and, in Time Attack, 3 seconds."],
	["Freeze", "Skips the next spawn of new stones. Up to 2 freezes can be stored."],
	["Gravity", "Pulls every stone within 2 cells towards the empty cells it leaves behind."],
	["Magnet", "Never slides. Pulls a stone of its colour from 2 cells away next to it."],
]
