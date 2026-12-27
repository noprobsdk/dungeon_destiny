# FR-00006: keeps the refresh token in the app's private storage (DD-024).
# On Android, user:// is the app's own internal folder, which other apps
# cannot read, and the app is excluded from backup and device transfer, so the
# token never leaves the device. The access token is never stored.
class_name TokenStore
extends RefCounted

const DEFAULT_PATH := "user://session.cfg"
const SECTION := "session"
const KEY := "refresh_token"

var path: String


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func save(refresh_token: String) -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, KEY, refresh_token)
	var error := file.save(path)
	if error != OK:
		print("[auth] could not store the refresh token (%d)" % error)


# The stored refresh token, or "" when there is none.
func load() -> String:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return ""
	var value: Variant = file.get_value(SECTION, KEY, "")
	return value if value is String else ""


func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
