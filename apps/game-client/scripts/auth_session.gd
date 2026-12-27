# FR-00006: signs the player in and keeps the session (Section 9, DD-024).
#
# On start it uses the stored refresh token; if there is none, or the gateway
# refuses it, it asks Play Games, which signs the player in by itself when the
# app starts, for a one-time server auth code and sends it to
# POST /auth/sign-in. The gateway, not the app, decides who the player is.
#
# The access token is kept only in memory and renewed 60 seconds before it
# expires. A call answered with AUTH_EXPIRED is refreshed once and repeated.
# Only the refresh token is stored, in TokenStore. Nothing here logs a token,
# a server auth code, or the account_id.
class_name AuthSession
extends RefCounted

enum Step { SIGNED_IN, SIGN_IN_NEEDED, PLAY_GAMES_MISSING, CONNECTION_ERROR, UPDATE_REQUIRED }

const PROVIDER := "google_play_games"
const REFRESH_MARGIN_SECONDS := 60.0
const EXPIRY_FORMAT := "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(\\.\\d+)?Z$"

var client: ApiClient
# PlayGames in the app; a stand-in in tests.
var play_games: Object
var store: TokenStore
var web_client_id: String
# The current time in Unix seconds. Tests replace it.
var clock: Callable = Callable(Time, "get_unix_time_from_system")
var account_id := ""

var _access_token := ""
var _access_expires_at := 0.0


func _init(p_client: ApiClient, p_play_games: Object, p_store: TokenStore, p_web_client_id: String) -> void:
	client = p_client
	play_games = p_play_games
	store = p_store
	web_client_id = p_web_client_id


# Returns {step: Step, result}; result is the gateway's answer when there is
# one, for the connection error screen.
func start() -> Dictionary:
	return await _renew()


# The sign-in screen's button: Play Games' own sign-in, then the gateway.
func sign_in_manually() -> Dictionary:
	return await _sign_in_with_play_games(true)


# Calls a path with the access token. Returns {step, result}: step is
# SIGNED_IN with the call's result, or the sign-in step that stopped it.
func get_authorized(path: String) -> Dictionary:
	if _access_token.is_empty() or clock.call() >= _access_expires_at - REFRESH_MARGIN_SECONDS:
		var renewed := await _renew()
		if renewed.step != Step.SIGNED_IN:
			return renewed
	var result := await _call(path)
	if _is_error(result, 401, "AUTH_EXPIRED"):
		print("[auth] %s: the access token expired; refreshing once" % path)
		var renewed := await _renew()
		if renewed.step != Step.SIGNED_IN:
			return renewed
		result = await _call(path)
	return {"step": Step.SIGNED_IN, "result": result}


func _call(path: String) -> Dictionary:
	return await client.get_json(path, PackedStringArray(["Authorization: Bearer " + _access_token]))


# The stored refresh token first; Play Games when there is none or it is
# refused.
func _renew() -> Dictionary:
	var stored := store.load()
	if not stored.is_empty():
		var refreshed := await _refresh(stored)
		if not refreshed.get("refused", false):
			return refreshed
	return await _sign_in_with_play_games(false)


func _refresh(refresh_token: String) -> Dictionary:
	print("[auth] refreshing the session with /auth/refresh")
	var result: Dictionary = await client.post_json("/auth/refresh", {"refreshToken": refresh_token})
	if _is_error(result, 401, "INVALID_REFRESH_TOKEN") or _is_error(result, 400, "INVALID_REQUEST"):
		print("[auth] the stored refresh token was refused; signing in with Play Games")
		store.clear()
		_access_token = ""
		return {"step": Step.SIGN_IN_NEEDED, "result": result, "refused": true}
	return _accept(result)


func _sign_in_with_play_games(interactive: bool) -> Dictionary:
	if not play_games.is_available():
		print("[auth] Play Games is not available on this device")
		return {"step": Step.PLAY_GAMES_MISSING, "result": {}}
	print("[auth] Play Games %s sign-in" % ("manual" if interactive else "automatic"))
	var signed_in: bool = await play_games.sign_in(interactive)
	if not signed_in:
		print("[auth] Play Games did not sign the player in")
		return {"step": Step.SIGN_IN_NEEDED, "result": {}}
	if web_client_id.is_empty():
		print("[auth] no web OAuth client ID is configured (%s)" % PlayGamesService.WEB_CLIENT_ID_SETTING)
		return {"step": Step.SIGN_IN_NEEDED, "result": {}}
	var code: String = await play_games.request_server_auth_code(web_client_id)
	if code.is_empty():
		print("[auth] Play Games gave no server auth code")
		return {"step": Step.SIGN_IN_NEEDED, "result": {}}
	print("[auth] signing in with /auth/sign-in")
	var result: Dictionary = await client.post_json("/auth/sign-in", {"provider": PROVIDER, "serverAuthCode": code})
	if _is_error(result, 401, "SIGN_IN_FAILED"):
		print("[auth] Google refused the sign-in")
		return {"step": Step.SIGN_IN_NEEDED, "result": result}
	return _accept(result)


# Takes the tokens from a sign-in or refresh answer.
func _accept(result: Dictionary) -> Dictionary:
	match VersionCheck.health_outcome(result):
		VersionCheck.Outcome.UPDATE_REQUIRED:
			return {"step": Step.UPDATE_REQUIRED, "result": result}
		VersionCheck.Outcome.CONNECTION_ERROR:
			return {"step": Step.CONNECTION_ERROR, "result": result}
	var data: Variant = result.body.data
	var expires_at := _expiry(data.get("accessTokenExpiresAt") if data is Dictionary else null)
	if (
		not data is Dictionary
		or not _is_text(data.get("accountId"))
		or not _is_text(data.get("accessToken"))
		or not _is_text(data.get("refreshToken"))
		or expires_at <= 0.0
	):
		print("[auth] the sign-in answer has no usable tokens")
		return {"step": Step.CONNECTION_ERROR, "result": result}
	store.save(data.refreshToken)
	_access_token = data.accessToken
	_access_expires_at = expires_at
	account_id = data.accountId
	print("[auth] signed in")
	return {"step": Step.SIGNED_IN, "result": result}


static func _expiry(value: Variant) -> float:
	if not value is String or RegEx.create_from_string(EXPIRY_FORMAT).search(value) == null:
		return 0.0
	return float(Time.get_unix_time_from_datetime_string((value as String).substr(0, 19)))


static func _is_text(value: Variant) -> bool:
	return value is String and not (value as String).is_empty()


static func _is_error(result: Dictionary, http_status: int, code: String) -> bool:
	return (
		result.get("kind") == "response"
		and result.get("valid", false)
		and result.http_status == http_status
		and result.body.code == code
	)
