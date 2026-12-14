## Release configuration: the SDK packages that the build scripts install must cover the target in the presets.
class_name SuiteRelease
extends RefCounted


func run(t: Object) -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var re := RegEx.create_from_string('gradle_build/target_sdk="(\\d+)"')
	var targets := re.search_all(presets).map(func(m: RegExMatch) -> String: return m.get_string(1))
	t.check(targets.size() == 2 and targets[0] == targets[1], "both Android presets share one target SDK")
	if targets.is_empty():
		return
	var api: String = targets[0]
	var workflow := FileAccess.get_file_as_string("res://.github/workflows/android-release.yml")
	t.check("platforms;android-%s" % api in workflow, "release workflow installs platform " + api)
	t.check("build-tools;%s.0.0" % api in workflow, "release workflow installs build-tools " + api)
	var setup := FileAccess.get_file_as_string("res://tools/android_setup.sh")
	t.check("android-%s" % api in setup, "local setup installs platform " + api)
	t.check("%s.0.0" % api in setup.get_slice("BUILD_TOOLS=", 1).get_slice("\n", 0), "local setup installs build-tools " + api)
