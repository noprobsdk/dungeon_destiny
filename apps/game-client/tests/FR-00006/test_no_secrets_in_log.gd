# FR-00006: the client logs each sign-in step and the requestId of each
# response, but never a token or a server auth code (Section 13). A logger
# added to the engine captures every printed line while the sign-in, the
# refresh, and an authorized call run.
extends GutTest

const StubTransport = preload("res://tests/FR-00006/stub_transport.gd")
const StubPlayGames = preload("res://tests/FR-00006/stub_play_games.gd")
const Fixtures = preload("res://tests/FR-00006/fixtures.gd")
const STORE_PATH := "user://fr-00006-test-log.cfg"


class CapturingLogger:
	extends Logger
	var lines: Array[String] = []
	var mutex := Mutex.new()

	func _log_message(message: String, _error: bool) -> void:
		mutex.lock()
		lines.append(message)
		mutex.unlock()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		mutex.lock()
		lines.append("%s %s" % [code, rationale])
		mutex.unlock()

	func text() -> String:
		mutex.lock()
		var joined := "\n".join(lines)
		mutex.unlock()
		return joined


var logger: CapturingLogger
var store: TokenStore


func before_each() -> void:
	logger = CapturingLogger.new()
	OS.add_logger(logger)
	store = TokenStore.new(STORE_PATH)
	store.clear()


func after_each() -> void:
	OS.remove_logger(logger)
	store.clear()


func test_sign_in_refresh_and_calls_log_steps_and_request_ids_but_no_token_or_code() -> void:
	var transport_stub := StubTransport.new()
	var play_games := StubPlayGames.new()
	var session := AuthSession.new(ApiClient.new(transport_stub, "https://gateway.example.test"), play_games, store, Fixtures.WEB_CLIENT_ID)
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	await session.start()
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2))
	transport_stub.queue_response(200, Fixtures.me())
	await session.get_authorized("/me")
	var logged := logger.text()
	assert_string_contains(logged, "/auth/sign-in", "the sign-in step is logged")
	assert_string_contains(logged, "/auth/refresh", "the refresh step is logged")
	assert_string_contains(logged, "11111111-2222-4333-8444-555555555555", "the requestId is logged")
	for secret: String in [Fixtures.ACCESS_TOKEN_1, Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_1, Fixtures.REFRESH_TOKEN_2, play_games.server_auth_code]:
		assert_false(logged.contains(secret), "the log does not contain a token or code")
	assert_false(logged.contains(Fixtures.ACCOUNT_ID), "the log does not contain the full account_id")
