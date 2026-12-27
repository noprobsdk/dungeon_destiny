# FR-00006: adds the Play Games plugin to the Android Gradle build.
#
# - the plugin's AAR, built from android/plugins/play_games by
#   devops/game-client/build-apk.sh into addons/play_games/bin/ (not
#   committed);
# - Google's Play Games Services library, pinned to one version, which must
#   match android/plugins/play_games/build.gradle (checked by a test);
# - the Play Games project ID as the manifest's APP_ID. "\u003" plus the first
#   digit is that digit, written as an escape so Android keeps the ID as text
#   instead of turning it into a number.
@tool
extends EditorExportPlugin

const AAR := "play_games/bin/play_games.aar"
const DEPENDENCY := "com.google.android.gms:play-services-games-v2:22.1.0"


func _get_name() -> String:
	return "PlayGames"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray([AAR])


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray([DEPENDENCY])


func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	var project_id: String = ProjectSettings.get_setting(PlayGamesService.PROJECT_ID_SETTING, "")
	if not project_id.is_valid_int():
		push_error("%s must be the Play Games project ID (digits only)." % PlayGamesService.PROJECT_ID_SETTING)
		return ""
	return '<meta-data android:name="com.google.android.gms.games.APP_ID" android:value="\\u003%s" />' % project_id
