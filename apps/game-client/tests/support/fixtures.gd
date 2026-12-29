# Standard responses (DD-019) used by the client tests: the version check,
# health, errors, sign-in, refresh, and /me. Every value is made up; none is
# live data.
extends RefCounted


static func meta(request_id: String = "11111111-2222-4333-8444-555555555555") -> Dictionary:
	return {
		"requestId": request_id,
		"timestamp": "2026-11-08T10:00:00.000Z",
		"service": "gateway",
		"environment": "dev",
		"version": {"id": "version-id", "tag": "dev-20261108-100000", "createdAt": "2026-11-08T09:59:00.000Z"},
	}


const UPDATE_URL := "https://store.example.test/dungeon-destiny"


static func version_ok(supported: bool = true, up_to_date: bool = true, update_url: Variant = UPDATE_URL) -> Dictionary:
	return {
		"status": "ok",
		"code": null,
		"message": "version checked",
		"data": {
			"platform": "android",
			"build": 1,
			"minimumBuild": 1 if supported else 2,
			"recommendedBuild": 1 if up_to_date else 2,
			"supported": supported,
			"upToDate": up_to_date,
			"updateUrl": update_url,
		},
		"meta": meta(),
	}


static func health_ok() -> Dictionary:
	return {"status": "ok", "code": null, "message": "gateway is running", "data": null, "meta": meta()}


static func error(code: String, request_id: String = "99999999-2222-4333-8444-555555555555") -> Dictionary:
	return {"status": "error", "code": code, "message": "error", "data": null, "meta": meta(request_id)}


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
		"meta": meta(),
	}


static func me() -> Dictionary:
	return {
		"status": "ok",
		"code": null,
		"message": "account",
		"data": {"accountId": ACCOUNT_ID, "providers": ["google_play_games"], "createdAt": "2026-11-26T10:00:00.000Z"},
		"meta": meta(),
	}
