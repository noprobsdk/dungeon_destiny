# FR-00007: Test structure by component

- **Status:** In Specification
- **Sprint:** Not used. The project has one developer, so sprints are not used.
- **Type:** Implementation
- **Tracking:** [GitHub Issue #8](https://github.com/noprobsdk/dungeon_destiny/issues/8)

## 1. Purpose

Move the tests from one folder per Feature Request to one folder per
component, as DD-025 and [`test-driven-development.md`](../../../doc/test-driven-development.md)
require. Later Feature Requests change earlier behaviour, so tests grouped by
the Feature Request that first wrote them stop describing the system, and
running every Feature Request's tests no longer means anything.

After this Feature Request, the general suite describes the current
behaviour, `tests/run.sh` runs it with one command, and every later Feature
Request changes it in place. No product behaviour changes.

## 2. Implementation sequence

1. Move this Feature Request to `Backlog`, then to `In Progress`.
2. Review the implementation decisions with the project owner.
3. Record the baseline: `pnpm test`, `pnpm run typecheck`,
   `pnpm run test:e2e`, the client tests, and every shell test pass, with
   their counts.
4. **`tests/run.sh` first.** Write its tests in `tests/fr/FR-00007/` and
   confirm they fail, then build it until they pass, running the current
   folders. Move its tests to `tests/devops/`.
5. **Move the Vitest tests** to the component folders, change the Vitest
   projects and type-check configurations, and confirm the same tests pass.
6. **Move and merge the shell tests,** including one onboarding test with one
   shared setup, and confirm every check still runs.
7. **Move the Godot client tests** to areas and change the GUT configuration.
8. Rename the tests to describe behaviour, without Feature Request numbers.
9. Delete `devops/game-client/device-bridge.sh` and its test, with the owner's
   approval to delete.
10. Add the `run-tests` request to `devops/bridge.sh`, and update
    `tests/README.md` and `devops/README.md`.
11. Run `tests/run.sh` and the deployed tests, and compare with the baseline.
12. Complete `implementation_report.md` and move to `In Review`.
13. After acceptance, hand over to documentation and as-built.

## 3. Scope boundaries

This Feature Request creates or changes:

- `tests/run.sh`, which runs the general suite and reports each part as
  passed, failed, or blocked, and `tests/run.sh --fr <number>`, which runs an
  open Feature Request's own tests;
- the general suite by component:
  - `tests/gateway/`, with `thresholds/`, `misconfigured/`, and `identity/`;
  - `tests/player/`;
  - `tests/studio/`, with `api/`, `web/`, `ui/`, and `e2e/`;
  - `tests/client/`, the runners of the Godot client tests and screen test;
  - `tests/infra/`, the Terraform and Wrangler configuration tests;
  - `tests/devops/`, one test script per tool, including one onboarding test;
- the Godot client tests in `apps/game-client/tests/<area>/`: `support/`,
  `api/`, `loading/`, `auth/`, `project/`, and `screens/`, with
  `apps/game-client/tests/fr/` for an open Feature Request's client tests,
  outside the default GUT run;
- `vitest.config.ts`, the type-check script and `tsconfig.json` files of the
  tests, `.gutconfig.json`, and the scripts that name test paths;
- test names that describe behaviour, without Feature Request numbers;
- the tests merged where several Feature Requests test one thing: the
  contracts, the `gateway` request log, the APK build, the log script, and
  onboarding;
- deleting `devops/game-client/device-bridge.sh` and its test;
- the `run-tests` request in `devops/bridge.sh`;
- `tests/README.md`, `devops/README.md`, and `doc/todo.md`.

This Feature Request does not create or change:

- any product behaviour, Worker, database, Terraform resource, or deploy;
- `tests/deployed/`, which is already by component;
- `tests/fr/FR-00001/` to `FR-00006/`, which stay as history;
- what a test checks, except where tests are merged; no check is dropped;
- a Git hook or CI, such as GitHub Actions;
- completed Feature Requests, the Verification sections of the as-built
  pages, or other files in `doc/` (DD-025).

## 4. Source

- [DD-025](../../../doc/12-decisions/decision-log.md).
- [`doc/test-driven-development.md`](../../../doc/test-driven-development.md),
  section "Test structure".
- [`doc/howto-feature-request.md`](../../../doc/howto-feature-request.md),
  Sections 14 to 16.
- The tests of [FR-00000](../FR-00000-terraform-setup/README.md) to
  [FR-00006](../FR-00006-play-games-sign-in/README.md).

Design baseline commit: to be set when the specification is committed.

Source-document readiness gate: passes for this scope. DD-025 and
`test-driven-development.md` define the structure.

## 5. Target ownership

- **Tests:** the component folders own the general suite; `tests/run.sh`
  owns running it; `tests/README.md` lists it.
- **Database, online services, Godot app, Content Studio, runtime manifest,
  3D production:** N/A. No product code changes.

## 6. Prerequisites and deployment blockers

- FR-00006 is `Complete`.
- The owner's WSL with the toolchain from `devops/onboarding.sh`, for the
  client, end-to-end, and Terraform tests.
- `devops/bridge.sh` running in the owner's WSL, so the agent can run the
  suite there.
- The owner's approval to delete files in the repository folder.

Blockers: none.

## 7. Approved decisions

Recorded in DD-025 and `test-driven-development.md` on 2026-12-27, after
grilling with the owner:

- the general suite by component, always run, and always passing, also while
  a Feature Request is being developed;
- a Feature Request's new tests start failing in `tests/fr/FR-<number>/`, may
  be committed failing, and move into the component folders when they pass,
  before `In Review`; tests whose behaviour it changes are updated in the
  component folders in the same commit as the code;
- `tests/run.sh` runs the general suite before every commit;
  `tests/run.sh --fr <number>` runs an open Feature Request's own tests;
- test names describe behaviour; the implementation report lists the tests
  each Feature Request added or changed;
- after `Complete`, `tests/fr/FR-<number>/` keeps only checks bound to that
  Feature Request's moment;
- missing tools or credentials are reported as blocked;
  `tests/deployed/dev.sh` runs after every deploy;
- one onboarding test with one shared setup;
- the old device bridge and its test are deleted;
- as-built pages: the sections that describe the current state are updated;
  the Verification sections and completed Feature Requests are not.

## 8. Data model and Content Studio

N/A.

## 9. Runtime manifest and Godot runtime

N/A. Only the Godot client's test folders change.

## 10. Online services and access

N/A. `tests/run.sh` changes nothing in Cloudflare. Tests that need
credentials only read, as today.

## 11. Player experience and UX

N/A.

## 12. 3D assets and production contracts

N/A.

## 13. Logging, telemetry, and diagnostics

`tests/run.sh` prints one line per part, `PASS`, `FAIL`, or `BLOCKED` with its
reason, and a summary with the counts. It never prints credentials.

## 14. Test-first implementation

Written first in `tests/fr/FR-00007/`, and moved to `tests/devops/` when they
pass:

- `run_test.sh`, with stand-ins for pnpm, Godot, and the shell tests:
  `tests/run.sh` runs every part of the general suite and exits with 0 only
  when nothing failed; a missing tool or missing credentials make a part
  blocked, not failed; one failing part makes the run fail, and the other
  parts still run; it never runs `tests/fr/` or `apps/game-client/tests/fr/`;
  `--fr <number>` runs only that Feature Request's tests; it never prints a
  credential value;
- `structure_test.sh`: fails when a test file is found in a `tests/FR-*`
  folder or under `apps/game-client/tests/FR-*`, that is, anywhere outside
  the component folders, `tests/deployed/`, and the `fr/` folders.

The move itself is checked against the baseline from step 3: the same number
of Vitest tests, client tests, and shell checks pass after the move, except
where tests are merged, which the implementation report lists one by one.

## 15. Implementation report

`implementation_report.md` is required before this Feature Request moves to
`In Review`. It records the baseline and final counts, every test moved,
merged, renamed, or deleted, the implementation decisions, approved
deviations, defects, limitations, follow-up work, and a ready-to-post GitHub
Issue completion recap.

## 16. Verification

- `tests/run.sh` passes with nothing failed, in the owner's WSL.
- The counts match the baseline, apart from the merges listed in the report.
- `tests/devops/structure_test.sh` passes: no test is left in a Feature
  Request folder outside `tests/fr/`.
- FR-00007's own tests have been moved from `tests/fr/FR-00007/` to
  `tests/devops/`; nothing is left there.
- `tests/deployed/dev.sh` passes.
- `devops/bridge.sh` runs `run-tests` and returns the summary.
- `tests/README.md` lists every test folder, and no file outside `doc/` and
  completed Feature Requests names a removed test path.

Acceptable evidence: test output and the counts. Evidence must not show
credentials.

## 17. Acceptance criteria

- All checks in Section 16 have passed.
- `implementation_report.md` is complete.
- No decisions are unresolved.
- No unapproved changes were made.

## 18. Unresolved decisions

None. Implementation decisions, such as the Vitest project names and how the
type-check configurations are combined, are reviewed in step 2.
