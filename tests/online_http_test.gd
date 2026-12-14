extends SceneTree
## Real HTTP test of the online transport against a local node stub (Node 22 or newer):
##   godot --headless --path . -s tests/online_http_test.gd
## Exit code 0 = all passed. A server that does not start is a failure, not a skip.

var passed := 0
var failed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", label)


func _init() -> void:
	_run()


func _run() -> void:
	var port_file := ProjectSettings.globalize_path(
		"user://online_stub_%d.port" % OS.get_process_id()
	)
	var pid := OS.create_process(
		"node",
		[
			"--experimental-strip-types",
			ProjectSettings.globalize_path("res://tests/online_stub_server.mjs"),
			port_file
		]
	)
	var deadline := Time.get_ticks_msec() + 15000
	while pid > 0 and not FileAccess.file_exists(port_file) and Time.get_ticks_msec() < deadline:
		await process_frame
		OS.delay_msec(10)
	if FileAccess.file_exists(port_file):
		var port := FileAccess.get_file_as_string(port_file).to_int()
		await SuiteOnline.new().run_http(self, "http://127.0.0.1:%d" % port)
		DirAccess.remove_absolute(port_file)
	else:
		check(false, "the node stub server did not start")
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	print("Online HTTP: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)
