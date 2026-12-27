# FR-00006: the loading screen's sign-in step (Sections 9 and 11). After the
# version and health checks it signs in, calls GET /me, and shows the
# signed-in Ready screen, the sign-in screen, the Play Games message, or the
# connection error. HTTP and Play Games are stubbed.
extends GutTest

const StubTransport = preload("res://tests/FR-00006/stub_transport.gd")
const StubPlayGames = preload("res://tests/FR-00006/stub_play_games.gd")
const Fixtures = preload("res://tests/FR-00006/fixtures.gd")
const LoadingScreenScene = preload("res://scenes/loading_screen.tscn")
const STORE_PATH := "user://fr-00006-test-loading.cfg"

var transport_stub: StubTransport
var play_games: StubPlayGames
var store: TokenStore
var screen: LoadingScreen


func before_each() -> void:
	transport_stub = StubTransport.new()
	play_games = StubPlayGames.new()
	store = TokenStore.new(STORE_PATH)
	store.clear()
	var client := ApiClient.new(transport_stub, "https://gateway.example.test")
	screen = LoadingScreenScene.instantiate()
	screen.autostart = false
	screen.client = client
	screen.session = AuthSession.new(client, play_games, store, Fixtures.WEB_CLIENT_ID)
	add_child_autofree(screen)


func after_each() -> void:
	store.clear()


func _text(node_name: String) -> String:
	return (screen.find_child(node_name, true, false) as Label).text


func _button(node_name: String) -> Button:
	return screen.find_child(node_name, true, false) as Button


func _queue_checks() -> void:
	transport_stub.queue_response(200, Fixtures.version_ok())
	transport_stub.queue_response(200, Fixtures.health_ok())


func test_signs_in_after_the_health_check_and_shows_signed_in_with_the_account_id_start() -> void:
	_queue_checks()
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1, "2099-01-01T00:15:00.000Z", true))
	transport_stub.queue_response(200, Fixtures.me())
	await screen.run()
	assert_eq(transport_stub.paths(), ["/app/version", "/health", "/auth/sign-in", "/me"] as Array[String])
	assert_eq(screen.state, LoadingScreen.State.READY)
	assert_eq(_text("StatusLabel"), "Signed in")
	assert_eq(_text("AccountLabel"), "Account " + Fixtures.ACCOUNT_ID.substr(0, 8))
	assert_false(_text("AccountLabel").contains(Fixtures.ACCOUNT_ID), "only the first 8 characters are shown")
	assert_false(_button("SignInButton").visible)


func test_shows_signing_in_while_the_sign_in_runs() -> void:
	_queue_checks()
	play_games.signed_in = false
	# Hold the sign-in, so the check does not depend on how fast the machine is.
	play_games.hold = true
	screen.run()
	await wait_until(func() -> bool: return screen.state == LoadingScreen.State.SIGNING_IN, 2)
	assert_eq(_text("StatusLabel"), "Signing in…")
	play_games.release()
	await wait_for_signal(screen.finished, 2)


func test_a_stored_refresh_token_is_used_on_start() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	_queue_checks()
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_2, Fixtures.REFRESH_TOKEN_2))
	transport_stub.queue_response(200, Fixtures.me())
	await screen.run()
	assert_eq(transport_stub.paths(), ["/app/version", "/health", "/auth/refresh", "/me"] as Array[String])
	assert_eq(screen.state, LoadingScreen.State.READY)


func test_when_automatic_sign_in_fails_the_sign_in_screen_is_shown() -> void:
	_queue_checks()
	play_games.signed_in = false
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.SIGN_IN_REQUIRED)
	assert_true(_button("SignInButton").visible)
	assert_eq(_button("SignInButton").text, "Sign in with Play Games")
	assert_gte(_button("SignInButton").custom_minimum_size.y, LoadingScreen.MIN_BUTTON_HEIGHT, "at least 48 dp")
	assert_string_contains(_text("MessageLabel"), "Play Games account")
	assert_false(_button("RetryButton").visible)
	assert_false(play_games.calls.has("sign_in_manual"), "no new attempt without the button")


func test_the_sign_in_button_signs_in_and_shows_ready() -> void:
	_queue_checks()
	play_games.signed_in = false
	await screen.run()
	play_games.manual_sign_in_result = true
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	transport_stub.queue_response(200, Fixtures.me())
	_button("SignInButton").pressed.emit()
	await wait_for_signal(screen.finished, 2)
	assert_true(play_games.calls.has("sign_in_manual"))
	assert_eq(screen.state, LoadingScreen.State.READY)
	assert_eq(_text("StatusLabel"), "Signed in")
	assert_false(_button("SignInButton").visible)


func test_a_cancelled_manual_sign_in_shows_the_sign_in_screen_again() -> void:
	_queue_checks()
	play_games.signed_in = false
	await screen.run()
	play_games.manual_sign_in_result = false
	_button("SignInButton").pressed.emit()
	await wait_for_signal(screen.finished, 2)
	assert_eq(screen.state, LoadingScreen.State.SIGN_IN_REQUIRED)
	assert_true(_button("SignInButton").visible)


func test_without_play_games_the_screen_says_play_games_is_needed() -> void:
	_queue_checks()
	play_games.available = false
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.PLAY_GAMES_MISSING)
	assert_string_contains(_text("MessageLabel"), "Google Play Games")
	assert_false(_button("SignInButton").visible)
	assert_true(_button("RetryButton").visible)


func test_a_connection_error_during_sign_in_uses_the_connection_error_screen() -> void:
	_queue_checks()
	transport_stub.queue_response(503, Fixtures.error("SIGN_IN_UNAVAILABLE"))
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.CONNECTION_ERROR)
	assert_true(_button("RetryButton").visible)
	assert_string_contains(_text("RequestIdLabel"), "99999999-2222-4333-8444-555555555555")


func test_a_failing_me_call_is_a_connection_error() -> void:
	_queue_checks()
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	transport_stub.queue_response(500, Fixtures.error("INTERNAL_ERROR"))
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.CONNECTION_ERROR)


func test_update_required_during_sign_in_shows_update_required() -> void:
	_queue_checks()
	transport_stub.queue_response(426, Fixtures.error("APP_UPDATE_REQUIRED"))
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.UPDATE_REQUIRED)


func test_retry_after_a_sign_in_connection_error_signs_in() -> void:
	_queue_checks()
	transport_stub.queue_network_error("timeout")
	await screen.run()
	assert_eq(screen.state, LoadingScreen.State.CONNECTION_ERROR)
	_queue_checks()
	transport_stub.queue_response(200, Fixtures.tokens(Fixtures.ACCESS_TOKEN_1, Fixtures.REFRESH_TOKEN_1))
	transport_stub.queue_response(200, Fixtures.me())
	_button("RetryButton").pressed.emit()
	await wait_for_signal(screen.finished, 2)
	assert_eq(screen.state, LoadingScreen.State.READY)
