// FR-00006: the Play Games Android plugin for the Dungeon Destiny client.
//
// A Godot Android plugin (v2) named PlayGames. It uses Google's Play Games
// Services v2 and exposes only what sign-in needs: whether Play Games can run,
// the automatic sign-in state, the manual sign-in, and a one-time server auth
// code for the gateway's web OAuth client. Results are sent to the game as
// signals. Nothing here logs a server auth code or a player ID.
package com.dungeondestiny.playgames

import android.app.Activity
import android.util.Log
import com.google.android.gms.common.api.ApiException
import android.view.View
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.games.PlayGames
import com.google.android.gms.games.PlayGamesSdk
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

class PlayGamesPlugin(godot: Godot) : GodotPlugin(godot) {

    override fun getPluginName(): String = "PlayGames"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        SignalInfo(SIGN_IN_FINISHED, Boolean::class.javaObjectType),
        SignalInfo(SERVER_AUTH_CODE_FINISHED, String::class.java),
    )

    override fun onMainCreate(activity: Activity?): View? {
        activity?.let { PlayGamesSdk.initialize(it) }
        return null
    }

    // Whether Google Play services, which Play Games runs on, is ready.
    @UsedByGodot
    fun isAvailable(): Boolean {
        val current = activity ?: return false
        return GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(current) == ConnectionResult.SUCCESS
    }

    // Whether Play Games signed the player in when the app started.
    @UsedByGodot
    fun isAuthenticated() {
        val current = activity ?: return emitSignIn(false)
        PlayGames.getGamesSignInClient(current).isAuthenticated().addOnCompleteListener { task ->
            if (!task.isSuccessful) Log.w(TAG, "isAuthenticated failed: ${describe(task.exception)}")
            emitSignIn(task.isSuccessful && task.result.isAuthenticated)
        }
    }

    // Play Games' own sign-in, started by the sign-in button.
    @UsedByGodot
    fun signIn() {
        val current = activity ?: return emitSignIn(false)
        PlayGames.getGamesSignInClient(current).signIn().addOnCompleteListener { task ->
            if (!task.isSuccessful) Log.w(TAG, "signIn failed: ${describe(task.exception)}")
            emitSignIn(task.isSuccessful && task.result.isAuthenticated)
        }
    }

    // A one-time server auth code for webClientId, or "" when there is none.
    @UsedByGodot
    fun requestServerAuthCode(webClientId: String) {
        val current = activity ?: return emitCode("")
        PlayGames.getGamesSignInClient(current)
            .requestServerSideAccess(webClientId, false)
            .addOnCompleteListener { task ->
                if (!task.isSuccessful) Log.w(TAG, "requestServerSideAccess failed: ${describe(task.exception)}")
                emitCode(if (task.isSuccessful) task.result.orEmpty() else "")
            }
    }

    // The exception's class and, for Google's ApiException, its status code
    // (CommonStatusCodes): never a token, code, or player ID.
    private fun describe(error: Exception?): String {
        val status = (error as? ApiException)?.statusCode
        return "${error?.javaClass?.simpleName}" + (status?.let { " status $it" } ?: "")
    }

    private fun emitSignIn(signedIn: Boolean) {
        runOnRenderThread { emitSignal(SIGN_IN_FINISHED, signedIn) }
    }

    private fun emitCode(code: String) {
        runOnRenderThread { emitSignal(SERVER_AUTH_CODE_FINISHED, code) }
    }

    private companion object {
        const val TAG = "DDPlayGames"
        const val SIGN_IN_FINISHED = "sign_in_finished"
        const val SERVER_AUTH_CODE_FINISHED = "server_auth_code_finished"
    }
}
