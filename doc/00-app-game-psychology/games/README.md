# Roguelite Game Case Studies

[Game psychology research overview](../README.md)

Mobile and desktop game case studies for comparing combat runs, upgrade choices, and progression across sessions. Archero 2 adds a stage-based archery comparison, and the Godot entries include a mobile project still in development.

## Mobile game comparison

| Game | Game engine | Google Play download band | What stands out |
| --- | --- | ---: | --- |
| [Survivor.io](survivor-io.md) | Unity | [50M+](https://play.google.com/store/apps/details?id=com.dxx.firenow) | One-handed horde combat and weapon evolutions give players build goals during a run. Chapters and permanent upgrade systems carry progress across runs. |
| [Zombie Waves](zombie-waves.md) | Unity | [10M+](https://play.google.com/store/apps/details?id=com.ddup.zombiewaves.zw) | XP-driven trait choices, permanent weapons and robots, and scheduled rewards create goals on several timescales. |
| [Heroes vs Hordes](heroes-vs-hordes.md) | Unity | [10M+](https://play.google.com/store/apps/details?id=com.swiftgames.survival) | Different hero archetypes change how players approach waves. Adventure, Arena, and guild activities give upgraded heroes several places to play. |
| [Archero 2](archero-2.md) | Unity | [5M+](https://play.google.com/store/apps/details?id=com.xq.archeroii) | Skill rarity changes the offers players evaluate. Stage challenges, countdown survival, and short PvP matches provide different tests of combat skill. |

Download bands checked on 2026-12-28. These are cumulative Android thresholds. A shared band leaves the exact order within that band unknown. The store figures cover Android reach, while the case studies describe publicly documented mechanics.

The engine sources are linked in each note. A Swift Games developer identifies Unity for Heroes vs Hordes. Public package reports identify it for the other three games.

## Godot game references

| Game | Engine and build | What stands out |
| --- | --- | --- |
| [Brotato](brotato.md) | [Godot, original desktop game](https://godotengine.org/showcase/brotato/) | Timed arena waves, a shop between waves, and builds with up to six weapons. |
| [Halls of Torment](halls-of-torment.md) | [Godot, original desktop game](https://godotengine.org/showcase/halls-of-torment/) | Dark-fantasy hordes, quest-based progression, and character build variety. |
| [Windowkill](windowkill.md) | [Godot, desktop game](https://godotengine.org/showcase/windowkill/) | The player can shoot the shrinking arena edges to reclaim space. |
| [Kosti](kosti.md) | [Godot 4, Android development build](https://vlstudio.app/work/kosti-block-nook-mobile-games/) | A mobile-first 3D horde-survival project with auto-aim and between-run outpost upgrades. |

The Brotato and Halls of Torment engine sources cover their original desktop games. Each note links to the separate Android port. Kosti is an implementation case from an in-development project.

## What to compare across games

- During a run, when does the first skill choice happen, and what do players do when the offers fail to match their plan?
- Between runs, how much does a retry depend on learning the encounter, finding a stronger build, or increasing permanent power?
- Between sessions, what brings players back to combat, claim a scheduled reward, check an event, or play with others?

These are comparison questions. Estimating the effect of an individual mechanic on enjoyment, retention, or spending would require playtests or player data.

## Public charts and references

- [SteamDB Bullet Heaven charts](https://steamdb.info/charts/?tagid=723991) track concurrent Steam players. They provide a PC comparison.
- [Zombie Waves on AppDashboard](https://appdashboard.app/app/com.ddup.zombiewaves.zw) shows estimated Android downloads and store rank history for one game.
- [AppMagic 2025 monetization report](https://appmagic.rocks/files/view/upload/Reports/EN_Monetization_Report_2025.pdf#page=23) compares estimated mobile revenue across subgenres. Its Roguelike category covers a broader set of games.
- [Survivors-likes List](https://survivorslikes.com/genre-tags/bullet-heaven/) compares game features such as control schemes, build depth, progression, and modes.
