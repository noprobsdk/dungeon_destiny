# DevOps

Scripts for setting up and checking the machines that run Dungeon Destiny's
infrastructure tooling, and for deploying Workers that need values kept
outside the repository.

## Command reference

Every command runs from the repository root. The section titles name the
Feature Requests that added the commands. Commands that change live
infrastructure, databases, secrets, or GitHub need the project owner's
explicit approval; reading needs none. Tests are listed in
[`tests/README.md`](../tests/README.md).

### Terraform (FR-00000, FR-00001, FR-00003, FR-00004)

Load the credentials, the R2 address, and the Terraform variables into the
current shell, then run Terraform for the `dev` environment. Never print the
credential values or the SuperAdmin email address, and do not set `TF_LOG`
when output is shared.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
export AWS_ENDPOINT_URL_S3="https://${CLOUDFLARE_ACCOUNT_ID}.r2.cloudflarestorage.com"
export TF_VAR_cloudflare_account_id="$CLOUDFLARE_ACCOUNT_ID"
export TF_VAR_studio_superadmin_email="$STUDIO_SUPERADMIN_EMAIL"
terraform -chdir=infra/terraform/envs/dev init
terraform -chdir=infra/terraform/envs/dev plan
terraform -chdir=infra/terraform/envs/dev apply
terraform fmt -recursive infra/terraform
```

`apply` changes real Cloudflare infrastructure and needs explicit approval.

### Workers (FR-00001)

The Workers use Node.js 24 and pnpm, pinned in `.node-version` and
`package.json`. Install the dependencies, then test, type-check, and run the
`gateway` Worker locally at `http://127.0.0.1:8787`.

```bash
pnpm install --frozen-lockfile
pnpm test
pnpm run typecheck
pnpm --filter @dungeon-destiny/gateway run dev
```

After changing `apps/gateway/wrangler.jsonc`, regenerate the Worker types:

```bash
pnpm --filter @dungeon-destiny/gateway run types
```

Deploy the `gateway` code to `dd-dev-gateway` with a `dev-YYYYMMDD-HHMMSS`
tag. The Worker itself is created by Terraform. A deploy changes the live
Worker and needs explicit approval.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/gateway run deploy:dev
```

### Content Studio (FR-00003, FR-00004)

Content Studio is the `studio-web` Worker (React pages and the Cloudflare
Access token check) and the `studio-api` Worker (no public address, typed RPC).
Terraform creates both Workers and the Access setup; after a change to the
Access application, copy `terraform output -raw studio_web_access_aud` into
`ACCESS_AUD` in `apps/studio-web/wrangler.jsonc`.

After changing a Wrangler configuration, regenerate the Worker types:

```bash
pnpm --filter @dungeon-destiny/studio-api run types
pnpm --filter @dungeon-destiny/studio-web run types
```

Deploy `studio-api` first, then `studio-web`. The `studio-api` deploy reads the
SuperAdmin email address and the Cloudflare account ID from the credential
file, refuses to run without them, and masks them in the output. Wrangler
refuses the deploy when the `CF_ACCESS_GROUP_TOKEN` secret is missing; the
owner stores it by hand (`doc/howto-cloudflare-setup.md`, step 13), and agents
never read, set, or print it. A deploy changes live Workers and needs explicit
approval.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/studio-api run deploy:dev
pnpm --filter @dungeon-destiny/studio-web run deploy:dev
```

### Content Studio sign-in (FR-00003, FR-00004)

Signing in uses a one-time PIN sent to the owner's email. Agents cannot sign
in; the owner checks sign-in by hand after a deploy that touches `studio-web`,
Cloudflare Access, or the SuperAdmin.

### Content D1 (FR-00004)

Content D1 (`dd-dev-content`) is bound only to `studio-api`. Its schema is
`apps/studio-api/src/db/schema.ts`; `drizzle-kit` generates the next numbered
migration into `apps/studio-api/migrations/`, and Wrangler applies it. Follow
`doc/08-technical/database-change-management.md`, and never edit a migration
that has been applied to Cloudflare.

```bash
pnpm --filter @dungeon-destiny/studio-api exec drizzle-kit generate --name <name>
pnpm --filter @dungeon-destiny/studio-api exec wrangler d1 migrations apply dd-dev-content --local --env dev
```

List and apply the migrations in Cloudflare. Apply them before deploying the
`studio-api` code that needs them. Applying a migration to Cloudflare changes
the live database and needs explicit approval; listing changes nothing.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/studio-api exec wrangler d1 migrations list dd-dev-content --remote --env dev
pnpm --filter @dungeon-destiny/studio-api exec wrangler d1 migrations apply dd-dev-content --remote --env dev
```

Read Content D1 with `devops/db/query.sh`. It never writes, reads Cloudflare
by default and the local database with `--local`, and runs a named query or
one `SELECT` statement. Named queries leave out email addresses; do not share
output that contains them. Running it needs no approval.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
devops/db/query.sh users
devops/db/query.sh --local tables
devops/db/query.sh sql "SELECT name, area FROM permissions"
```

The named queries are `tables`, `users`, `roles`, `permissions`, `audit`, and
`migrations`; `devops/db/query.sh` without a query prints its usage.

### Player Identity (FR-00006)

Player Identity is in the `gateway` (`/auth/sign-in`, `/auth/refresh`,
`/me`); Accounts, sign-ins, and hashed refresh tokens are in Player D1
(`dd-dev-player`), bound only to the `player` Worker. The Google setup and the
full deployment steps are in
`delivery/FR/FR-00006-play-games-sign-in/implementation_report.md`.

After changing a Wrangler configuration, regenerate the Worker types:

```bash
pnpm --filter @dungeon-destiny/player run types
pnpm --filter @dungeon-destiny/gateway run types
```

Player D1's schema is `apps/player/src/db/schema.ts`. Follow
`doc/08-technical/database-change-management.md`; never edit a migration that
has been applied to Cloudflare.

```bash
pnpm --filter @dungeon-destiny/player exec drizzle-kit generate --name <name>
pnpm --filter @dungeon-destiny/player exec wrangler d1 migrations apply PLAYER_D1 --local --env dev
```

Deploy order: Player D1 migrations, then `player`, then `gateway`. Applying a
migration to Cloudflare and each deploy change live state and need explicit
approval.

```bash
source devops/env.sh
pnpm --filter @dungeon-destiny/player exec wrangler d1 migrations apply PLAYER_D1 --remote --env dev
pnpm --filter @dungeon-destiny/player run deploy:dev
pnpm --filter @dungeon-destiny/gateway run deploy:dev
```

The `gateway` needs the secrets `GOOGLE_OAUTH_CLIENT_SECRET` and
`ACCESS_TOKEN_SIGNING_KEY`; Wrangler refuses the deploy without them. Only the
owner sets them (`wrangler secret put` and
`devops/player-identity/new-signing-key.sh`); agents never read, set, or print
them, or the Google client secret.

Read Player D1 and check the deployed state. Both only read and need no
approval. Named queries show account IDs shortened to 8 characters and never
Play Games player IDs or token hashes; check `sql` output before sharing it.

```bash
source devops/env.sh
devops/db/player-query.sh accounts
devops/db/player-query.sh sign-ins
devops/db/player-query.sh refresh-tokens
devops/db/player-query.sh migrations
devops/player-identity/check-dev.sh
```

### Game client (FR-00005)

The Godot game client is in `apps/game-client/`. Godot 4.6.3, the Android
SDK, and JDK 17 are in WSL, so run these commands there. Build the debug APK
(it runs the client tests first), or build and install it on the one device
that `adb devices` lists. WSL cannot reach USB, so `--install` uses Windows
`adb.exe`; Game-client APK build, below, describes the setup. The APK and the debug
keystore are never committed.

```bash
devops/game-client/build-apk.sh
devops/game-client/build-apk.sh --install
devops/game-client/build-apk.sh --install-only   # install the APK already built
```

Agents test on the device through the bridge, which the owner starts in WSL
and leaves running (Bridge, below). The bridge never uninstalls, deletes, or
changes device settings; the owner does those.

```bash
devops/bridge.sh
```

From Windows, install and start the APK directly:

```bash
adb install -r apps/game-client/build/dungeon-destiny-dev.apk
adb shell monkey -p com.dungeondestiny.game.dev -c android.intent.category.LAUNCHER 1
adb logcat -s godot:V DDPlayGames:V
```

Watch the `gateway` requests live while the app starts. Each log line has the
same `requestId` as the app's log.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/gateway exec wrangler tail --env dev --format pretty
```

Show the last `gateway` log lines kept in Workers Logs (`-n`, default 10, at
most 100). It only reads, prints only the `gateway`'s own log fields, and
needs no approval.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
devops/logs/tail.sh
devops/logs/tail.sh -n 50
```

The app version thresholds and the update link are Wrangler variables in
`apps/gateway/wrangler.jsonc` (DD-023). To test the update screens, deploy dev
with a changed value, then deploy again without `--var` to go back to the
committed values. `pnpm run deploy:dev -- --var …` ignores the `--var`, so use
`exec`. Each deploy needs explicit approval, and raising
`APP_MIN_BUILD_ANDROID` locks out older apps. A deploy takes a few seconds to
reach every location.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/gateway exec wrangler deploy --env dev --tag "dev-$(date -u +%Y%m%d-%H%M%S)" --var APP_RECOMMENDED_BUILD_ANDROID:2
pnpm --filter @dungeon-destiny/gateway exec wrangler deploy --env dev --tag "dev-$(date -u +%Y%m%d-%H%M%S)"
```

### Before and after a deploy (FR-00003)

Before every deploy, for any Feature Request, run the whole local test suite
below, including `pnpm run test:e2e`, and stop if anything fails. After every
deploy, run the deployed tests and check that `terraform plan` reports no
changes. The deployed tests are `tests/deployed/dev.sh` (FR-00006); they
describe the current deployed state and change nothing.

### GitHub CLI (FR-00002)

The GitHub CLI (`gh`) works with the issues and pull requests of
`noprobsdk/dungeon_destiny`. The owner signs in once with `gh auth login`;
agents never run it. Check the sign-in without printing the token:

```bash
gh auth status
```

Reading with `gh` needs no approval. Posting to GitHub is outward-facing and
the repository is public: show every comment, issue, pull request, or status
change to the owner and get approval before posting it.

## Onboarding script

`onboarding.sh` checks that this machine has the packages and access needed to
run Terraform, build and test the Workers, and deploy Content Studio for
Dungeon Destiny. It was added by
[FR-00000](../delivery/FR/FR-00000-terraform-setup/README.md)
and extended for Node.js and pnpm by
[FR-00001](../delivery/FR/FR-00001-worker-dev-workflow/README.md)
for the GitHub CLI by
[FR-00002](../delivery/FR/FR-00002-github-cli-onboarding/README.md),
and for Content Studio by
[FR-00003](../delivery/FR/FR-00003-worker-access-policy/README.md).

The manual setup steps, such as creating the R2 bucket and finding each
credential value, are in
[`doc/howto-cloudflare-setup.md`](../doc/howto-cloudflare-setup.md). This file
does not repeat them.

### Run it

From the repository root:

```bash
devops/onboarding.sh
```

In a terminal the script is guided. For each failed check it explains the fix
and asks before doing anything:

- a missing package: it offers the install command and runs it after `y`.
  Node.js 24 comes from NodeSource's apt repository, and pnpm from its
  standalone installer in your home folder, without `sudo`. After installing
  pnpm, open a new terminal or run `source ~/.bashrc`;
- missing project dependencies: it offers `pnpm install --frozen-lockfile`;
- Playwright's Chromium missing: it offers
  `pnpm exec playwright install --with-deps chromium`, which asks for your
  `sudo` password for Chromium's system libraries;
- the GitHub CLI not signed in: it explains how to run `gh auth login` in
  another terminal, asks whether you have, and checks again. It never signs in
  for you;
- a missing or unsafe credential file: it offers to create it with safe
  permissions;
- a missing value: it explains where to find the value, then reads it at its
  prompt and stores it. Keys are not shown as they are typed. Press Enter to
  skip;
- a rejected Cloudflare or R2 check, or Cloudflare Zero Trust not turned on:
  it shows the dashboard step, asks whether it is done, and checks again.

Pressing Enter at a `[y/N]` question answers No.

To only check, without questions or changes:

```bash
devops/onboarding.sh --check
```

Without a terminal, for example in automation, the script also only checks.

### What it checks

- jq, Terraform 1.11 or later, curl 7.75 or later, ShellCheck, and git are
  installed.
- Node.js 24 and the pnpm version pinned in `package.json` are installed, and
  the project dependencies are installed.
- Playwright's Chromium is installed, once Playwright is in the workspace.
- The GitHub CLI, `gh`, is installed and signed in. Its account and token
  details are never shown.
- `~/.config/dungeon-destiny/cloudflare.env` exists, only its owner can read
  it, and it sets `CLOUDFLARE_EMAIL`, `CLOUDFLARE_API_KEY`,
  `CLOUDFLARE_ACCOUNT_ID`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and
  `STUDIO_SUPERADMIN_EMAIL`. The SuperAdmin email address must be a plain
  email address, without spaces or hidden characters.
- Cloudflare accepts the Global API Key and account email.
- The R2 access key pair can list the `dd-terraform-state` bucket.
- Cloudflare Zero Trust is turned on for the account.
- For the Godot game client (FR-00005): Godot 4.6.3 is installed (linked as
  `~/.local/bin/godot`), Godot's Android export templates for 4.6.3 are
  installed, JDK 17 is installed, and the Android SDK in `~/Android/Sdk` (or
  `$ANDROID_HOME`) has platform-tools, `android-36`, and build tools 36.0.0.
  Godot and its templates are downloaded from Godot's GitHub releases and
  checked against their SHA-512 checksums; the templates are about 1.26 GB.
  The Android SDK is installed with Google's `sdkmanager`, from Ubuntu's
  `google-android-cmdline-tools-13.0-installer` package; it shows Google's
  licence for you to accept.

The script exits with status 0 when every check passes and 1 when any check
still fails. It never prints credential values or the SuperAdmin email address
and never changes anything in Cloudflare.

### Tests

The script's tests are in `tests/FR-00000/`, `tests/FR-00001/`,
`tests/FR-00002/`, `tests/FR-00003/`, and `tests/FR-00005/`. They use stand-in programs and a temporary home folder, so
they need no network access, install nothing, and use no real credentials:

```bash
tests/FR-00000/onboarding_test.sh
tests/FR-00001/onboarding_node_test.sh
tests/FR-00002/onboarding_gh_test.sh
tests/FR-00003/onboarding_access_test.sh
tests/FR-00005/onboarding_client_test.sh
```

## studio-api deploy script

`deploy-studio-api.sh` deploys the `studio-api` Worker to `dd-dev-studio-api`
with a `dev-YYYYMMDD-HHMMSS` tag. It passes the Content Studio SuperAdmin email
address from `STUDIO_SUPERADMIN_EMAIL` as the Worker's `SUPERADMIN_EMAIL`
variable, refuses to deploy when it is not set, and masks it in Wrangler's
output. It was added by
[FR-00003](../delivery/FR/FR-00003-worker-access-policy/README.md).

Run it through pnpm from the repository root, after loading the credential
file. A deploy changes the live Worker and needs explicit approval:

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/studio-api run deploy:dev
```

Its tests use a stand-in Wrangler and need no network or credentials:

```bash
tests/FR-00003/deploy_script_test.sh
```

## Game-client APK build

`game-client/build-apk.sh` builds the Godot game client's Android debug APK,
`apps/game-client/build/dungeon-destiny-dev.apk`, and can install it on a
phone. It was added by
[FR-00005](../delivery/FR/FR-00005-godot-android-client/README.md).

It checks the toolchain that the onboarding script installs, creates Godot's
debug keystore in `~/.local/share/godot/keystores/` if it is missing, points
Godot's editor settings at the Android SDK, the JDK, and the keystore, runs the
client tests, and exports the "Android (dev)" preset. The keystore and the APK
are never committed.

```bash
devops/game-client/build-apk.sh             # test and build
devops/game-client/build-apk.sh --install   # also install on the connected phone
devops/game-client/build-apk.sh --install-only   # install the APK already built, no build
```

`--install` needs exactly one device that `adb devices` lists. WSL does not
see USB devices, so in WSL the script uses Windows' `adb.exe` when Windows has
one, and passes it the APK's Windows path. Install it once in PowerShell
(the winget package's download link was broken on 2026-11-09):

```powershell
Invoke-WebRequest https://dl.google.com/android/repository/platform-tools-latest-windows.zip -OutFile "$env:TEMP\platform-tools.zip"
Expand-Archive "$env:TEMP\platform-tools.zip" -DestinationPath "$env:LOCALAPPDATA\Android" -Force
```

The script finds `adb.exe` on the Windows `PATH` or in
`%LOCALAPPDATA%\Android\platform-tools`. `ADB` overrides the choice, for
example for a device connected over Wi-Fi with `adb pair` and `adb connect`.

Its tests use stand-ins for Godot, keytool, javac, and adb:

```bash
tests/FR-00005/build_apk_test.sh
```

## Bridge

`bridge.sh` lets Claude work with the owner's WSL and Android device. Claude's
shell runs in a separate machine that sees only the repository folder: no USB
devices, no WSL, and none of the owner's credentials, Git keys, or GitHub
sign-in. The owner starts the bridge in WSL and leaves it running; it loads
`devops/env.sh`, and runs a fixed list of requests with the owner's own tools
and sign-ins. Claude writes one-line requests into `build/bridge/requests/`
and reads the answers, including screenshots, from `build/bridge/responses/`.
`build/` is never committed.

| Kind | Requests |
|---|---|
| Android device | `devices`, `build`, `install`, `start`, `stop`, `screenshot`, `tap X Y`, `back`, `logcat`, `logcat-clear`, `size` |
| WSL, reading only | `status`, `test`, `typecheck`, `deployed-tests`, `check-dev`, `logs N`, `player-query <named query>`, `issue-view N` |
| WSL, outward-facing | `push` (the current branch to its upstream, never forced), `issue-comment N NAME` (posts `build/bridge/bodies/NAME.md`), `issue-create NAME` (opens an issue with the title in `NAME.title` and the body in `NAME.md`) |

Claude sends `push`, `issue-comment`, and `issue-create` only after the owner says yes in the
chat, every time, and shows the text of a comment first. The bridge never
passes a request to a shell, and never pulls, deploys, applies Terraform or
migrations, sets secrets, uninstalls, deletes, or changes device settings.
Stop it with Ctrl+C.

```bash
devops/bridge.sh
tests/devops/bridge_test.sh   # its tests, with stand-ins; no device or network
```

`game-client/device-bridge.sh`, the device-only bridge added by
[FR-00005](../delivery/FR/FR-00005-godot-android-client/README.md), is
replaced by `bridge.sh` and kept only for its FR-00005 tests.

## Reading the gateway logs

The `gateway` Worker (`dd-dev-gateway`) writes one JSON line for every
request, kept in Cloudflare's Workers Logs for 3 days on the Free plan and
7 days on the Paid plan. It was added by
[FR-00005](../delivery/FR/FR-00005-godot-android-client/README.md).

Each line has these fields:

| Field | Meaning |
|---|---|
| `event` | Always `request`. |
| `requestId` | The ID also sent in the response's `meta.requestId` and shown in the app's log and connection error screen. |
| `method`, `path`, `status` | The HTTP method, the path without the query string, and the HTTP status answered. |
| `code` | The error code, such as `APP_UPDATE_REQUIRED`, or `null`. |
| `durationMs` | Time spent; often `0`, because a Worker's clock only moves during I/O. |
| `environment`, `versionId` | `dev` and the deployed Worker version. |
| `platform`, `build`, `versionCheck` | Only when the app headers were sent: `android`, the build number, and `upToDate`, `updateAvailable`, `updateRequired`, or `invalidHeaders`. |
| `accountId` | Only on calls made with a valid access token (FR-00006). `logs/tail.sh` shows its first 8 characters in the `account` column, as the app does. |

The lines never contain IP addresses, other request headers, query strings,
tokens, or personal data.

### Live

Watch requests as they arrive, for example while the app starts on a device.
`--format json` prints the whole event instead.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
pnpm --filter @dungeon-destiny/gateway exec wrangler tail --env dev --format pretty
```

`wrangler tail` also prints what Cloudflare adds to each event, such as the
caller's IP address and location. Do not share its raw output; copy only the
JSON log lines.

### Afterwards

`logs/tail.sh` prints the last lines kept in Workers Logs, oldest first, as
tab-separated columns with the time in UTC. It reads the last 3 days through
Cloudflare's Workers Observability query API, never changes anything, and
prints only the `gateway`'s own log fields. `-n` sets the number of lines,
1 to 100; the default is 10.

```bash
source ~/.config/dungeon-destiny/cloudflare.env
devops/logs/tail.sh        # the last 10 lines
devops/logs/tail.sh -n 50  # the last 50 lines
tests/FR-00005/logs_tail_test.sh   # its tests, with a stand-in curl
```

The same lines are in the Cloudflare dashboard: open **Workers & Pages**, then
`dd-dev-gateway`, then its **Logs** (Observability) view, where they can be
filtered by `requestId`, `path`, `status`, or `versionCheck`.

### Following one request

1. Find the `requestId`: in the app's log (`adb logcat -s godot:V` shows
   `[gateway] /health -> HTTP 200, requestId …`), on the app's connection
   error screen, or in `meta.requestId` of any response.
2. Find the same `requestId` live with `wrangler tail`, or afterwards with
   `logs/tail.sh` or in the dashboard.

## Loading the dev environment

`env.sh` loads everything the dev tools need into the current shell: the
credential file, pnpm on `PATH`, the R2 address and the Terraform variables.
It then moves to the repository root and prints no values. It was added by
[FR-00006](../delivery/FR/FR-00006-play-games-sign-in/README.md).

```bash
source /mnt/e/dungeon_destiny/devops/env.sh   # from anywhere
source devops/env.sh                          # from the repository root
```

Source it; running it is refused.

## Player D1 queries

`db/player-query.sh` runs read-only queries against Player D1
(`dd-dev-player`), like `db/query.sh` does for Content D1. Its named queries
show account IDs shortened to 8 characters, as the app does, and never Play
Games player IDs or token hashes, so their output can be shared. It was added
by [FR-00006](../delivery/FR/FR-00006-play-games-sign-in/README.md).

```bash
devops/db/player-query.sh accounts         # sign-ins and active refresh tokens per account
devops/db/player-query.sh sign-ins         # provider, account, latest sign-in
devops/db/player-query.sh refresh-tokens   # active, replaced, revoked, hash length
devops/db/player-query.sh migrations       # migrations not yet applied
devops/db/player-query.sh tables
devops/db/player-query.sh sql "SELECT COUNT(*) FROM accounts"   # check before sharing
```

`--local` reads the local database used by `wrangler dev`.

## Player Identity server checks

`player-identity/check-dev.sh` runs the read-only server checks of the
FR-00006 test plan in one go: the last gateway log lines, `terraform plan`
(which must report no changes), the Player D1 migrations, and the accounts,
sign-ins and refresh tokens. It changes nothing and ends with a summary.

```bash
source devops/env.sh
devops/player-identity/check-dev.sh          # 20 log lines
devops/player-identity/check-dev.sh -n 50
```

Their tests use stand-ins and need no credentials or network:

```bash
tests/FR-00006/player_query_test.sh
tests/FR-00006/dev_tools_test.sh
tests/FR-00006/logs_tail_account_test.sh
```
