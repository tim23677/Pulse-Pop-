## Consent for ads and analytics, with the age gate.
class_name SuiteConsent
extends RefCounted


func run(t: Object) -> void:
	print("[consent]")
	var s: Dictionary = SaveStore.default_data()["settings"]
	t.check(not Consent.asked(s), "nothing answered on a new install")
	t.check(not Consent.ads_allowed(s) and not Consent.analytics_allowed(s), "off until answered")

	Consent.answer(s, 2000, 2026, true, false)
	t.check(Consent.asked(s), "the answer is remembered")
	t.check(Consent.ads_allowed(s) and not Consent.analytics_allowed(s), "each purpose has its own switch")
	Consent.answer(s, 2000, 2026, false, false)
	t.check(not Consent.ads_allowed(s), "consent can be withdrawn")

	# born 2010: possibly still 15 in 2026, so the safe reading is "too young"
	for year in [2015, 2010]:
		Consent.answer(s, year, 2026, true, true)
		t.check(
			not Consent.ads_allowed(s) and not Consent.analytics_allowed(s),
			"no ads or analytics for birth year %d" % year
		)
	t.check(s["age_group"] == "minor" and not s.has("birth_year"), "only the age group is stored")
	Consent.answer(s, 2000, 2026, true, true)
	t.check(not Consent.ads_allowed(s), "a second try with another year does not lift the age limit")
