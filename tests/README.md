# Tests

How to run Dungeon Destiny's tests. Run every command from the repository
root. Test-first rules are in
[`doc/test-driven-development.md`](../doc/test-driven-development.md).

## Layout

- `tests/FR-<number>/`: the tests added by each Feature Request. The new
  structure by component is planned as FR-00007 (see `doc/todo.md`).
- `tests/deployed/`: the deployed tests, by component. They describe the
  current deployed state, change nothing, and run after every deploy:
  `tests/deployed/dev.sh`.
- `tests/fr/FR-<number>/`: earlier per-Feature Request deployed tests, kept
  as history and not run by default.
- `tests/devops/`: tests of the `devops/` tools, by tool, not by Feature
  Request.
- `apps/game-client/tests/`: the Godot client tests (GUT).

## Tests and lint (FR-00000, FR-00001, FR-00002, FR-00003, FR-00004, FR-00005, FR-00006)

```bash
tests/FR-00000/onboarding_test.sh
tests/FR-00000/terraform_test.sh
tests/FR-00001/onboarding_node_test.sh
tests/FR-00001/workspace_test.sh
tests/FR-00001/typecheck_test.sh
tests/FR-00001/terraform_guard_test.sh
tests/FR-00001/terraform_worker_test.sh
tests/FR-00002/onboarding_gh_test.sh
tests/FR-00003/onboarding_access_test.sh
tests/FR-00003/terraform_access_test.sh
tests/FR-00003/deploy_script_test.sh
tests/FR-00004/terraform_test.sh
tests/FR-00004/db_query_test.sh
tests/FR-00005/onboarding_client_test.sh
tests/FR-00005/config_test.sh
tests/FR-00005/client_scope_test.sh
tests/FR-00005/client_test.sh
tests/FR-00005/screens_test.sh
tests/FR-00005/build_apk_test.sh
tests/FR-00005/device_bridge_test.sh
tests/FR-00005/logs_tail_test.sh
tests/FR-00006/config_test.sh
tests/FR-00006/schema_test.sh
tests/FR-00006/signing_key_test.sh
tests/FR-00006/onboarding_key_test.sh
tests/FR-00006/build_apk_test.sh
tests/FR-00006/player_query_test.sh
tests/FR-00006/dev_tools_test.sh
tests/FR-00006/logs_tail_account_test.sh
tests/deployed/dev.sh
tests/devops/bridge_test.sh
pnpm test
pnpm run typecheck
pnpm run test:e2e
shellcheck devops/*.sh devops/*/*.sh tests/FR-0000*/*.sh tests/deployed/*.sh tests/fr/*/*.sh
```

The onboarding, workspace, typecheck, guard, and Worker Terraform tests need no
credentials and change nothing. `tests/FR-00000/terraform_test.sh` runs `init`,
`plan`, and a lock test against the R2 state bucket, and runs `apply` only when
`plan` reports no changes, so it never creates resources. `pnpm test` runs the
Worker tests in the Workers runtime and the Content Studio page tests in
jsdom. The FR-00003 onboarding, Terraform, and deploy-script tests need no
credentials and change nothing. `pnpm run test:e2e` runs both
Content Studio Workers locally and tests them in Chromium, with tokens from a
local stand-in for Access's key server; it needs no credentials.
`tests/FR-00004/terraform_test.sh` reads the Terraform and Wrangler files and
needs no credentials. `tests/FR-00004/db_query_test.sh` runs the query script
against a stand-in Wrangler and needs no credentials. `pnpm test` also runs
the FR-00004 tests against a local Content D1 with every migration applied,
and `pnpm run test:e2e` runs the FR-00004 browser tests with a fresh local
Content D1 and a local stand-in for Cloudflare's API. `pnpm test` also runs
the FR-00005 `gateway` tests, including projects with raised and with invalid
thresholds. `tests/FR-00005/client_test.sh` runs the Godot client tests
headless with stubbed HTTP, and `screens_test.sh` renders every loading-screen
state at phone and tablet sizes under Xvfb; both need Godot 4.6 in WSL. The
other FR-00005 shell tests use stand-ins and need no credentials, network,
or device.
`pnpm test` also runs the FR-00006 `player` and Player Identity tests against
a local Player D1 and a stand-in for Google; the Godot client tests include
the FR-00006 sign-in tests with a stubbed Play Games plugin. The other FR-00006
shell tests use stand-ins and need no credentials, network, or device;
`config_test.sh` blocks one check without the credentials.
`tests/deployed/dev.sh` runs `tests/deployed/gateway.sh` and
`tests/deployed/studio.sh` against dev: the `gateway` (health, version, app
version check, and Player Identity answers without a valid sign-in) and
Content Studio without signing in. It changes nothing. The earlier per-FR
deployed tests are kept in `tests/fr/` as history and are not run by default.
