# FR-00006 implementation report

Implementation of [FR-00006: Play Games sign-in](README.md). This report
contains no credentials, keys, tokens, server auth codes, Play Games player
IDs, full `account_id` values, email addresses, device serial numbers, or the
full `gateway` address. Account IDs are shortened to 8 characters, as the app
shows them.

## Created and changed

| Path | Result |
|---|---|
| `apps/player/` | New `player` Worker (`dd-dev-player`): Player D1 schema in Drizzle, the first migration `0000_accounts.sql` (`accounts`, `account_sign_ins`, `refresh_tokens`), and the Account service as an RPC `WorkerEntrypoint`. |
| `apps/gateway/src/player-identity/` | Player Identity: `POST /auth/sign-in` (Play Games server auth code exchanged with Google), `POST /auth/refresh` (rotating refresh token), `GET /me`, Ed25519 access tokens, and the `PLAYER` service binding. |
| `apps/gateway/src/api-gateway/request-log.ts`, `apps/gateway/src/index.ts` | `accountId` in the request log for calls made with a valid access token. |
| `apps/gateway/wrangler.jsonc`, `worker-configuration.d.ts` | The `PLAYER` binding, `GOOGLE_OAUTH_CLIENT_ID` (the web OAuth client ID), and both secrets in `secrets.required`. |
| `packages/contracts/src/` | The sign-in, refresh, and `/me` contracts, the `player` RPC types, and the new error codes. |
| `infra/terraform/envs/dev/player.tf` | The `dd-dev-player` Worker and Player D1 (EU jurisdiction). |
| `apps/game-client/scripts/` | `auth_session.gd` (refresh first, then automatic Play Games sign-in, sign-in screen, Play Games missing, refresh 60 seconds before expiry, one retry on `AUTH_EXPIRED`), `token_store.gd` (`user://`), `play_games.gd` (class `PlayGamesService`), and the signed-in Ready screen in `loading_screen.gd`. |
| `apps/game-client/android/plugins/play_games/` | Kotlin Godot plugin with `play-services-games-v2` 22.1.0: automatic sign-in, sign-in, and the server auth code; logs the `ApiException` status code. |
| `apps/game-client/addons/play_games/` | Export plugin that adds the AAR, its dependency, and the Play Games `APP_ID`. |
| `apps/game-client/project.godot`, `export_presets.cfg` | Play Games project ID `196464126023`, the web OAuth client ID, the Gradle build, and backup and device transfer excluded. |
| `apps/game-client/dev-upload-key.sha1` | The SHA-1 of the dev upload key registered with Google (a public fingerprint). |
| `devops/player-identity/new-signing-key.sh` | Owner-run: makes the Ed25519 signing key and stores it as a secret without showing it. |
| `devops/game-client/build-apk.sh`, `device-bridge.sh`, `devops/onboarding.sh` | The dev upload key check; `--install-only`; Windows `adb.exe` output read with CR LF; adb found in `~/Tools/platform-tools`. |
| `devops/env.sh` | Loads the credentials, pnpm, and the Terraform variables into the shell. |
| `devops/db/player-query.sh` | Read-only Player D1 queries with shortened account IDs. |
| `devops/player-identity/check-dev.sh` | The read-only server checks of Section 16 in one run. |
| `devops/logs/tail.sh` | An `account` column with the first 8 characters of `accountId`. |
| `devops/README.md` | How-tos for the new tools and the `accountId` log field. |
| `tests/FR-00006/`, `apps/game-client/tests/FR-00006/` | The FR-00006 Vitest, shell, and GUT tests. |
| `tests/deployed/` | General deployed suites: `gateway.sh`, `studio.sh`, run by `dev.sh` (deviation 6). |
| `tests/fr/FR-00001/`, `FR-00003/`, `FR-00005/`, `FR-00006/` | The earlier per-FR deployed tests, moved here as history (deviation 6). |
| `AGENTS.md`, `devops/README.md`, `tests/README.md` | `AGENTS.md` keeps only general agent rules and points to `devops/README.md` (Command reference) and the new `tests/README.md`, which hold every project command and test, including FR-00006's (deviation 8). |

Final deployed state: `dd-dev-player` with Player D1 and migration
`0000_accounts.sql` applied; `dd-dev-gateway` version `31541e8d` (tag
`dev-20261227-123128`) with Player Identity and both secrets set by the
project owner; `terraform plan` reports no changes. Code commits: `75ac0d9`
(server) and `b62cb89` (client, tools, tests).

Google setup (2026-12-27, in the owner's Chrome with the owner's approval):
Google Cloud project `dungeon-destiny`; Play Games Services project
`196464126023`; OAuth consent screen External, in Testing, with the owner as
test user; an Android OAuth client for `com.dungeondestiny.game.dev` with the
dev upload key SHA-1 and a web OAuth client, both Play Games credentials; the
owner's account is a Play Games tester. The Play Games configuration is not
published, which testers do not need.

## Implementation decisions

Decisions 1 to 10 were approved by the project owner on 2026-11-12, before
the tests were written (recorded in `doc/todo.md`):

| # | Decision |
|---|---|
| 1 | `jose` 6.2.12, `EdDSA` only. |
| 2 | `zod` 4.6.5 for request validation. |
| 3 | Drizzle 0.45.4 and drizzle-kit in `player`, binding `PLAYER_D1`, RPC `WorkerEntrypoint`; `gateway` binding `PLAYER`. |
| 4 | `infra/terraform/envs/dev/player.tf`. |
| 5 | The first sign-in in one D1 batch with `INSERT … ON CONFLICT`. |
| 6 | Times as ISO 8601 UTC text. |
| 7 | Google stubbed with a `fetch` mock in Vitest. |
| 8 | The owner runs `devops/player-identity/new-signing-key.sh`. |
| 9 | Tests in `tests/FR-00006/`. |
| 10 | The client refreshes 60 seconds before the access token expires. |

## Approved deviations

1. **Raw D1 statements in `player`** (approved with `75ac0d9`). Drizzle is
   used for the schema and the migrations only; the Account service uses D1
   statements, so the first sign-in fits in one batch.
2. **`player` failures answer 503 `SIGN_IN_UNAVAILABLE`** (approved with
   `75ac0d9`).
3. **Player D1 in the EU jurisdiction** (approved with `75ac0d9`).
4. **The `PLAYER` binding in Wrangler** (approved with `75ac0d9`), and
   `GOOGLE_OAUTH_CLIENT_ID` empty until the web client existed; set on
   2026-12-27.
5. **The GDScript class is `PlayGamesService`, not `PlayGames`** (2026-12-27).
   On Android, the plugin singleton `PlayGames` hides a global class of the
   same name: the tablet stopped with "Nonexistent function 'new' in base
   'JNISingleton'". A test now checks that the names differ.
6. **Deployed tests by component** (asked for by the owner on 2026-12-27).
   Later Feature Requests change earlier behaviour, so old per-FR deployed
   tests fail. `tests/deployed/` holds general suites that describe the
   current state; the per-FR deployed tests moved to `tests/fr/` as history.
   The wider move is planned as FR-00007 (DD-025).
7. **Owner tools not in the scope list** (2026-12-27): `devops/env.sh`,
   `devops/db/player-query.sh`, `devops/player-identity/check-dev.sh`, the
   `account` column in `devops/logs/tail.sh`, and `build-apk.sh
   --install-only`.
8. **Commands in `devops/README.md` and `tests/README.md`, not `AGENTS.md`**
   (approved by the owner on 2026-12-27). Section 14 says the test commands
   are added to `AGENTS.md`. The owner decided that `AGENTS.md` holds no
   project-specific content: every command, the earlier Feature Requests'
   included, moved to `devops/README.md` and `tests/README.md`. `doc/` is not
   updated backwards for this; documents that still name `AGENTS.md` or the
   old deployed-test paths are left as they are.

## Findings during implementation

1. **The Play Console app ID is not the Play Games project ID.** The app ID
   `4974714997899164037` was first used as the project ID; Play Games had not
   been set up. The real project ID is `196464126023`.
2. **Two different tester lists.** Play Games testers do not cover the OAuth
   consent screen. The first sign-ins worked because Google remembered an
   earlier consent; after the owner removed the app's Google connection, the
   sign-in button got Google's `403 access_denied` until the owner was added
   as a test user under Google Auth Platform, Audience.
3. **A failed sign-in told nothing.** The plugin logged only "ApiException";
   it now logs the status code under the tag `DDPlayGames`.
4. **Windows `adb.exe` ends lines with CR LF**, so `build-apk.sh` saw no
   devices from WSL. Fixed, with a test.
5. **A sign-in screen test was flaky**: the Play Games stand-in answered
   before the screen could show "Signing in…". The stand-in can now hold the
   sign-in.
6. **Right after a deploy, `/me` and `/auth/*` answered 404** for a few
   seconds while the new version reached every location (as FR-00005 finding
   6). A rerun passed.
7. **Refresh tokens of uninstalled installs stay active** until they expire
   after 30 days, because nothing tells the server. After the tablet tests the
   Account has 3 active tokens, one per sign-in.

## Test results

| Test | Result |
|---|---|
| `pnpm test` (all projects), owner's WSL | 287 passed |
| `pnpm run typecheck`, owner's WSL | passed |
| Vitest `gateway`, `gateway-identity`, `gateway-thresholds`, `gateway-misconfigured`, `player` | 167 passed |
| Client GUT tests, headless | 107 passed |
| `tests/FR-00006/build_apk_test.sh` | 7 passed |
| `tests/FR-00006/config_test.sh` | 8 passed, 1 blocked (needs the owner's credentials) |
| `tests/FR-00006/schema_test.sh` | 2 passed, 2 blocked (need the owner's toolchain) |
| `tests/FR-00006/signing_key_test.sh` | 7 passed |
| `tests/FR-00006/onboarding_key_test.sh` | 5 passed |
| `tests/FR-00006/player_query_test.sh` | 13 passed |
| `tests/FR-00006/dev_tools_test.sh` | 6 passed |
| `tests/FR-00006/logs_tail_account_test.sh` | 4 passed |
| `tests/FR-00005/build_apk_test.sh`, `logs_tail_test.sh` | 19 and 8 passed |
| `tests/FR-00004/db_query_test.sh` | 18 passed |
| `tests/deployed/dev.sh` | `gateway` 14 passed, `studio` 3 passed |

The tests were written before the code they check.

## Deployment and device results

Approved by the project owner:

- 2026-11-26: Terraform apply (`dd-dev-player` Worker and Player D1, 2
  added); `0000_accounts.sql` applied to Player D1; `player` deployed.
- 2026-12-27: `GOOGLE_OAUTH_CLIENT_SECRET` and `ACCESS_TOKEN_SIGNING_KEY` set
  by the owner; `gateway` deployed as version `31541e8d`.

Checked on 2026-12-27 on the owner's Samsung Android tablet (Adreno 650),
signed in to Play Games, with the debug APK `0.1.0 (build 1)` through the
device bridge:

| Check | Result |
|---|---|
| Fresh install signs in without a button | "Signed in", Account `43ba6062`; `/auth/sign-in` and `/me` 200 |
| Close and open | Same Account, through `/auth/refresh` 200 |
| Uninstall and install | Same Account, through Play Games |
| Play Games signed out, sign-in button | Sign-in screen; after Play Games' profile dialog, same Account |

Server checks, by `devops/player-identity/check-dev.sh` in the owner's WSL:

- the gateway log shows `/auth/sign-in`, `/auth/refresh`, and `/me` with
  HTTP 200, and no token;
- `terraform plan`: no changes;
- Player D1 migrations: none waiting;
- Player D1: one Account `43ba6062` with one `google_play_games` sign-in, and
  4 refresh tokens stored as 64-character hashes (3 active, 1 replaced).

Screenshots are in `apps/game-client/build/device-screens/fr6-*.png`, which
is not committed.

## How to set up the Google integration

Done once per environment by the project owner, in the Play Console
(play.google.com/console) and the Google Cloud console
(console.cloud.google.com), signed in with the owner's Google account. The
steps below are those used for dev on 2026-12-27; Google's menu names may
change.

1. **App in the Play Console.** Create the app with the package name
   `com.dungeondestiny.game.dev`. It does not need to be published.
2. **Google Cloud project.** Create a project (dev: `dungeon-destiny`, no
   organization). It holds the OAuth consent screen and the OAuth clients.
3. **Play Games Services.** In the Play Console, open the app's Play Games
   Services, Setup and management, Configuration. Create the Play Games
   project and link it to the Google Cloud project from step 2. The page shows
   the Play Games project ID (dev: `196464126023`). It is not the Play Console
   app ID in the address bar (finding 1).
4. **OAuth consent screen.** In Google Cloud, open Google Auth Platform:
   - Branding: app name `Dungeon Destiny` and the owner's email as support and
     developer contact;
   - Audience: user type External, publishing status Testing;
   - Audience, Test users: add every Google account that will sign in. While
     the status is Testing, any other account gets `403 access_denied` from
     Google (finding 2).
   The owner accepts Google's API Services User Data Policy; an agent never
   does.
5. **Android OAuth client.** In the Play Games configuration, add a credential
   of type Android: package name `com.dungeondestiny.game.dev` and the SHA-1
   of the dev upload key. The SHA-1 is in
   `apps/game-client/dev-upload-key.sha1`; to read it from the key:

   ```bash
   keytool -list -v -keystore ~/.local/share/godot/keystores/debug.keystore \
     -alias androiddebugkey -storepass android | grep SHA1
   ```

   The key is Godot's debug keystore on the owner's computer; back it up
   outside the repository. A new key needs a new Android client, or sign-in
   fails.
6. **Web OAuth client (game server).** Add a credential of type Game server,
   which creates a web OAuth client (dev: "Dungeon Destiny game server
   (dev)"). Its client ID is not secret and goes into:
   - `apps/gateway/wrangler.jsonc`, `GOOGLE_OAUTH_CLIENT_ID`, then
     `pnpm --filter @dungeon-destiny/gateway run types`;
   - `apps/game-client/project.godot`, `play_games/web_client_id`.

   Its client secret is shown only in the Google Cloud console. The owner
   stores it as a `gateway` secret (see the deployment steps) and never pastes
   it in a chat, a file, or a commit.
7. **Play Games project ID in the client.** Put the ID from step 3 into
   `apps/game-client/project.godot`, `play_games/project_id`.
8. **Testers.** In Play Games Services, Testers, add the same Google accounts
   as in step 4. Each tester's device needs Google Play Games, signed in to
   that account.
9. **Publishing.** Leave the Play Games configuration and the consent screen
   unpublished for dev; testers can sign in. Before a store release, both
   must be published and the consent screen verified by Google.

Check: `tests/FR-00006/config_test.sh` checks the IDs in the repository, and
the first sign-in on the tablet checks the whole chain.

## How to deploy

Run in the owner's WSL from the repository root. Steps 3 to 7 change live
infrastructure and each needs the project owner's approval. Agents never read,
set, or print the secrets.

1. **Load the environment and run the tests.**

   ```bash
   source devops/env.sh
   pnpm install --frozen-lockfile
   pnpm test
   pnpm run typecheck
   ```

2. **Check Terraform.**

   ```bash
   terraform -chdir=infra/terraform/envs/dev plan
   ```

3. **Create the `player` Worker and Player D1** (first time only).

   ```bash
   terraform -chdir=infra/terraform/envs/dev apply
   terraform -chdir=infra/terraform/envs/dev output -raw player_d1_id
   ```

   Put the ID into `database_id` in `apps/player/wrangler.jsonc`, then run
   `pnpm --filter @dungeon-destiny/player run types`. The ID is not secret.

4. **Apply the Player D1 migrations, before the code that needs them.**

   ```bash
   devops/db/player-query.sh migrations
   pnpm --filter @dungeon-destiny/player exec wrangler d1 migrations apply PLAYER_D1 --remote --env dev
   ```

5. **Deploy `player`** before `gateway`, which calls it through the `PLAYER`
   binding.

   ```bash
   pnpm --filter @dungeon-destiny/player run deploy:dev
   ```

6. **Set the two `gateway` secrets** (first time, or to replace them). The
   owner types the Google client secret at Wrangler's prompt; the signing key
   script makes a new Ed25519 key and stores it without showing it.

   ```bash
   pnpm --filter @dungeon-destiny/gateway exec wrangler secret put GOOGLE_OAUTH_CLIENT_SECRET --env dev
   devops/player-identity/new-signing-key.sh
   ```

   Wrangler refuses the `gateway` deploy while either secret is missing
   (`secrets.required`). A new signing key makes every access token invalid;
   the app gets a new one with its refresh token.

7. **Deploy `gateway`.**

   ```bash
   pnpm --filter @dungeon-destiny/gateway run deploy:dev
   ```

8. **Check the deployed state.** Wait about 30 seconds for the new version to
   reach every location (finding 6).

   ```bash
   tests/deployed/dev.sh
   devops/player-identity/check-dev.sh
   ```

9. **Build and install the app.** With one device in `adb devices`:

   ```bash
   devops/game-client/build-apk.sh --install        # test, build, install
   devops/game-client/build-apk.sh --install-only   # install the APK already built
   ```

   The build stops if the dev upload key is missing or its SHA-1 differs from
   `apps/game-client/dev-upload-key.sha1`. WSL cannot see USB devices, so the
   script uses Windows `adb.exe` (found on the Windows `PATH`, in
   `%LOCALAPPDATA%\Android\platform-tools`, or in
   `C:\Users\<user>\Tools\platform-tools`); `ADB` overrides it.

10. **Check sign-in on the device** (Section 16). Either the owner uses the
    device and Windows adb directly, or an agent tests it through the device
    bridge, which the owner starts in WSL and leaves running:

    ```bash
    devops/game-client/device-bridge.sh
    ```

    The agent writes one-line requests into
    `apps/game-client/build/device-bridge/requests/` (`build`, `install`,
    `start`, `stop`, `screenshot`, `tap X Y`, `back`, `logcat`,
    `logcat-clear`, `devices`, `size`) and reads the answers and screenshots
    from `responses/`. The bridge never uninstalls, deletes, or changes device
    settings, so the owner does those steps. Stop it with Ctrl+C when done.

    The four device checks, in order:
    - fresh install: `start`; the app signs in by itself and shows the
      Account ID;
    - restart: `stop`, `start`; the same Account, through `/auth/refresh`;
    - reinstall: the owner uninstalls the app, then `install` and `start`; the
      same Account, through Play Games;
    - signed out: the owner uninstalls the app and removes "Dungeon Destiny"
      from the Google account's third-party connections (Google Account,
      Security, Your connections to third-party apps and services), then
      `install` and `start`; the sign-in screen appears; its button opens
      Play Games' profile dialog, where the owner taps Continue; the same
      Account.

    Logs while testing, with no tokens in them:

    ```powershell
    adb.exe logcat -s godot:V DDPlayGames:V
    ```

    `DDPlayGames` lines carry the Play Games status code when a sign-in
    fails. Keep screenshots in `apps/game-client/build/device-screens/`, which
    is not committed.

## Open before In Review

None. `devops/logs/tail.sh -n 6` showed `/auth/sign-in` and `/me` with the
account `43ba6062` and no token. The Feature Request is tracked in GitHub
Issue #7.

## Limitations and follow-up work

- The OAuth consent screen is in Testing: only listed test users can sign in
  until the app is verified and published.
- Refresh tokens of uninstalled installs stay active until they expire
  (finding 7).
- Release signing, Play App Signing, and iOS with Game Center are later
  Feature Requests.
- The test structure by component is planned as FR-00007 (DD-025).

## GitHub Issue completion recap

> FR-00006 Play Games sign-in is implemented. A new `player` Worker keeps
> Accounts, sign-ins, and hashed refresh tokens in Player D1. The `gateway`
> signs players in with a Play Games server auth code (`/auth/sign-in`),
> refreshes with rotating refresh tokens (`/auth/refresh`), answers `/me`, and
> logs `accountId` on authenticated calls. The Godot app signs in
> automatically with Play Games, keeps the player signed in with the refresh
> token, and shows a sign-in screen when Play Games is signed out. Verified on
> an Android tablet: fresh install, restart, reinstall, and the sign-in button
> all reach the same Account; `terraform plan` reports no changes.
