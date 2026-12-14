class_name OnlineScreen
extends RefCounted
## The online page and the "submit score" button of the result screen. Nothing is sent until the player presses
## a button. Everything here is static: a request that finishes after the screen was left must not resume on a
## freed object, so controls are checked with is_instance_valid after every await.

const BOARD_ROWS := 20
const BOARD_MODES := ["classic", "endless", "survival"]
const MESSAGES := {
	"offline": "No connection to the server. The game keeps working offline.",
	"timeout": "The server did not answer in time.",
	"busy": "Another online action is still running.",
	"session_expired": "Your guest session has ended. Sign in again to start a new one.",
	"not_signed_in": "Sign in first.",
	"rate_limited": "Too many requests. Wait a minute and try again.",
	"server_error": "The server has a problem. Try again later.",
	"conflict": "Another device saved at the same time. Sync again.",
	"unknown_seed": "The server does not know this round. It cannot be submitted.",
	"newer_version": "The cloud save is from a newer version. Update the game first.",
	"duplicate_run": "This run was already submitted.",
	"already_submitted": "Today's Daily Pulse score was already submitted.",
	"wrong_day": "This Daily Pulse board is over.",
	"wrong_rules_version": "Update the game to submit scores.",
	"invalid_name": "Use 2 to 20 letters, digits, spaces, dots, underscores or hyphens.",
	"invalid_email": "Enter a valid e-mail address.",
	"invalid_code": "That code is wrong or has expired.",
	"email_taken": "This e-mail belongs to another account. Sign out and restore that account instead.",
}
## Shown before the first request that identifies the player. Keep in step with docs/PRIVACY_POLICY.md.
const CONSENT := (
	"A guest account needs no name or e-mail. Syncing sends your progress to the server. "
	+ "A submitted score and its moves are stored there, and the score is shown publicly. "
	+ "The server sees your IP address, also when you open a leaderboard. "
	+ "An e-mail address is stored only if you add one to recover the account."
)
const FALLBACK_MESSAGE := "The server refused the request."
## Kept while the account box is rebuilt, so the address survives the step from "send code" to "confirm".
static var _typed_email := ""

const GOOD := Color(0.6, 1, 0.7)
const BAD := Color(1, 0.6, 0.4)


## For the menu: show the entry only if this returns true.
static func available() -> bool:
	return OnlineService.shared().configured()


static func message(reason: String) -> String:
	return String(MESSAGES.get(reason, FALLBACK_MESSAGE))


static func build(main: Control, service: OnlineService = null) -> Control:
	var svc := service if service != null else OnlineService.shared()
	var p := Screens.page(main, "Online")
	var body: VBoxContainer = p[1]
	if not svc.configured():
		body.add_child(_text("Online features are not set up. The game works fully offline.", 34))
		return p[0]
	var status := _text("", 32)
	var account := UIKit.vbox(14)
	body.add_child(account)
	body.add_child(status)
	_fill_account(svc, account, status)
	var refresh := func() -> void: _fill_account(svc, account, status)
	account.tree_entered.connect(
		func() -> void:
			if not svc.changed.is_connected(refresh):
				svc.changed.connect(refresh)
	)
	account.tree_exiting.connect(
		func() -> void:
			if svc.changed.is_connected(refresh):
				svc.changed.disconnect(refresh)
	)
	body.add_child(_boards(svc))
	return p[0]


static func _text(text: String, size: int, color: Color = Color(1, 1, 1, 0.8)) -> Label:
	return UIKit.lbl(text, size, color)


## `label` is untyped on purpose: after an await it may be a freed object, which a typed parameter rejects.
static func _say(label: Variant, text: String, color: Color) -> void:
	if is_instance_valid(label):
		label.text = text
		label.add_theme_color_override("font_color", color)


static func _clear(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


# ---- account -------------------------------------------------------------------------------------------


static func _fill_account(svc: OnlineService, box: VBoxContainer, status: Label) -> void:
	# A request only greys the buttons out. Rebuilding would wipe what the player has typed.
	if box.get_child_count() > 0 and box.get_meta("signed_in", null) == svc.signed_in():
		for child in box.get_children():
			if child is Button:
				child.disabled = svc.busy or (child.has_meta("writes_save") and Save.read_only)
		return
	if box.get_meta("signed_in", false) and not svc.signed_in():
		_typed_email = ""
	box.set_meta("signed_in", svc.signed_in())
	_clear(box)
	var accent := UIKit.accent()
	if not svc.signed_in():
		box.add_child(_text(CONSENT, 30))
		var sign_in := UIKit.btn(
			"SIGN IN AS GUEST", accent, 120, 42, func() -> void: _sign_in(svc, status)
		)
		sign_in.disabled = svc.busy
		box.add_child(sign_in)
		box.add_child(_text("Already secured your account with an e-mail?", 30))
		_email_form(
			box,
			status,
			"SEND CODE",
			"RESTORE ACCOUNT",
			func(email: String) -> Dictionary: return await svc.request_recovery(email),
			func(email: String, code: String) -> Dictionary: return await svc.recover_account(email, code),
			"Account restored. Sync to load your progress."
		)
		return
	box.add_child(_text("Signed in.", 34, GOOD))
	box.add_child(_text("Name on the leaderboards", 30))
	var name_edit := _edit("Player", 20)
	box.add_child(name_edit)
	var save_name := UIKit.btn("SAVE NAME", accent, 100, 32)
	save_name.pressed.connect(
		func() -> void:
			var chosen := name_edit.text.strip_edges()
			_report(status, func() -> Dictionary: return await svc.set_display_name(chosen), "Name saved.")
	)
	save_name.disabled = svc.busy
	box.add_child(save_name)
	box.add_child(_text("Add an e-mail to restore this account on another device.", 30))
	_email_form(
		box,
		status,
		"SEND CODE",
		"CONFIRM E-MAIL",
		func(email: String) -> Dictionary: return await svc.link_email(email),
		func(email: String, code: String) -> Dictionary: return await svc.confirm_email(email, code),
		"E-mail confirmed."
	)
	var sync_button := UIKit.btn(
		"SYNC PROGRESS", accent, 120, 42, func() -> void: _sync(svc, status)
	)
	sync_button.set_meta("writes_save", true)
	sync_button.disabled = svc.busy or Save.read_only
	box.add_child(sync_button)
	var leave := _confirm_button(
		"SIGN OUT",
		"Tap again to sign out",
		"Without a confirmed e-mail you cannot sign in to this account again. To remove its data, delete the account.",
		status,
		func() -> void: _sign_out(svc, status)
	)
	leave.disabled = svc.busy
	box.add_child(leave)
	var delete := _confirm_button(
		"DELETE ACCOUNT",
		"Tap again to delete the account",
		"This removes the account, its cloud save and its leaderboard entries. Progress on this device stays.",
		status,
		func() -> void: _delete(svc, status)
	)
	delete.disabled = svc.busy
	box.add_child(delete)


static func _edit(placeholder: String, max_length: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_length
	e.custom_minimum_size = Vector2(0, 90)
	e.add_theme_font_size_override("font_size", 36)
	return e


## Address, "send code", code, "confirm". The fields survive until the account state changes.
static func _email_form(
	box: VBoxContainer,
	status: Label,
	send_text: String,
	confirm_text: String,
	send: Callable,
	confirm: Callable,
	done: String
) -> void:
	var email := _edit("name@example.com", 254)
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	email.text = _typed_email
	email.text_changed.connect(func(value: String) -> void: _typed_email = value)
	var code := _edit("Code from the e-mail", 10)
	code.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var send_button := UIKit.btn(send_text, UIKit.accent(), 100, 32)
	send_button.pressed.connect(
		func() -> void:
			var address := email.text.strip_edges()
			_report(
				status,
				func() -> Dictionary: return await send.call(address),
				"If this address can receive one, the code is on its way."
			)
	)
	var confirm_button := UIKit.btn(confirm_text, UIKit.accent(), 100, 32)
	confirm_button.pressed.connect(
		func() -> void:
			var address := email.text.strip_edges()
			var entered := code.text.strip_edges()
			_report(status, func() -> Dictionary: return await confirm.call(address, entered), done)
	)
	for control in [email, send_button, code, confirm_button]:
		box.add_child(control)


static func _report(status: Label, action: Callable, done: String) -> void:
	_say(status, "Working...", Color.WHITE)
	var r: Dictionary = await action.call()
	if r["ok"]:
		_say(status, done, GOOD)
	else:
		_say(status, message(r["reason"]), BAD)


## Two presses: the first one only explains and arms the button.
static func _confirm_button(
	text: String, again: String, warning: String, status: Label, action: Callable
) -> Button:
	var b := UIKit.btn(text, Color("ff5252"), 110, 34)
	var armed := [false]
	b.pressed.connect(
		func() -> void:
			if armed[0]:
				action.call()
				return
			armed[0] = true
			b.text = again
			_say(status, warning, BAD)
	)
	return b


static func _sign_in(svc: OnlineService, status: Label) -> void:
	_say(status, "Working...", Color.WHITE)
	var r: Dictionary = await svc.sign_in_anonymously()
	if r["ok"]:
		_say(status, "Signed in.", GOOD)
	else:
		_say(status, message(r["reason"]), BAD)


static func _sync(svc: OnlineService, status: Label) -> void:
	_say(status, "Working...", Color.WHITE)
	var before := JSON.stringify(Save.data)
	var r: Dictionary = await svc.sync(Save.data.duplicate(true))
	if not r["ok"]:
		_say(status, message(r["reason"]), BAD)
	elif svc.apply_sync(Save, before, r):
		_say(status, "Progress synced.", GOOD)
	else:
		_say(status, "Your progress changed during the sync. Sync again.", BAD)


static func _sign_out(svc: OnlineService, status: Label) -> void:
	_say(status, "Working...", Color.WHITE)
	var r: Dictionary = await svc.sign_out()
	if not r["ok"]:
		_say(status, message(r["reason"]), BAD)
	elif r["server_reached"]:
		_say(status, "Signed out.", GOOD)
	else:
		_say(status, "Signed out on this device. The server was not reached.", BAD)


static func _delete(svc: OnlineService, status: Label) -> void:
	_say(status, "Working...", Color.WHITE)
	var r: Dictionary = await svc.delete_account()
	if r["ok"]:
		_say(status, "The account was deleted.", GOOD)
	elif r["reason"] == "session_expired":
		_say(status, "The session has ended, so the account was not deleted. Contact support.", BAD)
	else:
		_say(status, Loc.t("The account was not deleted.") + " " + Loc.t(message(r["reason"])), BAD)


# ---- leaderboards --------------------------------------------------------------------------------------


static func _boards(svc: OnlineService) -> Control:
	var box := UIKit.vbox(14)
	box.add_child(_text("Leaderboards", 44, Color.WHITE))
	var rows := UIKit.vbox(10)
	var day := SaveStore.day_number()
	var week := str(Progression.week_number(day))
	var season := "s%d" % Progression.season_index(day)
	box.add_child(
		UIKit.btn(
			"DAILY PULSE TODAY",
			Color("ff9a2e"),
			100,
			32,
			func() -> void: _load_board(svc, rows, "daily", str(day), "daily")
		)
	)
	for period in [["This week", "weekly", week], ["This season", "season", season]]:
		box.add_child(_text(period[0], 30))
		var line := UIKit.hbox(12)
		for mode in BOARD_MODES:
			var b := UIKit.btn(
				Loc.t(GameModes.title(mode)),
				UIKit.accent(),
				100,
				30,
				func() -> void: _load_board(svc, rows, period[1], period[2], mode)
			)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(b)
		box.add_child(line)
	box.add_child(rows)
	return box


static func _load_board(
	svc: OnlineService, rows: VBoxContainer, board: String, period_key: String, mode: String
) -> void:
	# only the answer to the latest press is shown
	var ticket: int = int(rows.get_meta("ticket", 0)) + 1
	rows.set_meta("ticket", ticket)
	_clear(rows)
	rows.add_child(_text("Loading...", 30))
	var r: Dictionary = await svc.fetch_leaderboard(board, period_key, BOARD_ROWS, mode)
	if not is_instance_valid(rows) or int(rows.get_meta("ticket", 0)) != ticket:
		return
	show_rows(rows, r, svc)


static func show_rows(rows: VBoxContainer, result: Dictionary, svc: OnlineService = null) -> void:
	_clear(rows)
	if not result["ok"]:
		rows.add_child(_text(message(result["reason"]), 30, BAD))
		return
	if result["rows"].is_empty():
		rows.add_child(_text("No scores yet.", 30))
		return
	var rank := 0
	for row in result["rows"]:
		rank += 1
		var line := UIKit.hbox(12)
		var name_label := UIKit.lbl(
			"%d.  %s" % [rank, String(row["display_name"]).left(20)],
			32,
			Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT
		)
		# names come from other players and must never be run through the translation table
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		line.add_child(UIKit.value(str(int(row["score"])), 32, Color(1, 0.9, 0.4)))
		if svc != null and svc.signed_in() and row.get("player") is String:
			line.add_child(_report_button(svc, row["player"]))
		rows.add_child(line)


static func _report_button(svc: OnlineService, public_id: String) -> Button:
	var b := UIKit.btn("REPORT", Color(1, 1, 1, 0.5), 70, 24)
	b.pressed.connect(
		func() -> void:
			b.disabled = true
			var r: Dictionary = await svc.report_player(public_id)
			if not is_instance_valid(b):
				return
			if r["ok"]:
				b.text = "REPORTED"
			else:
				b.disabled = false
	)
	return b


# ---- result screen -------------------------------------------------------------------------------------


static func can_offer(
	mode: String, game: PulseGame, practice: bool, replaying: bool, service: OnlineService = null
) -> bool:
	var svc := service if service != null else OnlineService.shared()
	return (
		svc.configured()
		and svc.signed_in()
		and OnlineService.offers_submission(mode)
		and not practice
		and not replaying
		and game.game_over
		and game.pulses_used > 0
	)


## `run` comes from OnlineService.ranked_run(). The button keeps it, so a retry uses the same run_nonce.
static func submit_button(run: Dictionary, service: OnlineService = null) -> Button:
	var svc := service if service != null else OnlineService.shared()
	var b := UIKit.btn("SUBMIT SCORE", Color("4aa8ff"), 110, 38)
	b.pressed.connect(func() -> void: _submit(svc, run, b))
	return b


static func _submit(svc: OnlineService, run: Dictionary, button: Button) -> void:
	button.disabled = true
	button.text = "Working..."
	var r: Dictionary = await svc.submit_score(run)
	if not is_instance_valid(button):
		return
	if r["ok"]:
		if not r["verified"]:
			button.text = "Saved, but not shown on leaderboards"
		elif r["status"] == "recorded":
			button.text = "Score submitted"
		else:
			button.text = "Your earlier score stays on the board"
		return
	button.text = message(r["reason"])
	# only failures that can pass by themselves offer another try
	button.disabled = not (
		r["reason"] in ["offline", "timeout", "busy", "rate_limited", "server_error"]
	)
