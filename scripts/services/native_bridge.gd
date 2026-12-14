class_name NativeBridge
extends RefCounted
## What needs the operating system: share sheet, local notifications, store rating. The Android half is the Java
## plugin in native/android. Without a plugin (iOS, desktop, tests) every call reports that nothing happened.

const PLUGIN := "PulsePopNative"


class Provider:
	extends RefCounted

	func can_share() -> bool:
		return false

	func share(_text: String, _image_path: String) -> bool:
		return false

	func can_remind() -> bool:
		return false

	func ask_permission() -> void:
		pass

	func schedule_reminder(_minutes_from_now: int, _title: String, _body: String) -> void:
		pass

	func cancel_reminder() -> void:
		pass

	func request_review() -> bool:
		return false


class Android:
	extends Provider
	var plugin: Object

	func _init(p: Object) -> void:
		plugin = p

	func can_share() -> bool:
		return true

	func share(text: String, image_path: String) -> bool:
		var file := ProjectSettings.globalize_path(image_path) if image_path != "" else ""
		return bool(plugin.shareImage(text, file))

	func can_remind() -> bool:
		return true

	func ask_permission() -> void:
		plugin.requestNotificationPermission()

	func schedule_reminder(minutes_from_now: int, title: String, body: String) -> void:
		plugin.scheduleReminder(minutes_from_now, title, body)

	func cancel_reminder() -> void:
		plugin.cancelReminder()

	func request_review() -> bool:
		return bool(plugin.requestReview())


class Test:
	extends Provider
	var shared: Array = []
	var scheduled: Array = []
	var cancelled := 0
	var reviews := 0
	var asked := 0

	func ask_permission() -> void:
		asked += 1

	func can_share() -> bool:
		return true

	func share(text: String, image_path: String) -> bool:
		shared.append([text, image_path])
		return true

	func can_remind() -> bool:
		return true

	func schedule_reminder(minutes_from_now: int, title: String, body: String) -> void:
		scheduled.append([minutes_from_now, title, body])

	func cancel_reminder() -> void:
		cancelled += 1

	func request_review() -> bool:
		reviews += 1
		return true


var provider: Provider = Android.new(Engine.get_singleton(PLUGIN)) if Engine.has_singleton(PLUGIN) else Provider.new()


func can_share() -> bool:
	return provider.can_share()


func share(text: String, image_path: String) -> bool:
	return provider.share(text, image_path)


func can_remind() -> bool:
	return provider.can_remind()


func request_review() -> bool:
	return provider.request_review()
