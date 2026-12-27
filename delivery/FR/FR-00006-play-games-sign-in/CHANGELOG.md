# FR-00006 changelog

Approved changes to this Feature Request, newest first.

## 2026-12-27: Documentation complete

- **Change:** Published FR-00006 in `delivery/_as-built/`: Player Identity,
  the tokens, and `accountId` in the request log in
  `08-technical/service-architecture/access-and-edge.md`, Player D1 and its
  query script in `data-services.md`, `dd-dev-player`, Player D1, and the
  `gateway` secrets in `deployment-model.md`, the test projects, deploy order,
  Play Games plugin, dev upload key, and bridge in `delivery-pipeline.md`,
  the game client's Play Games sign-in in `frontends.md`, and the dev upload
  key check and `devops/env.sh` in `08-technical/developer-onboarding.md`.
  Moved the status to `Complete`.
- **Reason:** Implementation, verification, and as-built documentation are
  complete, and no decision is unresolved.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`; the as-built pages above with
  `delivery/_as-built/README.md` and `CHANGELOG.md`.
- **Verification:** All files match their approved proposals.

## 2026-12-27: Accepted, moved to Pending documentation

- **Change:** The project owner accepted the implementation against the
  Section 17 acceptance criteria. Moved the status to `Pending documentation`.
- **Reason:** All Section 16 checks passed on the owner's Android tablet and
  in dev; `implementation_report.md` is complete; no decisions are
  unresolved; and the eight deviations were approved by the owner.
- **Affected files:** `README.md`, `CHANGELOG.md`; the Feature Request list in
  `delivery/README.md`.
- **Verification:** All files match their approved proposals. The as-built
  documentation is still to be published.

## 2026-12-27: Moved to In Review

- **Change:** Moved the status from `In Progress` to `In Review` and added
  `implementation_report.md`.
- **Reason:** Every check in Section 16 passed: the tests, `terraform plan`
  with no changes, the Player D1 migrations, the deployed tests, the four
  sign-in checks on the owner's Android tablet, the `accountId` in the
  `gateway` log, and the read-only Player D1 query. The approved deviations
  are recorded in the implementation report.
- **Affected files:** `README.md`, `CHANGELOG.md`,
  `implementation_report.md`, `../../README.md`.
- **Verification:** The files match their approved proposals.

## 2026-11-12: Moved to In Progress

- **Change:** Set the design baseline commit to `3c59f92` and moved the status
  through `Backlog` to `In Progress`. Corrected the refresh-token retry rule:
  a replaced token used within 30 seconds revokes the token issued for it and
  gets a new next token, because only token hashes are stored.
- **Reason:** The specification was committed; there are no unresolved
  decisions or blockers. The earlier wording, "gets the same next token",
  cannot be met when only hashes are stored. The project owner approved
  implementation decisions 1 to 10 on 2026-11-12.
- **Affected files:** `README.md`, `CHANGELOG.md`.
- **Verification:** Both files match their approved proposals.

## 2026-11-11: Feature Request created

- **Change:** Created the Feature Request with status `In Specification`. Its
  scope is automatic sign-up and sign-in on Android with Google Play Games:
  Player Identity in the `gateway` Worker with `POST /auth/sign-in`,
  `POST /auth/refresh`, and `GET /me`; Ed25519 access tokens and rotating
  refresh tokens; a new `player` Worker with Player D1 and the Account tables;
  and a Play Games plugin and sign-in step in the Godot client. All
  implementation decisions are recorded under Approved decisions. Game Center
  on iOS, Account linking, Account deletion, and Heroes are deferred to later
  Feature Requests. Tracked in GitHub Issue #7.
- **Reason:** Every later feature needs a stable UserID for each player. The
  project owner chose automatic sign-in with the platform's game service,
  ready for Game Center on iOS in a later Feature Request.
- **Affected files:** `README.md`, `CHANGELOG.md`; source decisions DD-011 and
  DD-024 in `doc/12-decisions/decision-log.md`, and the Account data model in
  `doc/07-data-model/player-state/account.md`.
- **Verification:** `README.md` matches its approved proposal. It follows the
  18 sections of the Feature Request how-to, and Section 18 lists no
  unresolved decisions.
