class_name ReviewPolicy
extends RefCounted
## When to ask for a store rating: after a good moment, not to newcomers, rarely.

const MIN_ROUNDS := 10
const MIN_DAYS_BETWEEN := 60


static func should_ask(rounds: int, last_ask_day: int, today: int, good_moment: bool) -> bool:
	if not good_moment or rounds < MIN_ROUNDS:
		return false
	return last_ask_day < 0 or today - last_ask_day >= MIN_DAYS_BETWEEN


## Called on the result screen. The day is only remembered when the store dialog could actually be requested.
static func maybe_ask(save: SaveStore, good_moment: bool) -> void:
	var today := SaveStore.day_number()
	var last := int(save.data["review"]["last_ask_day"])
	if not should_ask(int(save.data["stats"]["rounds"]), last, today, good_moment):
		return
	if Services.native.request_review():
		save.data["review"]["last_ask_day"] = today
		save.save()
