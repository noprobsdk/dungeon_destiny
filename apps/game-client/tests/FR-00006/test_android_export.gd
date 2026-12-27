# FR-00006: the Play Games settings, the Play Games plugin, and the Android
# export preset (Section 7, Godot client and APK build).
extends GutTest

const PLUGIN_ROOT := "res://android/plugins/play_games"
const EXPORT_PLUGIN := "res://addons/play_games/export_plugin.gd"

var preset := ConfigFile.new()


func before_all() -> void:
	assert_eq(preset.load("res://export_presets.cfg"), OK, "export_presets.cfg loads")


func _android_options() -> String:
	for section in preset.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			if preset.get_value(section, "platform", "") == "Android":
				return section + ".options"
	return ""


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(ProjectSettings.globalize_path(path))


func test_the_play_games_project_id_is_a_project_setting() -> void:
	var project_id: String = ProjectSettings.get_setting(PlayGamesService.PROJECT_ID_SETTING, "")
	assert_eq(project_id, "196464126023")
	assert_true(project_id.is_valid_int(), "digits only")


func test_the_web_client_id_is_a_project_setting_for_a_google_web_client() -> void:
	assert_true(ProjectSettings.has_setting(PlayGamesService.WEB_CLIENT_ID_SETTING))
	var web_client_id: String = ProjectSettings.get_setting(PlayGamesService.WEB_CLIENT_ID_SETTING, "")
	if web_client_id.is_empty():
		pending("The web OAuth client ID is not set yet.")
		return
	assert_string_ends_with(web_client_id, ".apps.googleusercontent.com")


func test_the_export_preset_uses_the_gradle_build() -> void:
	assert_true(preset.get_value(_android_options(), "gradle_build/use_gradle_build", false))


func test_the_app_is_excluded_from_android_backup() -> void:
	assert_false(preset.get_value(_android_options(), "user_data_backup/allow", true))


func test_the_play_games_plugin_also_excludes_the_app_from_device_transfer() -> void:
	var manifest := _read(PLUGIN_ROOT + "/src/main/AndroidManifest.xml")
	assert_string_contains(manifest, "android:dataExtractionRules=\"@xml/dd_data_extraction_rules\"")
	var rules := _read(PLUGIN_ROOT + "/src/main/res/xml/dd_data_extraction_rules.xml")
	assert_string_contains(rules, "<cloud-backup>")
	assert_string_contains(rules, "<device-transfer>")
	for domain in ["root", "file", "database", "sharedpref", "external"]:
		assert_eq(rules.count("<exclude domain=\"%s\" path=\".\" />" % domain), 2, "%s is excluded from both" % domain)


func test_the_export_plugin_is_enabled() -> void:
	var enabled: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	assert_has(enabled, "res://addons/play_games/plugin.cfg")


func test_the_plugin_registers_as_play_games_with_godot() -> void:
	var manifest := _read(PLUGIN_ROOT + "/src/main/AndroidManifest.xml")
	assert_string_contains(manifest, "android:name=\"org.godotengine.plugin.v2.PlayGames\"")
	assert_string_contains(manifest, "android:value=\"com.dungeondestiny.playgames.PlayGamesPlugin\"")
	assert_eq(PlayGamesService.SINGLETON, "PlayGames")


func test_the_plugin_exposes_only_the_three_sign_in_methods() -> void:
	var source := _read(PLUGIN_ROOT + "/src/main/java/com/dungeondestiny/playgames/PlayGamesPlugin.kt")
	assert_eq(source.count("@UsedByGodot"), 4, "isAvailable, signIn, isAuthenticated, requestServerAuthCode")
	for method in ["fun isAvailable(", "fun signIn(", "fun isAuthenticated(", "fun requestServerAuthCode("]:
		assert_string_contains(source, method)


func test_play_games_services_is_pinned_to_one_version_in_both_places() -> void:
	var gradle := _read(PLUGIN_ROOT + "/build.gradle")
	var export_plugin := _read(EXPORT_PLUGIN)
	var regex := RegEx.create_from_string("com\\.google\\.android\\.gms:play-services-games-v2:(\\d+\\.\\d+\\.\\d+)")
	var in_gradle := regex.search(gradle)
	var in_export := regex.search(export_plugin)
	assert_not_null(in_gradle, "build.gradle pins a version")
	assert_not_null(in_export, "the export plugin pins a version")
	if in_gradle and in_export:
		assert_eq(in_gradle.get_string(1), in_export.get_string(1))


func test_the_export_plugin_adds_the_play_games_project_id_to_the_manifest() -> void:
	var export_plugin := _read(EXPORT_PLUGIN)
	assert_string_contains(export_plugin, "com.google.android.gms.games.APP_ID")
	assert_string_contains(export_plugin, "PlayGamesService.PROJECT_ID_SETTING")


func test_the_plugin_source_is_hidden_from_godot() -> void:
	assert_true(FileAccess.file_exists(PLUGIN_ROOT + "/.gdignore"))


func test_the_wrapper_class_is_not_named_like_the_plugin_singleton() -> void:
	# On Android, Engine singletons are global names that hide a class_name of
	# the same name, so the wrapper must use another name.
	var wrapper := load("res://scripts/play_games.gd") as Script
	assert_eq(wrapper.get_global_name(), &"PlayGamesService")
	assert_ne(String(wrapper.get_global_name()), PlayGamesService.SINGLETON)
