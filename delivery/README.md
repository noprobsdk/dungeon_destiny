# Delivery

`delivery/` records the delivery of the design in `doc/`, Feature Request by Feature Request.

`doc/` states what the game is meant to be. It is not evidence that anything has been built.
A Feature Request is kept here from the start of specification and records what is to be built,
how it was built, and how it was verified. `_as-built/` documents only what has been implemented
and verified.

Every change under `delivery/` follows the workflow in
[Documentation and delivery change management](../doc/document-change-management.md).

## Feature Requests

Each Feature Request has one folder under `FR/`, named `FR-<number>-<name>`:

```text
delivery/
├── README.md
├── FR/
│   └── FR-<number>-<name>/
└── _as-built/
```

The number is five digits, assigned in order, and never reused. It is this repository's own
numbering. It does not correspond to an identifier in any other system.

A Feature Request folder contains a `README.md` and `CHANGELOG.md`. It may contain more where the work
needs it, such as a test plan or `implementation_report.md`. The README follows
[Feature Request how-to](../doc/howto-feature-request.md).

`_as-built/` documents the implemented and verified game and services. Each page is sourced from
its originating Feature Request, not copied from `doc/`. The directory is created when the first
Feature Request is published to it.

`_as-built/` mirrors the folder structure and page names of `doc/`. A page about a subject that
`doc/` designs uses the same path, such as `_as-built/08-technical/service-architecture/deployment-model.md`;
a subject without a design page gets a page in the matching folder. Only the structure is shared:
the content comes from the Feature Requests. Each completed Feature Request updates the pages it
affects, in the order the Feature Requests are completed, so the pages describe what has been
built so far.

## Feature Request workflow

An approved design under `doc/` is the authoritative source for a Feature Request. GitHub Issues
may track the work and may be referenced for traceability, but they are never the Feature Request
source. When specification starts, create the Feature Request folder and its `README.md` and
`CHANGELOG.md`.

```text
New
→ In Specification
→ Backlog
→ In Progress
→ In Review
→ Pending documentation
→ Complete
```

| Feature Request status | Meaning |
|---|---|
| `In Specification` | The design, scope, acceptance criteria, Feature Request document, and sprint assignment are being prepared. |
| `Backlog` | The Feature Request is specified and approved but not currently scheduled for implementation. |
| `In Progress` | Implementation is active. |
| `In Review` | The implementation is being checked against its specification and acceptance criteria. |
| `Pending documentation` | Implementation is complete and accepted; supporting and as-built documentation is being finalized. |
| `Complete` | Implementation, verification, and documentation are complete. |

## Feature Request list

| Feature Request | Status | Created |
|---|---|---|
| [FR-00000: Terraform setup](FR/FR-00000-terraform-setup/README.md) | Complete | 2026-10-07 |
| [FR-00001: Worker dev workflow](FR/FR-00001-worker-dev-workflow/README.md) | Complete | 2026-10-07 |
| [FR-00002: GitHub CLI onboarding](FR/FR-00002-github-cli-onboarding/README.md) | Complete | 2026-10-08 |
| [FR-00003: Worker access policy](FR/FR-00003-worker-access-policy/README.md) | Complete | 2026-10-09 |
| [FR-00004: Content D1 and user model](FR/FR-00004-content-d1-user-model/README.md) | Complete | 2026-10-10 |
| [FR-00005: Godot Android client skeleton](FR/FR-00005-godot-android-client/README.md) | Complete | 2026-11-07 |
| [FR-00006: Play Games sign-in](FR/FR-00006-play-games-sign-in/README.md) | Complete | 2026-11-11 |
| [FR-00007: Test structure by component](FR/FR-00007-test-structure/README.md) | Complete | 2026-12-28 |
| [FR-00008: Dungeon prototype](FR/FR-00008-dungeon-prototype/README.md) | In Specification | 2026-12-30 |

A Feature Request README uses one of the Feature Request statuses defined above. The Feature Request list
is updated whenever a Feature Request folder is added or its status changes.
