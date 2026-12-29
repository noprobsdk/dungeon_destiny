# Tests

How Dungeon Destiny's tests are organised and run. Run every command from the
repository root. The rules are in
[`doc/test-driven-development.md`](../doc/test-driven-development.md),
section "Test structure" (DD-025).

## Running them

```bash
tests/run.sh               # the general suite; run it before every commit
tests/run.sh --fr <n>      # an open Feature Request's own tests, which may fail
tests/deployed/dev.sh      # the deployed tests; run them after every deploy
```

`tests/run.sh` runs Vitest (`pnpm test`), the type check
(`pnpm run typecheck`), every shell test in the component folders, the
end-to-end tests (`pnpm run test:e2e`), and ShellCheck. It reports each part
as `PASS`, `FAIL`, or `BLOCKED`, with a summary, and exits with 0 when
everything passed, 1 when anything failed, and 2 when nothing failed but
something was blocked. A part is blocked when its tool is missing (pnpm,
Godot, Chromium, ShellCheck) or a test needs credentials that are not loaded.

Through the bridge, the agent runs the same suite in the owner's WSL with the
`run-tests` request (`devops/README.md`, Bridge).

## Layout

| Folder | Contents | Runs |
|---|---|---|
| `tests/gateway/` | The `gateway` Worker: `/health`, the shared contracts, the app version check, and the request log (Vitest); `thresholds/` and `misconfigured/` run it with raised and invalid thresholds; `identity/` is Player Identity with a local Player D1 and a stand-in for Google | General suite |
| `tests/player/` | The `player` Worker and Player D1 (Vitest) | General suite |
| `tests/studio/` | Content Studio: `api/` (`studio-api`, with a local Content D1), `web/` (`studio-web`), `ui/` (the pages, in jsdom), and `e2e/` (both Workers in Chromium, with Playwright) | General suite |
| `tests/client/` | The Godot client: `client_test.sh` runs the GUT tests, `screens_test.sh` renders every loading-screen state at three sizes, and `scope_test.sh` checks for content that must not be in the client | General suite |
| `tests/infra/` | Terraform and the Wrangler configurations, one file per subject: the state backend, the plan guard, the Workers, Cloudflare Access, Content D1, the `gateway` and `player` configuration, and Player D1's schema | General suite; the checks that need credentials are blocked without them |
| `tests/devops/` | The `devops/` tools, one file per tool: onboarding, the APK build, the bridge, the log script, the query scripts, the dev tools, the deploy and signing-key scripts, the workspace, `tests/run.sh`, and the test layout | General suite |
| `tests/lib/` | Shared helpers for the shell tests, such as the fake game-client toolchain | Never on its own |
| `tests/deployed/` | The deployed tests, by component: `gateway.sh` and `studio.sh`, run together by `dev.sh` | After every deploy |
| `tests/fr/FR-<n>/` | An open Feature Request's new tests, which start failing; they move into the component folders when they pass. After the Feature Request is complete, only checks bound to its moment stay, such as the earlier per-Feature Request deployed tests | `tests/run.sh --fr <n>`, by hand |
| `apps/game-client/tests/<area>/` | The GUT tests by area: `api/`, `auth/`, `loading/`, `project/`; `support/` holds the shared stubs and fixtures and `screens/` the screen-test scenes | General suite, through `tests/client/client_test.sh` |
| `apps/game-client/tests/fr/FR-<n>/` | An open Feature Request's new GUT tests | `tests/run.sh --fr <n>` |

Test names describe behaviour, without a Feature Request number. Which tests a
Feature Request added or changed is listed in its implementation report.

## Shell tests

Each shell test exits with 0 when it passes, 1 when a check fails, and 2 when
nothing failed but a check was blocked. They use stand-in programs and
temporary folders unless they say otherwise, so most need no network, no
credentials, and no device:

```bash
tests/client/client_test.sh            # needs Godot 4.6
tests/client/screens_test.sh           # needs Godot 4.6 and Xvfb
tests/client/scope_test.sh
tests/devops/onboarding_test.sh
tests/devops/build_apk_test.sh
tests/devops/bridge_test.sh
tests/devops/logs_tail_test.sh
tests/devops/db_query_test.sh
tests/devops/player_query_test.sh
tests/devops/dev_tools_test.sh
tests/devops/deploy_studio_api_test.sh
tests/devops/signing_key_test.sh
tests/devops/workspace_test.sh
tests/devops/typecheck_test.sh
tests/devops/run_test.sh
tests/devops/structure_test.sh
tests/infra/terraform_state_test.sh    # init, plan, and the lock test against the R2 state; needs credentials
tests/infra/terraform_guard_test.sh
tests/infra/workers_test.sh
tests/infra/access_test.sh
tests/infra/content_d1_test.sh
tests/infra/gateway_config_test.sh
tests/infra/player_config_test.sh
tests/infra/player_schema_test.sh
```

`tests/infra/terraform_state_test.sh` runs `apply` only when `plan` reports
no changes, so it never creates resources.
