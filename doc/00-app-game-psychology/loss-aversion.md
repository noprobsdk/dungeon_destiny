# Loss Aversion and Reward Ownership

[Research overview](README.md) · [Visible goals and progress](visible-goals-and-progress.md) · [Near-misses](near-misses.md)

Loss aversion describes a tendency to weigh a setback more heavily than an equivalent improvement relative to a reference point. In a game, that reference point might be what the player started with, what they expected to earn, or what the interface made them feel was already theirs. [Kahneman and Tversky (1979)](https://doi.org/10.2307/1914185)

## What the research supports

Brown and colleagues' meta-analysis found stronger weighting of losses on average across the estimates it collected. Yechiam and Zeifa's reanalysis found that the estimate depended on aspects of the task, including how gains and losses were sized and ordered. In one symmetric, unordered subset, losses and gains received similar weights. A fixed multiplier for how painful a loss will feel in a game would go beyond this evidence. [Brown et al. (2024)](https://www.aeaweb.org/articles?id=10.1257/jel.20221698) · [Yechiam and Zeifa (2025)](https://www.sciencedirect.com/science/article/pii/S0167487025000133)

Game designer Geoffrey Engelstein applies these ideas to ownership and framing in games. Jamie Madigan's level-drain example illustrates a severe case where a character loses an established level. Losing a temporary run effect or missing a conditional payout gives the player a different starting point for interpreting the outcome. [Engelstein, Achievement Relocked](https://mitpress.mit.edu/9780262357050/achievement-relocked/) · [Madigan on level drain](https://www.psychologyofgames.com/2022/06/level-drain-and-loss-aversion-in-dd/)

## Show which state a reward is in

| State | What the player needs to know |
| --- | --- |
| Temporary | The effect applies during this attempt and ends when the attempt ends. |
| Pending | The reward depends on a stated success condition. The player can see what must happen to secure it. |
| Secured | Progress or an item has been added permanently. The results screen confirms the grant. |

These states can be presented with short labels and identifiable icons. State labels should agree across the run, the transition that secures a reward, and the results screen. An optional bonus after a clear is a separate state from earned base rewards.

## What to test

Compare two clear versions of the same reward display. Keep the actual reward amount, success condition, and failure outcome identical. Before the outcome, ask which part of the display the player thinks they already own and what will happen on failure. After the outcome, ask what they kept, how fair it felt, and whether they want another attempt.

Dungeon Destiny provides a specific research case. The design secures approved permanent run rewards only after the final Boss and Exit Portal. Previously committed Hero progress stays safe. A useful test is whether players distinguish a pending payout from permanent progress before they learn the rule through a loss. [Dungeon Destiny core game loop](../01-game-design/core-game-loop.md)
