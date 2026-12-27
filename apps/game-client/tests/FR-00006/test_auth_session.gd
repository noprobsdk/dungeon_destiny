# FR-00006: the sign-in steps of Section 9. AuthSession decides, from the
# stored refresh token, Play Games, and the gateway's answers, whether the
# player is signed in, must press the sign-in button, needs Play Games, or
# sees a connection error. HTTP and Play Games are stubbed.
extends GutTest

const StubTransport = preload("res://tests/FR-00006/stub_transport.gd")
const StubPlayGames = preload("res://tests/FR-00006/stub_play_games.gd")
const Fixtures = preload("res://tests/FR-00006/fixtures.gd")
const STORE_PATH := "user://fr-00006-test-session.cfg"

var transport_stub: StubTransport
var play_games: StubPlayGames
var store: TokenStore
var session: AuthSession
var now := 1_900_000_000.0 - 600.0


func before_each() -> void:
	transport_stub = StubTransport.new()
	play_games = StubPlayGames.new()
	store = TokenStore.new(STORE_PATH)
	store.clear()
	# Ten minutes before the access token from _signed_in() expires.
	now = 1_900_000_000.0 - 600.0
	session = AuthSession.new(ApiClient.new(transport_stub, "https://gateway.example.test"), play_games, store, Fixtures.WEB_CLIENT_ID)
	session.clock = func() -> float: return now


func after_each() -> void:
	store.clear()


func _body(call_index: int) -> Dictionary:
	return JSON.parse_string(transport_stub.calls[call_index].body)


func _signed_in() -> void:
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1, "2030-03-17T17:46:40.000Z"))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGNED_IN)
	transport_stub.calls.clear()


# --- Start: stored refresh token ---------------------------------------------


func test_a_stored_refresh_token_signs_in_without_play_games() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGNED_IN)
	assert_eq(transport_stub.paths(), ["/auth/refresh"] as Array[String])
	assert_eq(transport_stub.calls[0].method, HTTPClient.METHOD_POST)
	assert_eq(_body(0), {"refreshToken": Fixtures.REFRESH_TOKEN_1})
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_2, "the replaced refresh token is stored")
	assert_eq(session.account_id, Fixtures.ACCOUNT_ID)
	assert_false(play_games.calls.has("sign_in_auto"), "Play Games is not asked")


func test_a_refused_refresh_falls_back_to_play_games_sign_in() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	transport_stub.queue_response(401, Fixtures.error("INVALID_REFRESH_TOKEN"))
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGNED_IN)
	assert_eq(transport_stub.paths(), ["/auth/refresh", "/auth/sign-in"] as Array[String])
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_2)


func test_a_refused_refresh_clears_the_stored_token_when_play_games_also_fails() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	play_games.signed_in = false
	transport_stub.queue_response(401, Fixtures.error("INVALID_REFRESH_TOKEN"))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_eq(store.load(), "", "a refused refresh token is not kept")


func test_a_refresh_that_cannot_reach_the_server_is_a_connection_error_and_keeps_the_token() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	transport_stub.queue_network_error("timeout")
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.CONNECTION_ERROR)
	assert_eq(outcome.result.kind, "network_error")
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_1, "the token is kept for the retry")
	assert_false(play_games.calls.has("sign_in_auto"))


func test_a_refresh_answered_with_update_required_stops_sign_in() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	transport_stub.queue_response(426, Fixtures.error("APP_UPDATE_REQUIRED"))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.UPDATE_REQUIRED)


# --- Start: Play Games ---------------------------------------------------------


func test_without_a_stored_token_play_games_signs_in_automatically() -> void:
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1, "2099-01-01T00:15:00.000Z", true))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGNED_IN)
	assert_eq(play_games.calls, ["is_available", "sign_in_auto", "server_auth_code"] as Array[String])
	assert_eq(play_games.web_client_ids, [Fixtures.WEB_CLIENT_ID] as Array[String])
	assert_eq(transport_stub.paths(), ["/auth/sign-in"] as Array[String])
	assert_eq(_body(0), {"provider": "google_play_games", "serverAuthCode": "fr-00006-server-auth-code-1"})
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_1)


func test_the_client_never_sends_an_account_id_or_player_id() -> void:
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	await session.start()
	assert_eq(_body(0).keys(), ["provider", "serverAuthCode"])


func test_when_play_games_is_not_signed_in_the_sign_in_screen_is_needed() -> void:
	play_games.signed_in = false
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_eq(transport_stub.calls.size(), 0)
	assert_false(play_games.calls.has("sign_in_manual"), "the manual sign-in waits for the button")


func test_without_play_games_on_the_device_play_games_is_needed() -> void:
	play_games.available = false
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.PLAY_GAMES_MISSING)
	assert_eq(transport_stub.calls.size(), 0)


func test_without_a_server_auth_code_the_sign_in_screen_is_needed() -> void:
	play_games.server_auth_code = ""
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_eq(transport_stub.calls.size(), 0)


func test_without_a_web_client_id_no_server_auth_code_is_requested() -> void:
	session.web_client_id = ""
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_false(play_games.calls.has("server_auth_code"))
	assert_eq(transport_stub.calls.size(), 0)


func test_a_code_google_refuses_leads_to_the_sign_in_screen() -> void:
	transport_stub.queue_response(401, Fixtures.error("SIGN_IN_FAILED"))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)


func test_sign_in_unavailable_is_a_connection_error() -> void:
	transport_stub.queue_response(503, Fixtures.error("SIGN_IN_UNAVAILABLE"))
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.CONNECTION_ERROR)
	assert_eq(outcome.result.http_status, 503)


func test_a_sign_in_that_cannot_reach_the_server_is_a_connection_error() -> void:
	transport_stub.queue_network_error("timeout")
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.CONNECTION_ERROR)


func test_a_sign_in_answer_without_tokens_is_a_connection_error() -> void:
	var broken := Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1)
	broken.data.erase("refreshToken")
	transport_stub.queue_response(200, broken)
	var outcome: Dictionary = await session.start()
	assert_eq(outcome.step, AuthSession.Step.CONNECTION_ERROR)
	assert_eq(store.load(), "")


func test_the_sign_in_button_starts_the_manual_play_games_sign_in() -> void:
	play_games.signed_in = false
	play_games.manual_sign_in_result = true
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	var outcome: Dictionary = await session.sign_in_manually()
	assert_eq(outcome.step, AuthSession.Step.SIGNED_IN)
	assert_true(play_games.calls.has("sign_in_manual"))


func test_a_cancelled_manual_sign_in_keeps_the_sign_in_screen() -> void:
	play_games.signed_in = false
	play_games.manual_sign_in_result = false
	var outcome: Dictionary = await session.sign_in_manually()
	assert_eq(outcome.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_eq(transport_stub.calls.size(), 0)


# --- Calls with the access token --------------------------------------------


func test_an_authorized_call_sends_the_access_token() -> void:
	await _signed_in()
	transport_stub.queue_response(200, Fixtures.me())
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(answer.step, AuthSession.Step.SIGNED_IN)
	assert_eq(answer.result.http_status, 200)
	assert_eq(transport_stub.header(0, "Authorization"), "Bearer " + Fixtures.ACCESS_TOKEN_1)
	assert_eq(transport_stub.calls[0].method, HTTPClient.METHOD_GET)


func test_auth_expired_refreshes_once_and_repeats_the_call() -> void:
	await _signed_in()
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2, "2030-03-17T17:46:40.000Z"))
	transport_stub.queue_response(200, Fixtures.me())
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(transport_stub.paths(), ["/me", "/auth/refresh", "/me"] as Array[String])
	assert_eq(_body(1), {"refreshToken": Fixtures.REFRESH_TOKEN_1})
	assert_eq(transport_stub.header(2, "Authorization"), "Bearer " + Fixtures.ACCESS_TOKEN_2)
	assert_eq(answer.result.http_status, 200)
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_2)


func test_a_second_auth_expired_is_not_retried_again() -> void:
	await _signed_in()
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2, "2030-03-17T17:46:40.000Z"))
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(transport_stub.calls.size(), 3, "one refresh, one repeat")
	assert_eq(answer.result.http_status, 401)


func test_the_access_token_is_refreshed_60_seconds_before_it_expires() -> void:
	await _signed_in()
	# The token expires at 1 900 000 000; 30 seconds before that is inside the
	# 60-second margin.
	now = 1_900_000_000.0 - 30.0
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2, "2030-03-17T18:01:40.000Z"))
	transport_stub.queue_response(200, Fixtures.me())
	await session.get_authorized("/me")
	assert_eq(transport_stub.paths(), ["/auth/refresh", "/me"] as Array[String])
	assert_eq(transport_stub.header(1, "Authorization"), "Bearer " + Fixtures.ACCESS_TOKEN_2)


func test_a_fresh_access_token_is_not_refreshed() -> void:
	await _signed_in()
	now = 1_900_000_000.0 - 120.0
	transport_stub.queue_response(200, Fixtures.me())
	await session.get_authorized("/me")
	assert_eq(transport_stub.paths(), ["/me"] as Array[String])


func test_a_refused_refresh_during_a_call_signs_in_with_play_games_again() -> void:
	await _signed_in()
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	transport_stub.queue_response(401, Fixtures.error("INVALID_REFRESH_TOKEN"))
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2, "2030-03-17T17:46:40.000Z"))
	transport_stub.queue_response(200, Fixtures.me())
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(transport_stub.paths(), ["/me", "/auth/refresh", "/auth/sign-in", "/me"] as Array[String])
	assert_eq(answer.step, AuthSession.Step.SIGNED_IN)
	assert_eq(answer.result.http_status, 200)


func test_a_refused_refresh_during_a_call_reports_the_sign_in_step_when_play_games_fails() -> void:
	await _signed_in()
	play_games.signed_in = false
	transport_stub.queue_response(401, Fixtures.error("AUTH_EXPIRED"))
	transport_stub.queue_response(401, Fixtures.error("INVALID_REFRESH_TOKEN"))
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(answer.step, AuthSession.Step.SIGN_IN_NEEDED)


func test_an_authorized_call_before_sign_in_needs_sign_in() -> void:
	play_games.signed_in = false
	var answer: Dictionary = await session.get_authorized("/me")
	assert_eq(answer.step, AuthSession.Step.SIGN_IN_NEEDED)
	assert_eq(transport_stub.calls.size(), 0)
