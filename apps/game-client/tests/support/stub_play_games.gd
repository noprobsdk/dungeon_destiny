# FR-00006: a stand-in for the PlayGames wrapper. Tests set what Play Games
# answers; it records what the game asked for.
extends RefCounted

var available := true
# The answer to the automatic check (isAuthenticated).
var signed_in := true
# The answer to the manual sign-in (signIn).
var manual_sign_in_result := true
# The server auth code handed out, or "" when Play Games gives none.
var server_auth_code := "fr-00006-server-auth-code-1"
var calls: Array[String] = []
var web_client_ids: Array[String] = []
# When true, sign_in waits for release() instead of one frame, so a test can
# look at the screen while the sign-in is still running.
var hold := false

signal _released


func release() -> void:
	hold = false
	_released.emit()


func is_available() -> bool:
	calls.append("is_available")
	return available


func sign_in(interactive: bool) -> bool:
	if hold:
		await _released
	else:
		await Engine.get_main_loop().process_frame
	calls.append("sign_in_manual" if interactive else "sign_in_auto")
	if interactive:
		signed_in = manual_sign_in_result
	return signed_in


func request_server_auth_code(web_client_id: String) -> String:
	await Engine.get_main_loop().process_frame
	calls.append("server_auth_code")
	web_client_ids.append(web_client_id)
	return server_auth_code
