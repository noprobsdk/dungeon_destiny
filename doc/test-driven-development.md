# Test-driven development

We use test-driven development (TDD) for implementation work:
write a test for the required behaviour, confirm it fails, then
implement the behaviour and confirm the test passes.

The goal is to describe each Feature Request clearly enough that a developer
or coding agent, such as Claude, can implement and verify it without
inventing requirements.

## Feature Request readiness

Before implementation, the Feature Request description must identify:

- Its purpose, scope, and exclusions.
- The relevant design documents in doc/.
- Inputs, expected results, and failure behaviour.
- Dependencies, prerequisites, and unresolved decisions.
- Observable acceptance criteria.
- How the implementation will be tested and verified.

Resolve decisions that affect the behaviour before implementing it.
An agent must raise missing or contradictory requirements rather
than silently choosing an interpretation.

Design remains in doc/. Implementation plans and verification
results belong to the relevant Feature Request in delivery/.

## Implementation-decision review

Before writing tests or implementation code, the developer or coding agent
must identify every non-trivial implementation decision that is not already
fixed by the approved design documentation or Feature Request.

For each decision, record:

- the available options and selected recommendation;
- the reason for the recommendation;
- the affected resources, repositories, interfaces, or operations;
- implementation and operational risks; and
- how the selected option will be tested and verified.

The technical owner must approve these decisions before implementation
continues. An approval applies only to the decisions that were presented.

If a new non-trivial decision is discovered during implementation, pause the
affected work, record and present the decision using the same information, and
obtain approval before continuing. Do not hide an implementation decision in
code, a database migration, Content Studio configuration, a test, or the
implementation report after the choice has already been made.

## Development cycle

Work through one behaviour at a time:

1. Write a test derived from an acceptance criterion.
2. Run it and confirm it fails because the behaviour is missing
   or incorrect. A missing dependency or credential is not evidence
   of the intended failure.
3. Implement the smallest change that satisfies the requirement.
4. Run the test and the relevant existing tests.
5. Refactor where useful, keeping the tests passing.
6. Before committing, run the whole fast suite with `tests/run.sh`. The
   general suite must pass at every commit; only the open Feature Request's
   own tests in `tests/fr/FR-<number>/` may fail. Record the result in the
   commit message or the implementation report.

For a defect, first add a regression test that reproduces it.

Tests must check observable behaviour and meaningful failure cases.
Do not weaken tests merely to make the implementation pass.
If a requirement changes, agree the change before updating its tests.

## Test categories

Each Feature Request identifies the test categories it needs and explains
any exclusions. Not every Feature Request requires every category.

- Unit tests: verify individual rules or functions without network
  access or service credentials.
- Configuration and data checks: verify database migrations, Content
  Studio validation rules, published manifests, and 3D asset contracts
  before deployment.
- Integration tests: verify interactions with real dependencies,
  including the database, online services, authentication, and manifest
  publication.
- End-to-end tests: verify a complete workflow in the target
  environment, such as publishing content in Content Studio and
  confirming that the Godot app loads and plays it.

Regression tests protect previously working behaviour and may
belong to any of these categories.

For each required test, the Feature Request records:

- The acceptance criterion it verifies.
- Whether it runs locally, on a target device, or in a deployed
  environment.
- Required credentials, permissions, and existing resources.
- The command or procedure and expected result.
- Any resources created, expected costs, and cleanup steps.

Write deployed-environment and device test scenarios and assertions
before implementation, even when they cannot run until the environment
exists. Run them once their prerequisites are available.

A deployed-environment or device test blocked by missing access or
infrastructure is recorded as blocked, not passed. Local tests and
mocks do not replace required deployed verification.

## Test structure

Tests are organised by component, not by Feature Request (DD-025). Later
Feature Requests change earlier behaviour, so tests grouped by the Feature
Request that first wrote them stop describing the system.

- **The general suite** describes the current behaviour of each component
  and always runs. It lives in `tests/<component>/`, such as
  `tests/gateway/`, `tests/player/`, `tests/studio/`, `tests/client/`,
  `tests/infra/`, and `tests/devops/`, and the Godot client's tests in
  `apps/game-client/tests/<area>/`. It always passes, also while a Feature
  Request is being developed.
- **A Feature Request's new tests start in `tests/fr/FR-<number>/`** (and
  `apps/game-client/tests/fr/FR-<number>/` for the Godot client). They are
  written first and fail, as in the development cycle, and may be committed
  failing. When the code makes them pass, the Feature Request moves them into
  the component folders before it moves to `In Review`.
- **Tests whose behaviour a Feature Request changes** are general tests: they
  are updated in the component folders in the same commit as the code, so the
  general suite never fails.
- **Test names describe behaviour**, such as "sign-in with a refused code
  answers SIGN_IN_FAILED", without a Feature Request number. The
  implementation report lists the test files and tests each Feature Request
  added or changed; Git keeps the rest of the history.
- **What stays in `tests/fr/FR-<number>/`** after the Feature Request is
  `Complete` is only checks bound to its moment, such as a one-off check of a
  data migration or an acceptance check against a particular deployed state.
  They are never changed again; they are evidence, and may fail later. The
  implementation report gives the reason for each file left there.
- **One command runs the fast suite:** `tests/run.sh` runs the general
  suite: the Vitest tests, the type check, the shell tests, the Godot client
  tests, the end-to-end tests, and ShellCheck. A test that lacks a tool or
  credentials is reported as blocked, not failed. `tests/run.sh --fr <number>`
  runs an open Feature Request's own tests, which may fail.
- **Deployed tests** live in `tests/deployed/`, by component, and run with
  `tests/deployed/dev.sh` after every deploy. They describe the current
  deployed state and change nothing.

`tests/README.md` lists every test folder and how to run it.

## Deployed verification

Use local tests and configuration or data checks where they can
verify the requirement without a deployed environment or target device.

Live integration checks are also needed for behaviour that depends
on deployed services, target devices, or published content, including
authentication, persistence, manifest consumption, Godot runtime
behaviour on target mobile devices, and 3D asset validation.

Mocks and successful local checks do not prove that the deployed
game and services work. Record separately:

- What was verified locally.
- What was verified in a deployed environment or on a target device.
- What remains unverified and why.

Define the target environment, credentials, data impact, and
cleanup procedure before running tests that create or change
deployed services, data, or published content. Existing deployment
and approval rules still apply.

Documentation-only changes do not require artificial executable
tests. Review their accuracy, consistency, and links instead.

## Coding-agent handoff

Give the agent the Feature Request description, relevant design documents,
repository instructions, and setup and test commands.

The agent must follow the development cycle, stay within the
Feature Request's scope, and report the tests run and their actual results.
It must distinguish passing, failing, and unexecuted checks.

## Completion

A Feature Request is complete when its acceptance criteria are met,
the required tests and integration checks pass, and verification
results are recorded in delivery/.

Document remaining limitations explicitly. Do not mark a Feature Request
complete while required verification is still blocked.

This workflow does not replace
[documentation and delivery change management](document-change-management.md).
