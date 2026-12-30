# Delivery pipeline

This page describes how Dungeon Destiny's Workers and Godot game client are
built, tested, and deployed.

Sources: [FR-00001: Worker dev workflow](../../../FR/FR-00001-worker-dev-workflow/README.md),
[FR-00003: Worker access policy](../../../FR/FR-00003-worker-access-policy/README.md),
[FR-00004: Content D1 and user model](../../../FR/FR-00004-content-d1-user-model/README.md),
[FR-00005: Godot Android client skeleton](../../../FR/FR-00005-godot-android-client/README.md),
[FR-00006: Play Games sign-in](../../../FR/FR-00006-play-games-sign-in/README.md),
[FR-00007: Test structure by component](../../../FR/FR-00007-test-structure/README.md).

## Workspace

| Item | Value |
|---|---|
| Package manager | pnpm `12.10.1`, pinned in `packageManager` in `package.json` |
| Node.js | `24.21.0`, pinned in `.node-version` |
| Workspace | `pnpm-workspace.yaml`, covering `apps/*` and `packages/*`; `pnpm-lock.yaml` committed |
| Install scripts | Only `esbuild` and `workerd` may run install scripts |
| Language | TypeScript `7.0.2` in strict mode, from `tsconfig.base.json` |

| Package | Location | Contents |
|---|---|---|
| `@dungeon-destiny/contracts` | `packages/contracts/` | The standard response type, the shared error codes, the permission list, the Content Studio types and Zod schemas, including `StudioApiRpc`, the app version check types, and the Player Identity endpoint and `player` RPC types |
| `@dungeon-destiny/gateway` | `apps/gateway/` | The `gateway` Worker, its Wrangler configuration, generated types, and the `deploy:dev` script |
| `@dungeon-destiny/player` | `apps/player/` | The `player` Worker, its Wrangler and drizzle-kit configuration, the Player D1 schema and migrations, generated types, and the `deploy:dev` script |
| `@dungeon-destiny/studio-api` | `apps/studio-api/` | The `studio-api` Worker, its Wrangler and drizzle-kit configuration, the Content D1 schema and migrations, generated types, and the `deploy:dev` script |
| `@dungeon-destiny/studio-web` | `apps/studio-web/` | The `studio-web` Worker and the Content Studio pages, its Wrangler and Vite configuration, generated types, and the `build`, `dev`, and `deploy:dev` scripts |

FR-00003 added these exact pins: React and `react-dom` `19.3.0`, Vite
`8.3.4`, `@vitejs/plugin-react` `6.1.2`, `jose` `6.2.12`, React Testing Library
`16.3.3`, `@testing-library/user-event` `14.6.7`, `@testing-library/jest-dom`
`7.0.1`, jsdom `30.1.2`, and Playwright `1.64.0`. FR-00004 added Mantine
`9.7.1` (`@mantine/core`, `form`, `hooks`, `modals`, and `notifications`),
React Router `8.4.0`, TanStack Query `5.104.1`, Zod `4.6.5`, Drizzle ORM
`0.45.4`, and drizzle-kit `0.31.11`. FR-00006 added no new npm packages;
`player` uses the same Drizzle ORM and drizzle-kit, and the `gateway` uses
`jose` and Zod.

## Worker configuration

Each Worker has a `wrangler.jsonc` with an `env.dev` block that names the
deployed Worker, such as `dd-dev-gateway`. The `workers.dev` setting matches
the Terraform resource: enabled for `gateway` and `studio-web`, disabled for
`studio-api` and `player`. Preview URLs are disabled for every Worker. The compatibility
date is `2026-10-07`, without `nodejs_compat`. After changing a
`wrangler.jsonc`, the Worker types are regenerated with Wrangler, for the
Content Studio Workers with each package's `types` script.

`studio-web` builds the Content Studio pages with Vite into
`apps/studio-web/dist/`, which Wrangler serves as static assets.

## Tests

- Vitest `4.1.11` with `@cloudflare/vitest-plugin` `1.3.7` runs the Worker
  tests in the Workers runtime, configured in `vitest.config.ts` with each
  Worker's `dev` environment.
- `vitest.config.ts` has one Vitest project per Worker, `gateway`,
  `studio-api`, `studio-web`, and `player`; a `gateway-identity` project runs
  Player Identity with a local Player D1, a stand-in for Google, and a signing
  key the tests generate; two more `gateway` projects,
  `gateway-thresholds` and `gateway-misconfigured`, run the version check
  with raised and with invalid thresholds; and one project, `studio-ui`,
  runs the Content Studio page tests in jsdom with React Testing Library.
  Each Worker is tested on its own: `studio-api` with a test SuperAdmin
  email address and a local Content D1 with every migration applied,
  `player` with a local Player D1 with every migration applied, and
  `studio-web` with a stand-in `studio-api`. The secrets are test values
  passed by the tests; Wrangler's warning about missing required secrets in
  the test runs is expected. The Workers-runtime projects
  have a 30-second test timeout, because the first request starts the
  Worker, which is slow from the repository on a Windows drive.
- `pnpm run test:e2e` runs both Content Studio Workers locally as two
  `wrangler dev` processes, connected through Wrangler's local dev registry,
  and tests them in Chromium with Playwright. Tokens come from a local
  stand-in for Access's key server, `studio-api` gets a fresh local Content D1
  with every migration applied, and a local stand-in replaces Cloudflare's
  API, so the test needs no credentials. The run uses its own Wrangler dev
  registry.
- Tests are kept by component, not by Feature Request (DD-025):
  `tests/gateway/` (with `thresholds/`, `misconfigured/`, and `identity/`),
  `tests/player/`, `tests/studio/` (`api/`, `web/`, `ui/`, and `e2e/`),
  `tests/client/`, `tests/infra/`, and `tests/devops/`, with shared shell
  helpers in `tests/lib/`. Vitest tests end in `.test.ts`, page tests in
  `.test.tsx`, end-to-end tests in `.e2e.ts`, and shell tests in `_test.sh`.
  Test names describe behaviour, without a Feature Request number.
- An open Feature Request's new tests start in `tests/fr/FR-<number>/` and
  move into the component folders when they pass. `vitest.config.ts` adds
  them to the matching project only when `DD_FR=<number>` is set. After the
  Feature Request is complete, `tests/fr/` keeps only checks bound to its
  moment, such as the earlier per-Feature Request deployed tests, which are
  not run by default.
- `tests/run.sh` runs the general suite: `pnpm test`, `pnpm run typecheck`
  (one `tsc -p` per package and test folder), `pnpm run test:e2e`, every
  shell test in the component folders, and ShellCheck on every script in
  `devops/` and `tests/`. It reports each part as passed, failed, or blocked,
  and runs before every commit. `tests/run.sh --fr <number>` runs an open
  Feature Request's own tests, which may fail. `tests/deployed/` holds the
  deployed tests, run by `tests/deployed/dev.sh` after every deploy.
  `tests/README.md` lists every test folder and how to run it.
- Tests that need Cloudflare access are recorded as blocked when the credential
  file is missing.

Vitest stays on version 4, because Cloudflare's Vitest plugin does not support
Vitest 5 yet. Wrangler's local state, `.wrangler/`, is ignored by Git.

## Deployment

Terraform creates each Worker; Wrangler `4.148.0` uploads its code with
`--env dev`. The `deploy:dev` script tags each deployment
`dev-YYYYMMDD-HHMMSS` in UTC. Wrangler signs in with `CLOUDFLARE_API_KEY`,
`CLOUDFLARE_EMAIL`, and `CLOUDFLARE_ACCOUNT_ID` from the owner's credential
file. A deploy changes the live Worker and needs the owner's approval.

Content Studio is deployed in this order: any new Content D1 migrations are
applied to Cloudflare first, then `studio-api`, then `studio-web`. Applying a
migration to Cloudflare needs the owner's approval, as described in
[Data services](data-services.md).

- `studio-api`'s `deploy:dev` runs `devops/deploy-studio-api.sh`, which passes
  `STUDIO_SUPERADMIN_EMAIL` and `CLOUDFLARE_ACCOUNT_ID` from the credential
  file to Wrangler as the `SUPERADMIN_EMAIL` and `CF_ACCOUNT_ID` variables. It
  refuses to run when the address is not set, masks both values in Wrangler's
  output, and returns Wrangler's exit status. Because `CF_ACCESS_GROUP_TOKEN`
  is declared as a required secret, the deploy fails when the secret has not
  been stored.
- `studio-web`'s `deploy:dev` builds the pages with Vite, then deploys.

Player Identity is deployed in this order: any new Player D1 migrations are
applied to Cloudflare first, then `player`, then `gateway`, which calls
`player` through its `PLAYER` binding. Before the first `gateway` deploy with
Player Identity, the project owner stores `GOOGLE_OAUTH_CLIENT_SECRET` with
`wrangler secret put` and `ACCESS_TOKEN_SIGNING_KEY` with
`devops/player-identity/new-signing-key.sh`; Wrangler refuses the deploy
while either is missing. A deploy takes a few seconds to reach every
location, so the deployed tests run about 30 seconds after it.

Before every deploy, `tests/run.sh` runs, and the deploy stops if anything
fails. After every
deploy, `tests/deployed/dev.sh` runs and `terraform plan` must report no
changes; `devops/player-identity/check-dev.sh` runs the read-only server
checks of Player Identity in one go.
The owner checks the one-time PIN sign-in by hand after a deploy that touches
`studio-web`, Cloudflare Access, or the SuperAdmin.

The `gateway`'s app version thresholds and update link are Wrangler
variables. To show the update screens, dev is deployed with a changed value
using `wrangler deploy --var NAME:VALUE`, through `pnpm --filter
@dungeon-destiny/gateway exec`, then deployed again without `--var` to return
to the committed values. `pnpm run deploy:dev -- --var …` passes a literal
`--` to Wrangler, which then ignores the `--var`. Each of these deploys needs
the owner's approval.

Deployments are manual. There is no deployment automation, such as GitHub
Actions. The commands are in `devops/README.md`, and the full Player
Identity deployment and Google setup steps in the FR-00006 implementation
report.

## Game client build

The Godot game client in `apps/game-client/` is built and tested in WSL with
Godot `4.6.3` and its Android export templates, JDK 17, and the Android SDK
with platform `android-36` and build tools `36.0.0`, which the onboarding
script installs.

| Item | Value |
|---|---|
| Test framework | GUT `9.6.1`, committed with its licence in `apps/game-client/addons/gut/` |
| Client tests | `apps/game-client/tests/` by area, `api/`, `auth/`, `loading/`, and `project/`, listed in `.gutconfig.json`, with the shared stubs and fixtures in `support/`; run headless by `tests/client/client_test.sh` with stubbed HTTP and a stubbed Play Games plugin. An open Feature Request's client tests are in `apps/game-client/tests/fr/FR-<number>/`, outside the general run |
| Screen test | `tests/client/screens_test.sh`, with the scenes in `apps/game-client/tests/screens/`, renders every loading-screen state at phone, tall phone, and tablet sizes under Xvfb, saves screenshots in `apps/game-client/build/screens/`, and fails when a text or button lies outside the window |
| Build | `devops/game-client/build-apk.sh` runs the client tests and exports the "Android (dev)" preset to `apps/game-client/build/dungeon-destiny-dev.apk`, with the Gradle build and Godot's Android build template |
| Play Games plugin | Our Kotlin plugin in `apps/game-client/android/plugins/play_games/`, with `play-services-games-v2` `22.1.0`, added to the export with the Play Games `APP_ID` by the export plugin in `apps/game-client/addons/play_games/`; the app is excluded from Android backup and device transfer |
| Signing | The dev upload key, Godot's Android debug keystore in `~/.local/share/godot/keystores/`, registered with Google. The build no longer creates a key: it stops when the key is missing or its SHA-1 differs from `apps/game-client/dev-upload-key.sha1` |
| Install | `devops/game-client/build-apk.sh --install` installs on the one device that `adb devices` lists, and `--install-only` installs the APK already built; because WSL cannot reach USB devices, it uses Windows `adb.exe` |
| Bridge | `devops/bridge.sh`, started by the owner in WSL, runs a fixed set of requests for a shell that cannot reach USB or WSL: device requests, such as install, start, screenshot, and tap; read-only WSL requests, such as `run-tests`, which runs `tests/run.sh`, and logs; and, after the owner's approval, `push` and GitHub issue comments and issues. It never passes a request to a shell. The device-only `devops/game-client/device-bridge.sh` has been deleted |

The APK, the keystore, Godot's `.godot/` cache, and `build/` are never
committed. Release builds, Play Store signing, and iOS are not built yet.

## Verification

FR-00001, accepted on 2026-10-08. `pnpm test` passed 8 tests in the Workers
runtime, and the workspace, type-check, and deployed tests in
`tests/FR-00001/` pass. After deployment, the deployed version reported by the
Worker matched the version Wrangler reported. Verified from a clean clone of
commit `c0acb7b`: `pnpm install --frozen-lockfile`, every test,
`pnpm run typecheck`, and the `AGENTS.md` local run.

FR-00003, accepted on 2026-10-10. `pnpm test` passed 36 tests in the Workers
runtime and jsdom, `pnpm run typecheck` passed, and `pnpm run test:e2e` passed
3 tests in Chromium. The 4 tests in `tests/FR-00003/deploy_script_test.sh`
pass: the script runs `wrangler deploy --env dev` with a dev tag and the
SuperAdmin variable, refuses to run without the address, never prints it, and
fails when Wrangler fails. The 3 tests in `tests/FR-00003/deployed_test.sh`
pass against the deployed Workers, and ShellCheck reports no findings. The
FR-00000, FR-00001, and FR-00002 tests still pass. Verified from a clean clone
of commit `2ca1885`: `pnpm install --frozen-lockfile`, `pnpm run typecheck`,
and every test, including the end-to-end and Terraform tests.

FR-00004, accepted on 2026-10-14. `pnpm test` passed 128 tests in the Workers
runtime and jsdom, `pnpm run typecheck` passed, and `pnpm run test:e2e` passed
4 tests in Chromium. `tests/FR-00004/terraform_test.sh` passed 8 tests and
`tests/FR-00004/db_query_test.sh` 18. All FR-00000 to FR-00003 shell tests
still pass, including `tests/FR-00003/deployed_test.sh`, and ShellCheck
reports no findings. On the owner's machine, `pnpm test` first passed 127 of
128, the one failure being the gateway timeout that led to the 30-second
timeout. Verified from a clean clone of commit `5d33b5f` in a separate Linux
environment: `pnpm install --frozen-lockfile`, `pnpm run typecheck`,
`pnpm test` (128 passed), every shell test that needs no credentials or
network, and ShellCheck. The end-to-end, Terraform, and deployed tests were
run on the owner's machine against the same files. The clean clone also found
that `devops/db/query.sh` and its test had been committed without the
executable bit, because `core.filemode` is off on the Windows drive; commit
`5d33b5f` fixes that.

FR-00005, accepted on 2026-11-10. `pnpm test` passed 171 tests, 43 of them for
FR-00005, `pnpm run typecheck` passed, and `pnpm run test:e2e` passed 4. The
client tests passed 51 headless, and the screen test found no layout
problems at three sizes. `tests/FR-00005/build_apk_test.sh` passed 17,
`client_scope_test.sh` 4, `config_test.sh` 3, `device_bridge_test.sh` 6, and
`logs_tail_test.sh` 8; these use stand-in programs and need no device or
network. All FR-00000 to FR-00004 tests still pass, and ShellCheck reports no
findings. The debug APK was built in WSL and installed on an Android tablet
with Windows `adb.exe`. The first threshold deploy used
`deploy:dev -- --var` and so redeployed the committed values unchanged; the
later ones used `exec`. After the last deploy, the deployed tests passed and
`terraform plan` reported no changes.

FR-00006, accepted on 2026-12-27. `pnpm test` passed 287 tests, including the
`player` and `gateway-identity` projects, and `pnpm run typecheck` passed.
The client tests passed 107 headless. The FR-00006 shell tests pass:
`build_apk_test.sh` 7, `config_test.sh` 8 with 1 blocked without
credentials, `signing_key_test.sh` 7, `onboarding_key_test.sh` 5,
`player_query_test.sh` 13, `dev_tools_test.sh` 6, and
`logs_tail_account_test.sh` 4; `tests/FR-00005/build_apk_test.sh` passed 19
and `tests/devops/bridge_test.sh` 9. Against dev, `tests/deployed/dev.sh`
passed 14 `gateway` and 3 Content Studio checks. The debug APK was built with
the checked dev upload key and installed on the owner's Android tablet through
the bridge.

FR-00007, accepted on 2026-12-30. Every test was moved from the Feature
Request folders to the component folders, and tests that several Feature
Requests had split were merged; the same tests pass as before: Vitest 287,
the client tests 107, and onboarding 62. `tests/run.sh` reported 28 parts
passed, none failed or blocked, in the owner's WSL, and its own 9 tests and
the 1 structure check pass. ShellCheck on every script reports no findings
after 14 were fixed. `tests/deployed/dev.sh` passed 14 `gateway` and 3
Content Studio checks.
