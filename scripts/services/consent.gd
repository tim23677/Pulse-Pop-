class_name Consent
extends RefCounted
## Consent for rewarded ads and analytics, with an age gate. Both stay off until a player who is old enough
## switches them on. Only the age group is kept, never the birth year.

## GDPR Art. 8 sets 16 unless a country chose lower; one limit for everyone is the cautious choice.
const MIN_AGE := 16


## True once a real provider is plugged in. Without one nothing is ever sent, so nobody is asked.
static func required() -> bool:
	return Services.ads.provider.available()


static func asked(settings: Dictionary) -> bool:
	return String(settings.get("age_group", "")) != ""


static func answer(
	settings: Dictionary, birth_year: int, now_year: int, ads: bool, analytics: bool, crashes := false
) -> void:
	# only the year is known, so the birthday may still be ahead
	if String(settings.get("age_group", "")) != "minor":
		settings["age_group"] = "adult" if now_year - birth_year > MIN_AGE else "minor"
	update_choices(settings, ads, analytics, crashes)


static func update_choices(settings: Dictionary, ads: bool, analytics: bool, crashes: bool) -> void:
	var adult: bool = settings.get("age_group", "") == "adult"
	settings["ads_consent"] = ads and adult
	settings["analytics_consent"] = analytics and adult
	settings["crash_consent"] = crashes and adult


static func ads_allowed(settings: Dictionary) -> bool:
	return String(settings.get("age_group", "")) == "adult" and bool(settings.get("ads_consent", false))


static func analytics_allowed(settings: Dictionary) -> bool:
	return String(settings.get("age_group", "")) == "adult" and bool(settings.get("analytics_consent", false))


static func crash_allowed(settings: Dictionary) -> bool:
	return String(settings.get("age_group", "")) == "adult" and bool(settings.get("crash_consent", false))
