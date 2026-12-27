# FR-00006: the refresh token is kept only in the app's private storage
# (Section 7, Tokens).
extends GutTest

const Fixtures = preload("res://tests/FR-00006/fixtures.gd")
const STORE_PATH := "user://fr-00006-test-store.cfg"

var store: TokenStore


func before_each() -> void:
	store = TokenStore.new(STORE_PATH)
	store.clear()


func after_each() -> void:
	store.clear()


func test_the_app_stores_its_token_in_private_user_storage() -> void:
	assert_string_starts_with(TokenStore.DEFAULT_PATH, "user://")
	assert_eq(TokenStore.new().path, TokenStore.DEFAULT_PATH)


func test_private_storage_is_not_shared_with_other_apps() -> void:
	# user:// is the app's own folder on Android unless the project uses a
	# custom user folder outside it.
	assert_false(ProjectSettings.get_setting("application/config/use_custom_user_dir", false))


func test_a_saved_token_is_loaded_again_by_a_new_store() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	assert_eq(TokenStore.new(STORE_PATH).load(), Fixtures.REFRESH_TOKEN_1)


func test_saving_replaces_the_previous_token() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	store.save(Fixtures.REFRESH_TOKEN_2)
	assert_eq(store.load(), Fixtures.REFRESH_TOKEN_2)


func test_without_a_saved_token_load_returns_empty() -> void:
	assert_eq(store.load(), "")


func test_clear_removes_the_token_file() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	store.clear()
	assert_eq(store.load(), "")
	assert_false(FileAccess.file_exists(STORE_PATH))


func test_only_the_refresh_token_is_written() -> void:
	store.save(Fixtures.REFRESH_TOKEN_1)
	var text := FileAccess.get_file_as_string(STORE_PATH)
	assert_string_contains(text, Fixtures.REFRESH_TOKEN_1)
	assert_false(text.contains(Fixtures.ACCESS_TOKEN_1))
	assert_false(text.contains(Fixtures.ACCOUNT_ID))
