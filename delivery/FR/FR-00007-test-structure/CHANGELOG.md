# FR-00007 changelog

Approved changes to this Feature Request, newest first.

## 2026-12-30: Documentation complete

- **Change:** Published FR-00007 in `delivery/_as-built/`: the tests by
  component, the rule for an open Feature Request's tests, `tests/run.sh`,
  and the game client's test and bridge rows in
  `08-technical/service-architecture/delivery-pipeline.md`. Moved the status
  to `Complete`.
- **Reason:** Implementation, verification, and as-built documentation are
  complete, and no decision is unresolved.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`; `delivery-pipeline.md` with
  `delivery/_as-built/README.md` and `CHANGELOG.md`.
- **Verification:** All files match their approved proposals.

## 2026-12-30: Accepted, moved to Pending documentation

- **Change:** The project owner accepted the implementation against the
  Section 17 acceptance criteria. Moved the status to `Pending documentation`.
  Posted the completion recap on GitHub Issue #8.
- **Reason:** All Section 16 checks passed; `implementation_report.md` is
  complete; no decisions are unresolved; and there are no deviations.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`.
- **Verification:** All files match their approved proposals. The as-built
  documentation is still to be published.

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
