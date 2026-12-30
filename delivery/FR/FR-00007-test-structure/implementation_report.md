# FR-00007 implementation report

Implementation of [FR-00007: Test structure by component](README.md). This
report contains no credentials, keys, tokens, or email addresses. No product
code, Worker, database, Terraform resource, or deploy changed.

## Summary

- **What changed:** every test moved from one folder per Feature Request to
  the component folders `tests/gateway`, `player`, `studio`, `client`,
  `infra`, `devops`, and `lib`, and the Godot client tests to areas in
  `apps/game-client/tests/`. Tests that several Feature Requests had split
  were merged: the contracts, the APK build, the log script, and onboarding,
  which is now one file with one shared setup. Test names no longer carry
  Feature Request numbers.
- **New:** `tests/run.sh` runs the whole general suite in one command and
  `tests/run.sh --fr <n>` an open Feature Request's own tests; the bridge runs
  it in the owner's WSL with `run-tests`. The old device bridge was deleted.
- **Result:** the same tests pass as before the move. In the owner's WSL,
  `tests/run.sh` reports 28 parts passed, 0 failed, 0 blocked (Vitest 287,
  GUT 107, onboarding 62), and the deployed tests pass (14 and 3).
- **Found and fixed:** 14 ShellCheck findings in scripts that had never been
  checked, and an onboarding test that used the owner's real pnpm and
  browser folder in WSL.
- **Deviations:** none. **Open before In Review:** none.

## Created and changed

| Path | Result |
|---|---|
| `tests/run.sh` | New. Runs the general suite (Vitest, the type check, the end-to-end tests, every shell test in the component folders, and ShellCheck) and reports each part as `PASS`, `FAIL`, or `BLOCKED`, with a summary; exits 0, 1, or 2. `--fr <n>` runs `tests/fr/FR-<n>/` (Vitest with `DD_FR=<n>` and its shell tests) and `apps/game-client/tests/fr/FR-<n>/` (GUT). A failing part shows its `FAIL` lines first, then the end of its output. |
| `tests/gateway/`, `tests/player/`, `tests/studio/`, `tests/client/`, `tests/infra/`, `tests/devops/`, `tests/lib/` | The general suite by component, moved with `git mv` from `tests/FR-00000/` to `tests/FR-00006/` (table below). |
| `apps/game-client/tests/{api,auth,loading,project,screens,support}/` | The GUT tests by area, moved from `apps/game-client/tests/FR-00005/` and `FR-00006/`; one shared `stub_transport.gd` and `fixtures.gd` in `support/`. |
| `vitest.config.ts` | The 8 projects keep their names and environments; their paths point to the component folders. `frTests()` adds `tests/fr/FR-<n>/<component>/` to each project only when `DD_FR=<n>` is set. |
| `package.json` | `typecheck` runs 13 `tsc -p` calls instead of 17, one per test folder; `test:e2e` uses `tests/studio/e2e/playwright.config.ts`. |
| `apps/game-client/.gutconfig.json` | Lists `api/`, `auth/`, `loading/`, and `project/`, so `fr/` and `screens/` never run in the general suite. |
| `tests/client/client_test.sh` | Takes an optional `res://tests/fr/FR-<n>/` folder for `--fr`. |
| `devops/bridge.sh` | New request `run-tests [--fr N]`, which runs `tests/run.sh` in the owner's WSL. |
| `devops/game-client/build-apk.sh` | Runs `tests/client/client_test.sh`. |
| `devops/game-client/device-bridge.sh`, `tests/FR-00005/device_bridge_test.sh` | Deleted; `devops/bridge.sh` and `tests/devops/bridge_test.sh` cover the device requests. |
| `tests/README.md`, `devops/README.md` | The new layout, `tests/run.sh`, the bridge request, and the new test paths. |
| `devops/env.sh`, `tests/deployed/gateway.sh`, `tests/deployed/studio.sh`, and several tests | ShellCheck directives and fixes (finding 1). |

Commit: `458acd8`, pushed in `787c453` with a merge of the owner's commits
from `origin/main`. `tests/fr/` holds only the earlier per-Feature Request
deployed tests, unchanged; `tests/fr/FR-00007/` was emptied (below).

### Where each test went

| From | To |
|---|---|
| `FR-00001/health.test.ts` | `gateway/health.test.ts` |
| `FR-00001/contracts.test.ts` + `FR-00005/contracts.test.ts` | `gateway/contracts.test.ts` (merged, 2 + 4 tests) |
| `FR-00005/app-version.test.ts`, `app-version-logic.test.ts`, `request-log.test.ts`, `helpers.ts`, `env.d.ts`, `tsconfig.json`, `thresholds/`, `misconfigured/` | `gateway/` |
| `FR-00006/gateway/` | `gateway/identity/` |
| `FR-00006/player/` | `player/` |
| `FR-00003/api/`, `FR-00004/api/` | `studio/api/` |
| `FR-00003/web/`, `FR-00004/web/` | `studio/web/` |
| `FR-00003/ui/`, `FR-00004/ui/` | `studio/ui/` |
| `FR-00003/e2e/`, `FR-00004/e2e/` | `studio/e2e/` |
| `FR-00000/onboarding_test.sh`, `FR-00001/onboarding_node_test.sh`, `FR-00002/onboarding_gh_test.sh`, `FR-00003/onboarding_access_test.sh`, `FR-00005/onboarding_client_test.sh`, `FR-00006/onboarding_key_test.sh` | `devops/onboarding_test.sh` (merged, one shared setup, 62 tests) |
| `FR-00005/build_apk_test.sh` + `FR-00006/build_apk_test.sh` | `devops/build_apk_test.sh` (merged, 19 + 7 tests) |
| `FR-00005/logs_tail_test.sh` + `FR-00006/logs_tail_account_test.sh` | `devops/logs_tail_test.sh` (merged, 8 + 4 tests) |
| `FR-00001/workspace_test.sh`, `typecheck_test.sh` | `devops/` |
| `FR-00003/deploy_script_test.sh` | `devops/deploy_studio_api_test.sh` |
| `FR-00004/db_query_test.sh`; `FR-00006/player_query_test.sh`, `dev_tools_test.sh`, `signing_key_test.sh` | `devops/` |
| `FR-00000/terraform_test.sh` | `infra/terraform_state_test.sh` |
| `FR-00001/terraform_guard_test.sh`, `terraform_worker_test.sh` | `infra/terraform_guard_test.sh`, `infra/workers_test.sh` |
| `FR-00003/terraform_access_test.sh` | `infra/access_test.sh` |
| `FR-00004/terraform_test.sh` | `infra/content_d1_test.sh` |
| `FR-00005/config_test.sh` | `infra/gateway_config_test.sh` |
| `FR-00006/config_test.sh`, `schema_test.sh` | `infra/player_config_test.sh`, `infra/player_schema_test.sh` |
| `FR-00005/client_test.sh`, `screens_test.sh`, `client_scope_test.sh` | `client/client_test.sh`, `client/screens_test.sh`, `client/scope_test.sh` |
| `FR-00005/fake_client_toolchain.sh` | `lib/fake_client_toolchain.sh` |
| `game-client/tests/FR-00005/test_api_client.gd`, `test_response_parser.gd` | `api/` |
| `game-client/tests/FR-00005/test_loading_screen.gd`, `test_version_check.gd`, `test_safe_area.gd`; `FR-00006/test_loading_sign_in.gd` | `loading/` |
| `game-client/tests/FR-00006/test_auth_session.gd`, `test_token_store.gd`, `test_no_secrets_in_log.gd` | `auth/` |
| `game-client/tests/FR-00005/test_project_settings.gd`; `FR-00006/test_android_export.gd` | `project/` |
| `game-client/tests/FR-00005/screens/` | `screens/` |
| `game-client/tests/FR-00005/fixtures.gd` + `FR-00006/fixtures.gd`; `FR-00005/stub_transport.gd` + `FR-00006/stub_transport.gd`; `FR-00006/stub_play_games.gd` | `support/` (fixtures merged; the FR-00006 stub transport, a superset, kept) |

Renamed: the `FR-0000x: ` prefix was removed from every test name, test
message, and summary line in the general suite, mechanically. No name became
ambiguous or a duplicate. Product data that names a Feature Request, such as
a permission's `addedBy: "FR-00004"`, was not changed. Comments that record
where a check came from were kept.

## Tests written for this Feature Request

Written first in `tests/fr/FR-00007/`, where both failed because
`tests/run.sh` did not exist and the tests were still in Feature Request
folders; moved to `tests/devops/` when they passed:

- `run_test.sh`, 9 tests: every part runs and the run exits 0; `tests/fr/`,
  `tests/deployed/`, and `tests/lib/` never run; a failing part fails the run
  while the others still run; exit 2 is blocked; a missing tool is blocked;
  `--fr` runs only that Feature Request's tests with `DD_FR` set, and its
  Godot client tests; `--fr` refuses a value that is not a number; the
  summary counts the parts and no credential is printed;
- `structure_test.sh`, 1 check: no test file in a `tests/FR-*` or
  `apps/game-client/tests/FR-*` folder.

`tests/devops/bridge_test.sh` gained the `run-tests` checks (11 tests). `--fr`
for GUT was also checked by hand with a temporary failing test in
`apps/game-client/tests/fr/FR-00099/`: it ran and failed alone, and the
general run stayed at 107; the folder was deleted.

## Implementation decisions

Decisions 1 to 10 were approved by the project owner on 2026-12-29, before the
tests were written (recorded in `doc/todo.md`): keep the 8 Vitest projects;
`DD_FR` for an open Feature Request's Vitest tests; one `tsconfig.json` per
test folder; shared shell helpers in `tests/lib/`; `tests/infra/` one file
per subject, merges only where several Feature Requests test one thing; GUT
`support/` and areas listed in `.gutconfig.json`; strip the prefix
mechanically; the parts of `tests/run.sh`; the new paths in `build-apk.sh`
and the Playwright configuration; `git mv` first, then edit.

During implementation the owner chose, on 2026-12-29, option A for the
onboarding merge: one shared base setup with every stand-in combined, and a
small setup per area that adds only what is specific to it (finding 3).

## Approved deviations

None. The two points below follow the approved decisions:

- the `gateway` and Player Identity request-log tests stay in two files,
  `gateway/request-log.test.ts` and `gateway/identity/request-log.test.ts`,
  because they run in two Vitest projects with different environments
  (decision 1); decision 5 named the request log as a merge;
- the GUT test runner is `tests/client/client_test.sh`, as decision 9 said,
  not a separate GUT part of `tests/run.sh`: it runs as one of the shell tests.

## Findings during implementation

1. **ShellCheck had not covered every script.** The ShellCheck command listed
   in `AGENTS.md` before FR-00006 did not include `devops/*/*.sh` or the newer
   test folders. `tests/run.sh` checks every `.sh` file under `devops/` and
   `tests/`, and found 14 findings in FR-00006's scripts and in this Feature
   Request's new tests; all were fixed, and ShellCheck now reports nothing.
2. **The onboarding test used the owner's real tools.** In the owner's WSL,
   where the bridge loads `devops/env.sh`, `PNPM_HOME` pointed the onboarding
   script at the real pnpm, and `PLAYWRIGHT_BROWSERS_PATH` at the real browser
   folder, so 5 checks failed there but not in Claude's shell. The test now
   removes those variables and the Terraform variables before it runs.
3. **The onboarding tests had five different setups**, not one, with stand-ins
   that behaved differently (`curl`, `jq`, `gh`, `sudo`, `pnpm`). The shared
   setup combines them; the counts are unchanged.
4. **`tests/run.sh`'s own test found the real ShellCheck** in `/usr/bin` in the
   owner's WSL. It now runs with only stand-ins and basic system tools.
5. **The stripped prefix also matched one fixture value,** the title
   `FR-00009: Something new` in the bridge test; it was restored.
6. **`origin/main` had three new commits** from the owner (game psychology and
   mockups) when this was pushed. They were merged, after the owner's
   approval, with one conflict in `doc/todo.md`, and the suite passed again
   before the push.

## Test results

| Test | Baseline (before) | After |
|---|---|---|
| Vitest (`pnpm test`), owner's WSL | 287 in 26 files | 287 in 25 files (contracts merged) |
| `pnpm run typecheck` | passed, 17 calls | passed, 13 calls |
| `pnpm run test:e2e` | 4 passed | passed |
| GUT client tests | 107 | 107 |
| Onboarding | 62 passed, 1 blocked, in 6 files | 62 passed, 1 blocked here; 62 passed in the owner's WSL |
| APK build / log script | 19 + 7 / 8 + 4 | 26 / 12 |
| Every other shell test | as in the baseline | the same counts |
| `tests/devops/run_test.sh`, `structure_test.sh`, `bridge_test.sh` | — | 9, 1, 11 |
| ShellCheck on every script | not run on every script | no findings |
| `tests/run.sh`, owner's WSL (twice, before and after the merge) | — | 28 passed, 0 failed, 0 blocked |
| `tests/deployed/dev.sh` | 14 and 3 | 14 and 3 |

Baseline and final counts are in `build/fr7/`, which is not committed.

## Open before In Review

None. The Feature Request is tracked in GitHub Issue #8.

## Limitations and follow-up work

- `tests/run.sh` takes several minutes, mostly the Workers-runtime Vitest
  projects and the end-to-end tests on the Windows drive.
- Nothing enforces running it before a commit; it is a rule in
  `test-driven-development.md` (DD-025), and CI is a later Feature Request.
- Comments in the moved tests still say which Feature Request first wrote a
  check; they are history, not names.
- The as-built pages' current-state sections are updated in this Feature
  Request's documentation step.

## GitHub Issue completion recap

> FR-00007 Test structure by component is implemented. The tests moved from
> one folder per Feature Request to the component folders `tests/gateway`,
> `player`, `studio`, `client`, `infra`, and `devops`, and the Godot client
> tests to areas, with the same tests passing as before; tests that several
> Feature Requests split are merged, including one onboarding test, and test
> names no longer carry Feature Request numbers. `tests/run.sh` runs the
> general suite in one command and `--fr <n>` an open Feature Request's own
> tests; the bridge can run it in the owner's WSL. In the owner's WSL it
> reports 28 parts passed, none failed or blocked.
