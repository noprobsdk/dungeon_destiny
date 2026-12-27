# FR-00006: standard responses (DD-019) for sign-in, refresh, and /me used by
# the client tests. Every value is made up; none is live data.
extends RefCounted

const FR5 = preload("res://tests/FR-00005/fixtures.gd")

const ACCOUNT_ID := "0f1e2d3c-4b5a-4968-8776-655443322110"
const ACCESS_TOKEN_1 := "fr-00006-access-token-one"
const ACCESS_TOKEN_2 := "fr-00006-access-token-two"
const REFRESH_TOKEN_1 := "fr6RefreshTokenOne_000000000000000000000000"
const REFRESH_TOKEN_2 := "fr6RefreshTokenTwo_000000000000000000000000"
const WEB_CLIENT_ID := "123456789012-fr00006.apps.googleusercontent.com"


static func tokens(access_token: String, refresh_token: String, access_expires_at: String = "2099-01-01T00:15:00.000Z", created: bool = false) -> Dictionary:
	return {
		"status": "ok",
		"code": null,
		"message": "signed in",
		"data": {
			"accountId": ACCOUNT_ID,
			"accessToken": access_token,
			"accessTokenExpiresAt": access_expires_at,
			"refreshToken": refresh_token,
			"refreshTokenExpiresAt": "2099-01-30T00:00:00.000Z",
			"created": created,
		},
		"meta": FR5.meta(),
	}


static func me() -> Dictionary:
	return {
		"status": "ok",
		"code": null,
		"message": "account",
		"data": {"accountId": ACCOUNT_ID, "providers": ["google_play_games"], "createdAt": "2026-11-26T10:00:00.000Z"},
		"meta": FR5.meta(),
	}


static func error(code: String) -> Dictionary:
	return FR5.error(code)


static func version_ok() -> Dictionary:
	return FR5.version_ok(true, true)


static func health_ok() -> Dictionary:
	return FR5.health_ok()
