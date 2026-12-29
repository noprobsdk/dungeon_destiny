# Game Psychology

Dungeon Destiny aims to make players want another attempt because they learned something, found a build they want to explore, or made meaningful progress with their Hero. A run should give players a readable immediate goal, choices that affect play, and a clear point at which to stop. [Vision and pillars](vision-and-pillars.md) · [Player experience](player-experience.md) · [Game psychology research](../00-app-game-psychology/README.md)

## Design strategies

| Area | Proposed direction |
| --- | --- |
| Combat mastery | Keep automatic attacks simple to use and make enemy threats readable. Introduce a threat with a clear cue, let the player practice responding, and then vary its placement or combine it with a known threat. Tactical Pause gives the player a way to assess the situation during combat. Test whether players use what they learned in a new layout. [Player experience](player-experience.md) · [Tactical Pause](../03-gameplay-systems/dungeon-level/tactical-pause.md) · [Hayashida interview](https://www.gamedeveloper.com/design/the-structure-of-fun-learning-from-i-super-mario-3d-land-i-s-director) |
| Battle readiness | Evaluate an advisory **Recommended Hero Level** before a Dungeon Level. Show the **DL XP available on a clear** separately from the Hero XP needed for the next Hero Level. Readiness guidance should help players judge a challenge while leaving the existing entry rules in charge. [Core game loop](core-game-loop.md) · [Dungeon Level design rules](../04-content-design/dungeon-and-stage-design-rules.md) |
| Trait choices | Show the effect of every offered Trait and what would change if selected. Use a before-and-after value when the change can be computed reliably from the current build. For conditional effects, show the trigger and outcome. Make clear that the Trait lasts for the current attempt. [Trait-selection UX](../05-ux/trait-selection.md) · [Traits and Stage offers](../03-gameplay-systems/dungeon-level/traits-and-stage-offers.md) |
| Exit rewards and closure | Make temporary Traits, pending rewards, and secured progress easy to distinguish. After the final Boss and Exit Portal, confirm what was secured and give the player a clear way to continue to Camp. Check whether players understand before a loss that pending rewards are conditional and previously secured Hero progress stays safe. [Core game loop](core-game-loop.md) · [Loss aversion in game design](https://mitpress.mit.edu/9780262357050/achievement-relocked/) |
| Longer-term motivation | Use Dungeon Arc objectives, story discoveries, and permanent Hero progression to give individual runs a purpose. Camp is where players can see what changed and decide when to start the next Dungeon Level. [Player experience](player-experience.md) |

## Open experiments

- **Post-battle feedback and AI coaching.** This is deferred. Explore an at-a-glance cue that connects a hit or defeat to its cause, such as briefly outlining an active hazard. Provide an alternative when a critical cue relies on a single sensory channel. Test whether players notice the cue and change their response on another attempt before revisiting AI coaching. [Documentation tracker](../todo.md) · [Madigan on feedback](https://www.psychologyofgames.com/2019/01/how-video-games-do-feedback-well-and-poorly/) · [Microsoft accessibility guidance](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/103)
- **Optional rewarded ads.** If evaluated later, secure the base rewards first and offer a clearly disclosed bonus for one eligible common resource. Keep DL XP, rare drops, and unlocks fixed. Give players a direct path to Camp either way. Measure perceived pressure and progression fairness alongside ad uptake. [Google rewarded-ad policy](https://support.google.com/admob/answer/7313578)

## Playtest questions

1. Can players use a learned threat cue when its position or surrounding layout changes?
2. Can they tell how demanding a Dungeon Level is and distinguish readiness guidance from rewards?
3. Can they explain why they chose a Trait and recognize its effect during play?
4. Can they distinguish pending and secured rewards, then decide whether to start another level or stop?

Record voluntary retries alongside the reasons players give. A retry can indicate enjoyment, a desire to master an encounter, or a desire to recover lost progress.
