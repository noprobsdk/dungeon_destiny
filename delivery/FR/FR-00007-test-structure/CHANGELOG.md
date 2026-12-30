# FR-00007 changelog

Approved changes to this Feature Request, newest first.

## 2026-12-30: Moved to In Review

- **Change:** Moved the status from `In Progress` to `In Review` and added
  `implementation_report.md`.
- **Reason:** Every check in Section 16 passed: `tests/run.sh` in the owner's
  WSL with 28 parts passed and none failed or blocked, the same counts as the
  baseline apart from the listed merges, `tests/devops/structure_test.sh`,
  FR-00007's own tests moved to `tests/devops/`, `tests/deployed/dev.sh`,
  `run-tests` through the bridge, and no removed test path in the files
  outside `doc/` and completed Feature Requests. There are no deviations.
- **Affected files:** `README.md`, `CHANGELOG.md`,
  `implementation_report.md`, `../../README.md`.
- **Verification:** The files match their approved proposals.

## 2026-12-28: Moved to In Progress

- **Change:** Set the design baseline commit to `cf966a4` and moved the status
  through `Backlog` to `In Progress`. Added GitHub Issue #8 as the tracking
  issue.
- **Reason:** The specification was committed; there are no unresolved
  decisions or blockers.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`.
- **Verification:** The files match their approved proposals.

## 2026-12-28: Feature Request created

- **Change:** Created the Feature Request with status `In Specification`. Its
  scope is moving the tests from one folder per Feature Request to one folder
  per component, as DD-025 requires: the general suite in `tests/<component>/`
  and `apps/game-client/tests/<area>/`, one command `tests/run.sh` with
  `--fr <number>` for an open Feature Request's own tests, test names that
  describe behaviour, one onboarding test, and deleting the old device bridge.
  No product behaviour changes. A GitHub Issue is created after the owner
  approves its text.
- **Reason:** Later Feature Requests change earlier behaviour, so tests grouped
  by the Feature Request that first wrote them stop describing the system. The
  project owner decided the new structure on 2026-12-27 and 2026-12-28, after
  grilling.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`; source decision DD-025 in
  `doc/12-decisions/decision-log.md`, `doc/test-driven-development.md`, and
  `doc/howto-feature-request.md`.
- **Verification:** `README.md` matches its approved proposal. It follows the
  18 sections of the Feature Request how-to, and Section 18 lists no
  unresolved decisions.
