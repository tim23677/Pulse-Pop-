@tool
extends EditorPlugin

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = NativeExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class NativeExport:
	extends EditorExportPlugin
	const SOURCE := "res://android/build/src/com/pulsepop/nativebridge/PulsePopNative.java"

	func _get_name() -> String:
		return "PulsePopNative"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	## Without the sources the manifest would name classes that are not in the app.
	func _installed() -> bool:
		if FileAccess.file_exists(SOURCE):
			return true
		push_error("Pulse Pop: run tools/install_native.sh before exporting for Android")
		return false

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.play:review:2.0.2"]) if _installed() else PackedStringArray()

	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		if not _installed():
			return ""
		return (
			'<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\n'
			+ '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />\n'
		)

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		if not _installed():
			return ""
		return (
			'<meta-data android:name="org.godotengine.plugin.v2.PulsePopNative" '
			+ 'android:value="com.pulsepop.nativebridge.PulsePopNative" />\n'
			+ '<receiver android:name="com.pulsepop.nativebridge.ReminderReceiver" android:exported="false">\n'
			+ '<intent-filter><action android:name="android.intent.action.BOOT_COMPLETED" /></intent-filter>\n'
			+ '</receiver>\n'
		)
