# FR-00006: the game's side of the Play Games Android plugin
# (android/plugins/play_games). The plugin is a Godot singleton named
# PlayGames with four methods; their results arrive as signals. Without the
# plugin (on a desktop, in tests, or in an APK built without it) Play Games is
# reported as not available.
#
# The class is named PlayGamesService, not PlayGames: on Android the plugin's
# singleton PlayGames is a global name too, and it would hide a class of the
# same name, so PlayGames.new() would call the plugin (found on the tablet).
class_name PlayGamesService
extends RefCounted

const SINGLETON := "PlayGames"
const PROJECT_ID_SETTING := "dungeon_destiny/play_games/project_id"
const WEB_CLIENT_ID_SETTING := "dungeon_destiny/play_games/web_client_id"

var _plugin: Object


func _init() -> void:
	if Engine.has_singleton(SINGLETON):
		_plugin = Engine.get_singleton(SINGLETON)


static func web_client_id() -> String:
	return ProjectSettings.get_setting(WEB_CLIENT_ID_SETTING, "")


func is_available() -> bool:
	return _plugin != null and _plugin.isAvailable()


# interactive false asks whether Play Games already signed the player in
# (it does so by itself when the app starts); true shows Play Games' own
# sign-in. Returns whether the player is signed in.
func sign_in(interactive: bool) -> bool:
	if _plugin == null:
		return false
	if interactive:
		_plugin.signIn()
	else:
		_plugin.isAuthenticated()
	var signed_in: bool = await _plugin.sign_in_finished
	return signed_in


# A one-time server auth code for the gateway's web OAuth client, or "" when
# Play Games gives none.
func request_server_auth_code(p_web_client_id: String) -> String:
	if _plugin == null:
		return ""
	_plugin.requestServerAuthCode(p_web_client_id)
	var code: String = await _plugin.server_auth_code_finished
	return code
