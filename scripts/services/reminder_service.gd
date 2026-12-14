class_name ReminderService
extends RefCounted
## One local notification per day for the Daily, off by default. Re-planned whenever the game starts, a Daily is
## finished or the setting changes; the plugin repeats it from the first time on. No server is involved.

## Local hour of the reminder.
const HOUR := 18


## Minutes until the next reminder, from the local time of day in minutes.
static func minutes_until(now_minutes: int, played_today: bool) -> int:
	var wait := HOUR * 60 - now_minutes
	if wait <= 0:
		wait += 1440
	elif played_today:
		wait += 1440
	return wait


static func refresh(save: SaveStore) -> void:
	var provider := Services.native.provider
	if not provider.can_remind():
		return
	if not bool(save.setting("reminder")):
		provider.cancel_reminder()
		return
	var now := Time.get_time_dict_from_system()
	var played: bool = save.data["daily_scores"].has(str(SaveStore.day_number()))
	provider.schedule_reminder(
		minutes_until(int(now["hour"]) * 60 + int(now["minute"]), played),
		"Pulse Pop",
		Loc.t("Today's Daily Pulse is waiting.")
	)
