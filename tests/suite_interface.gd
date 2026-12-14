class_name SuiteInterface
extends RefCounted
## Logic behind the interface: which challenge levels are open and when the Daily changes on the local clock.


func run(t: Object) -> void:
	print("[interface]")
	t.check(Challenges.unlocked({}, 1), "level 1 is always open")
	t.check(not Challenges.unlocked({}, 2), "level 2 starts locked")
	t.check(Challenges.unlocked({"1": 2}, 2), "winning a level opens the next one")
	t.check(not Challenges.unlocked({"1": 2}, 3), "only the next one")
	t.check(Challenges.unlocked({"17": 1}, 17), "a level solved before the map existed stays open")
	t.check(Challenges.unlocked({"17": 1}, 18), "and so does the level after it")
	t.check(SaveStore.day_change_clock(60) == "01:00", "UTC midnight is 01:00 in German winter time")
	t.check(SaveStore.day_change_clock(120) == "02:00", "and 02:00 in summer time")
	t.check(SaveStore.day_change_clock(-300) == "19:00", "west of Greenwich it is the evening before")
	t.check(SaveStore.day_change_clock(330) == "05:30", "half hour zones keep their minutes")
