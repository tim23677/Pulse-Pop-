class_name AdService
extends RefCounted
## Rewarded ads. A reward is granted only after the provider reports a completed view with a token that has not been
## used before. The default provider shows nothing and never completes, so no reward can be obtained without a real SDK.


class Provider:
	extends RefCounted

	## Returns {"completed": bool, "token": String, "reason": String}. Real SDK adapters implement this; they may
	## await the SDK's signals before returning.
	func show_rewarded(_placement: String) -> Dictionary:
		return {"completed": false, "token": "", "reason": "no_provider"}

	## A full screen ad between rounds. Returns true once it has been shown.
	func show_interstitial() -> bool:
		return false

	## False hides every ad button.
	func available() -> bool:
		return false


class TestProvider:
	extends Provider
	var complete := true
	var counter := 0
	var interstitials := 0

	func show_interstitial() -> bool:
		interstitials += 1
		return true

	func available() -> bool:
		return true

	func show_rewarded(_placement: String) -> Dictionary:
		counter += 1
		if not complete:
			return {"completed": false, "token": "", "reason": "dismissed"}
		return {"completed": true, "token": "test-%d" % counter, "reason": ""}


var provider: Provider = Provider.new()
var _used_tokens: Dictionary = {}
var _showing := false
var _interstitials_shown := 0
var _last_interstitial := 0


## placement "undo": grants one undo charge to `game` after a confirmed view.
func request_rewarded_undo(game: PulseGame) -> Dictionary:
	if _showing:
		return {"granted": false, "reason": "busy"}
	_showing = true
	@warning_ignore("redundant_await")
	var res: Dictionary = await provider.show_rewarded("undo")
	_showing = false
	if not bool(res.get("completed", false)):
		return {"granted": false, "reason": String(res.get("reason", "not_completed"))}
	var token := String(res.get("token", ""))
	if token == "" or _used_tokens.has(token):
		return {"granted": false, "reason": "invalid_token"}
	_used_tokens[token] = true
	game.add_undo_charges(1)
	return {"granted": true, "reason": ""}


## Between rounds only; AdPolicy decides (switched off by default). Returns true if an ad was shown.
func maybe_show_interstitial(rounds_total: int, entitlements: Dictionary, now_unix: int, config: Dictionary = {}) -> bool:
	var state := {
		"rounds_total": rounds_total,
		"shown_this_session": _interstitials_shown,
		"last_shown_unix": _last_interstitial
	}
	if _showing or not AdPolicy.can_show_interstitial(state, entitlements, now_unix, config):
		return false
	_showing = true
	@warning_ignore("redundant_await")
	var shown: bool = await provider.show_interstitial()
	_showing = false
	if shown:
		_interstitials_shown += 1
		_last_interstitial = now_unix
	return shown
