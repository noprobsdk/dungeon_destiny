# FR-00008: Dungeon prototype

- **Status:** In Specification
- **Sprint:** Not used. The project has one developer, so sprints are not used.
- **Type:** Implementation
- **Tracking:** GitHub Issue to be created after the owner approves its text.

## 1. Purpose

Build the first playable space of the game: a graphic dungeon in the Godot
client that the player walks through, from the Entrance to the Exit Portal,
with a dot as the Hero. It tests what every later gameplay Feature Request
depends on: the camera and scale, one-thumb movement, the dungeon route, a
reusable building kit, and performance on the owner's Android tablet.

It contains no enemies, combat, Stage logic, Traits, rewards, Hero data, or
server changes. What is learned is recorded in the implementation report and
carried into the as-built and design documentation afterwards.

## 2. Implementation sequence

1. Move this Feature Request to `Backlog`, then to `In Progress`.
2. Review the implementation decisions with the project owner.
3. **Layout data and route check first.** Write the tests in
   `tests/fr/FR-00008/` and `apps/game-client/tests/fr/FR-00008/` and
   confirm they fail, then build the prototype layout data and its validation
   until they pass.
4. **Building kit and dungeon scene.** Build the kit and the scene that builds
   the dungeon from the layout data.
5. **Movement and camera.** Build the floating joystick, the dot's movement
   and wall collision, the following camera, and the camera settings.
6. **Screens.** Add Enter dungeon, Exit reached, and Leave the dungeon, and the
   dev-only debug view.
7. Build the debug APK and verify it with the project owner on the tablet
   (Section 16).
8. Move the new tests into the component folders.
9. Complete `implementation_report.md` and move to `In Review`.
10. After acceptance, hand over to documentation and as-built.

## 3. Scope boundaries

This Feature Request creates or changes:

- one prototype dungeon layout, kept as data in the Godot project, following
  the route Entrance > Normal > Horde > Hazard > Elite > Boss > Exit Portal
  with four transition areas;
- a building kit of primitive pieces in a Godot `MeshLibrary` and a
  `GridMap`-based dungeon scene built from the layout data;
- the player's dot, its movement with a floating virtual joystick, and wall
  collision;
- a camera that follows the dot, with its values as project settings;
- simple lighting;
- the Enter dungeon button on the Ready screen, the Exit reached screen, and
  the Leave the dungeon prompt;
- a debug view in development builds only;
- the tests for these, and `tests/README.md` and `devops/README.md` where the
  commands change.

This Feature Request does not create or change:

- enemies, combat, automatic attacks, damage, or death;
- Stage logic, encounters, Traits, Tactical Pause, XP, or rewards;
- Hero records, Hero creation, or the Ranger: the dot is not a Hero
  (decision 2);
- the `gateway`, `player`, Content Studio, Content D1, Player D1, the runtime
  manifest, `maze_layouts`, or any deploy;
- the art direction, models from the 3D pipeline or Meshy, textures, or a HUD;
- landscape, iOS, release builds, or store listings;
- files in `doc/`; findings go into the implementation report (decision 9).

Deferred to later Feature Requests: the automatically created Ranger, the
layout in Content Studio and the manifest, enemies and Stage logic, and the
art direction.

## 4. Source

- [Core game loop](../../../doc/01-game-design/core-game-loop.md), Dungeon
  Level loop, steps 2, 3, and 8.
- [Dungeon Level and Stage design rules](../../../doc/04-content-design/dungeon-and-stage-design-rules.md).
- [Source of truth](../../../doc/source-of-truth.md) and DD-002: concrete mazes
  belong in Content Studio (decision 1 is a time-limited exception).
- [DD-022](../../../doc/12-decisions/decision-log.md): simple placeholder
  models until the gameplay is proven.
- [DD-025](../../../doc/12-decisions/decision-log.md) and
  [`test-driven-development.md`](../../../doc/test-driven-development.md).
- The owner's design proposal "Dungeon Destiny Design Delta" (2026-12-29),
  pages 2, 3, 4, and 10: the camera and scale targets, the spatial route,
  the room character of each Stage type, and modular pieces. The proposal is
  not part of the repository and is not approved design; only what this
  Feature Request takes from it applies here.
- [FR-00005](../FR-00005-godot-android-client/README.md) and
  [FR-00006](../FR-00006-play-games-sign-in/README.md): the client, its
  loading and Ready screens, and the APK build.

Design baseline commit: to be set when the specification is committed.

Source-document readiness gate: passes for this scope with the approved
decisions below; no Stage, enemy, or Hero rule is used.

## 5. Target ownership

- **Godot app:** owns the prototype layout, the building kit, the dungeon
  scene, movement, camera, and screens.
- **Database, online services, Content Studio, runtime manifest, 3D
  production:** N/A in this Feature Request.

## 6. Prerequisites and deployment blockers

- FR-00007 is `Complete`.
- The owner's Samsung Android tablet and the bridge, as in FR-00006.
- The Godot toolchain from `devops/onboarding.sh`.

Blockers: none.

## 7. Approved decisions

Decided by the project owner on 2026-12-30, after grilling:

1. **Prototype layout in the client.** One prototype layout is kept as data in
   the Godot project. It is explicitly not content: not a published Dungeon
   Level, and not a `maze_layouts` record. A later Feature Request moves the
   layout to Content Studio and the manifest; until then this is a
   time-limited exception to `source-of-truth.md`.
2. **The dot is not a Hero.** It is only the player's figure for this run. No
   Hero is created and nothing is stored. The automatically created Ranger is
   a later Feature Request.
3. **Floating virtual joystick.** Touching anywhere shows the joystick under
   the thumb; the dot moves in its direction at a fixed speed while the
   thumb is held, and stops when it is lifted. The dot collides with walls and
   slides along them. The camera follows the dot.
4. **The whole route as one path.** Entrance, Normal, Horde, Hazard, Elite,
   Boss, and Exit Portal, joined by four short transition areas marked
   "Trait choice" (visual only), with no bypass. Room character follows the
   proposal: Entrance small; Normal about 20 x 25 units; Horde about
   40 x 60 units with open floor; Hazard a narrow corridor; Elite medium; Boss
   a large arena; the Exit Portal a ring. Each room has its own floor colour
   and a name on the floor. All openings are open.
5. **Entering and leaving.** The Ready screen gets Enter dungeon. The dot
   starts in the Entrance. Entering the Exit Portal ring shows Exit reached
   with Play again (start again in the Entrance) and Back (to Ready). A pause
   button and Android's Back button ask Leave the dungeon? and return to
   Ready. Nothing is saved and no server call is made in the dungeon.
6. **Primitive building kit.** Floor tile, wall, corner, doorway, and pillar in
   a `MeshLibrary`, placed by a `GridMap` from the layout data; flat colours,
   no textures; a warm directional light and blue-tinted ambient light, no
   real-time shadows. The layout names pieces and places only, so pieces from
   the 3D pipeline can later replace the primitives one for one.
7. **Camera targets are tried, not adopted.** The proposal's targets are the
   starting values: about 60 degrees downward, about 20 x 35 units visible in
   portrait, and the dot about 6% of the screen height. They are project
   settings, not code. A dev-only debug view, toggled with one tap, shows the
   frame rate, the camera angle, the visible area, and the dot's share of the
   screen height. The values chosen on the tablet are recorded in the
   implementation report.
8. **60 FPS is required** on the owner's tablet, in the Horde arena and while
   moving along the whole route, measured with the debug view.
9. **No design documents first.** This Feature Request changes no file in
   `doc/`. What is learned is recorded in the implementation report and
   carried into the as-built and, for large changes, the design documentation
   afterwards.

## 8. Data model and Content Studio

No database or Content Studio change. The prototype layout is data in the
Godot project (decision 1): a grid of named pieces, the rooms with their
names, types, and areas, the start position in the Entrance, and the Exit
Portal. Its format is an implementation decision; it should be easy to carry
into `maze_layouts` later.

## 9. Runtime manifest and Godot runtime

No manifest is used. The client adds a dungeon scene after the Ready screen
(decision 5). The dungeon is built from the layout data when the scene opens.
Portrait only, as today.

## 10. Online services and access

N/A. The dungeon makes no server call. Sign-in and the Ready screen stay as in
FR-00006.

## 11. Player experience and UX

- Ready shows Enter dungeon below the Account.
- In the dungeon: the dot, the joystick while the thumb is down, a pause
  button, and the room names on the floor; no other HUD.
- The joystick appears under the thumb, anywhere on the screen except the
  pause button.
- Exit reached has Play again and Back; Leave the dungeon? has Leave and Stay.
- Buttons are at least 48 dp high, inside the safe area, as in FR-00005.

## 12. 3D assets and production contracts

Primitive pieces only, built in the Godot project (DD-022). They do not go
through the 3D asset store or the runtime GLB contract.

## 13. Logging, telemetry, and diagnostics

- The client logs entering the dungeon, the room the dot enters, reaching the
  Exit Portal, and leaving, with the elapsed time; nothing personal.
- The debug view is in development builds only.

## 14. Test-first implementation

Written first and failing, in `tests/fr/FR-00008/` and
`apps/game-client/tests/fr/FR-00008/`; moved into `tests/client/` and
`apps/game-client/tests/dungeon/` when they pass:

- **Layout:** every piece name is in the building kit; the rooms are
  Entrance, Normal, Horde, Hazard, Elite, Boss, and Exit Portal in that order,
  with the four transition areas between Normal and Boss; there is exactly one
  path from the start to the Exit Portal, and it passes the rooms in order;
  the Horde room is at least 40 x 60 units and has open floor; the start is in
  the Entrance.
- **Movement:** the joystick direction moves the dot at the fixed speed; the
  dot stops when the touch ends; it cannot pass through a wall and slides
  along it.
- **Camera:** it follows the dot; its angle and visible area come from the
  project settings.
- **Screens:** Enter dungeon opens the dungeon with the dot in the Entrance;
  entering the Exit Portal shows Exit reached; Play again restarts; Back and
  Leave return to Ready; Back on Android asks first.
- **No server call** is made while in the dungeon.
- **Debug view:** present in a development build, absent from other builds.

The general suite (`tests/run.sh`) keeps passing at every commit; the
FR-00008 tests run with `tests/run.sh --fr 8`.

## 15. Implementation report

`implementation_report.md` is required before this Feature Request moves to
`In Review`. It records what was built, the layout format, the camera values
chosen on the tablet, the measured frame rates, the implementation decisions,
deviations, findings, where each new test moved, limitations, follow-up work
for the documentation step, and a ready-to-post GitHub Issue completion recap.

## 16. Verification

- `tests/run.sh` passes with nothing failed, the FR-00008 tests have been
  moved into the component folders, and `tests/run.sh --fr 8` finds nothing
  left.
- The debug APK builds and installs on the owner's tablet.
- On the tablet, with the owner:
  - Enter dungeon opens the dungeon with the dot in the Entrance;
  - the joystick moves the dot in every direction, the dot stops when the
    thumb is lifted, and it slides along walls without passing through;
  - the dot can walk the whole route in order, and no opening skips a room;
  - every room shows its name and floor colour;
  - entering the Exit Portal shows Exit reached; Play again and Back work;
  - Leave the dungeon? and Android's Back button return to Ready;
  - the debug view shows at least 60 FPS in the Horde arena and along the
    route;
  - the camera values the owner chooses are recorded.
- The client log shows the room changes and no server call in the dungeon.

Acceptable evidence: test output, screenshots and debug-view readings from the
tablet, and log lines. Evidence must not show tokens, account IDs beyond the 8
characters the app shows, or email addresses.

## 17. Acceptance criteria

- All checks in Section 16 have passed.
- `implementation_report.md` is complete.
- No decisions are unresolved.
- No unapproved changes were made.

## 18. Unresolved decisions

None. Implementation decisions, such as the layout format, the grid size, the
dot's speed, and the joystick's size and dead zone, are reviewed in step 2.
