class_name AdPolicy
extends RefCounted
## Pure decision logic for interstitial ads. No ad SDK is involved here, so it can be tested.
## Rules: never in the first rounds of a new install, only between rounds, capped per session and by a minimum interval,
## never for players who removed ads, and switchable through a remote config dictionary.

const DEFAULT_CONFIG := {
	"enabled": false,           # off until a real provider and consent flow exist
	"min_rounds_before_first": 4,
	"min_interval_s": 240,
	"max_per_session": 3,
}


## state: {rounds_total, shown_this_session, last_shown_unix (0 if never)}
static func can_show_interstitial(state: Dictionary, entitlements: Dictionary, now_unix: int, config: Dictionary = {}) -> bool:
	var cfg := DEFAULT_CONFIG.duplicate()
	cfg.merge(config, true)
	if not bool(cfg["enabled"]) or bool(entitlements.get("remove_ads", false)):
		return false
	if int(state["rounds_total"]) < int(cfg["min_rounds_before_first"]):
		return false
	if int(state["shown_this_session"]) >= int(cfg["max_per_session"]):
		return false
	var last := int(state.get("last_shown_unix", 0))
	if last > 0 and now_unix - last < int(cfg["min_interval_s"]):
		return false
	return true
