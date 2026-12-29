# Learning Patterns and Player Feedback

[Research overview](README.md) · [Mastery and challenge](mastery-and-challenge.md) · [Onboarding at the point of need](onboarding-at-the-point-of-need.md)

A player learns a pattern when they can connect a cue, a choice, and a consequence well enough to act differently next time. The video frames this as one source of fun. Its later sections discuss varying familiar challenges and testing whether the basic interaction is compelling before investing in presentation. Raph Koster develops this as a design theory. The studies below address narrower questions about teaching and feedback. [My GameDev Pal, 1:15](https://www.youtube.com/watch?v=lkatr_a1OMQ&t=75s) · [Varying patterns, 4:57](https://www.youtube.com/watch?v=lkatr_a1OMQ&t=297s) · [Testing the core interaction, 6:23](https://www.youtube.com/watch?v=lkatr_a1OMQ&t=383s) · [Raph Koster's design essay](https://www.raphkoster.com/2012/01/24/an-atomic-theory-of-fun-game-design/)

## What the player is learning

| Pattern | General example | How to tell if the player learned it |
| --- | --- | --- |
| Prediction and risk | Choose between a dependable route and a riskier route with a clearer upside. | Ask what the player expects from each route. Check whether their choices respond to changed odds or consequences. |
| Spatial reasoning | Anticipate which route stays open as a hazard spreads. | Change the layout while preserving the hazard rule. See whether the player finds a viable route. |
| Memory and recognition | Recognize a symbol encountered earlier and recall how it behaves. | Show the same signal after a delay or in a different context. Check whether the player understands it without a fresh prompt. |
| Timing and execution | Read a windup and move before the hit. | Keep the cue clear and observe whether reaction and positioning improve across attempts. |
| Teamwork and social comparison | Coordinate complementary roles or judge a result against a ranked benchmark. | Measure helpful coordination, perceived contribution, and rank-focused effort separately. See [Social connection](social-connection.md). |

These examples translate the video's categories into things a playtest can observe. Risk assessment concerns the player's decision before an uncertain outcome. [Variable rewards](variable-rewards-and-randomized-play.md) concerns how the game schedules or selects outcomes. [Video at 2:18](https://www.youtube.com/watch?v=lkatr_a1OMQ&t=138s)

## Teach, practice, then vary

1. **Introduce one readable pattern.** Give the player enough time to notice a cue and see what their response changes.
2. **Let them practice it.** Keep the cue consistent while adjusting an ordinary parameter such as distance or timing.
3. **Vary or combine it.** Put the same cue in a different layout or combine it with a second threat they already recognize.
4. **Check transfer.** Offer a fresh situation and watch what players do before adding an explanation. Success in the original setup can come from memorizing that setup.

Koichi Hayashida describes a related progression in his account of designing Super Mario 3D Land. Valve describes choosing a mechanic to teach in each Portal 2 chamber and testing for confusion again after the art pass. These are developer accounts of how the approach was used. Andersen and colleagues' study across three games found that contextual instruction helped in the most complex game, with results varying across games. Celia Hodent's onboarding write-up explains how competing signals can consume the attention needed to learn a mechanic. [Hayashida interview](https://www.gamedeveloper.com/design/the-structure-of-fun-learning-from-i-super-mario-3d-land-i-s-director) · [Valve on Portal 2 test chambers](https://gameinformer.com/b/features/archive/2010/03/17/thinking-with-portals-making-a-test-chamber) · [Andersen et al. (2012)](https://grail.cs.washington.edu/wp-content/uploads/2015/08/andersen2012tio.pdf) · [Hodent on onboarding](https://celiahodent.com/gamers-brain-ux-onboarding/)

## Feedback that supports the next attempt

**Result feedback** tells the player what happened, such as a hit, a score, or a loss. **Feedback about the action** helps connect that result to what the player did or what they can observe. For example, a brief outline of a hazard at impact can link a health drop to the space the player occupied. A separate results screen can explain what was earned or secured.

Jamie Madigan uses combat-log analysis as an example of specific feedback about actions. Hattie and Timperley's review distinguishes levels of feedback in educational settings. A separate set of shooter experiments found that useful display formats varied by the information being shown. These sources support testing whether a cue helps with a particular decision. Whether players notice or read a particular post-match cue is a playtest question. [Madigan on feedback](https://www.psychologyofgames.com/2019/01/how-video-games-do-feedback-well-and-poorly/) · [Hattie and Timperley (2007)](https://doi.org/10.3102/003465430298487) · [Peacocke et al. (2018)](https://www.csit.carleton.ca/~rteather/pdfs/Entertainment-Computing-HUDS.pdf)

For a quick cue, try shape, motion, and placement alongside optional sound, haptics, or a text equivalent where appropriate. Critical information should remain understandable when color or a single sensory channel is unavailable. Test on a phone under realistic play conditions, including muted audio. [Microsoft Xbox Accessibility Guideline 103](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/103)

## A small playtest

Build a low-detail version of one encounter while preserving the cues necessary to read it. Compare a basic outcome indicator with a version that also makes the cause visible. Keep threat behavior, power, and rewards consistent. Then introduce a layout change that uses the same rule.

- Observe whether the player notices the cue and responds differently on the next comparable attempt.
- Ask what caused the outcome before suggesting an explanation. Compare that answer with the player's actual response.
- Record voluntary retries, enjoyment, and perceived control separately. A player can improve and still want to stop.

The [Mechanics, Dynamics, and Aesthetics framework](https://users.cs.northwestern.edu/~hunicke/MDA.pdf) gives a way to connect a rule to the behavior it produces and the experience a player reports. The [Player Experience Inventory](https://www.sciencedirect.com/science/article/pii/S1071581919301302) treats progress feedback, challenge, goal clarity, and mastery as distinct things to measure.
