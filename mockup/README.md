# Dungeon Destiny screen mockups

Open `index.html` in a browser. Everything runs locally, including from a `file://` URL. There are no dependencies, external fonts, account connections, network requests, or production API calls.

The screen inventory on the left, the narrow-screen picker, and previous/next arrows browse the complete collection. Buttons inside the phone connect related screens. URL fragments, such as `index.html#combat`, open an individual screen. Local preview choices are remembered for the current browser session.

## Scope and design direction

These are **visual player-app HTML mockups**, based on `doc/05-ux/` and the related game-design and gameplay-system documents. They are separate from the Godot client and Content Studio implementation. They do not approve new rules, change canonical documentation, or implement a Feature Request.

The proposed direction combines parchment and gold menus with quiet dark-green dungeon environments, clear silhouettes, an elevated three-quarter camera, and uncluttered combat controls. The original SVG miniature illustrations communicate composition and colour; they are not rendered production 3D models. A production character rig, animation, lighting, and Android performance remain subject to the repository's 3D validation gates.

Screens backed by a detailed existing UX specification are labelled **Detailed UX source**. Areas with only a required-screen outline are labelled **Layout proposal · outline only**. All names, levels, XP figures, equipment, Trait effects, character statistics, dialogue, and mission text are illustrative content, not published game data or approved balance.

## Coverage

| UX outline or specification | Included screens and states |
|---|---|
| Startup, loading, and errors | Startup, sign-in, connection error, content update, reconnect, fatal content failure |
| Main menu and Journey navigation | Journey home, Dungeon Arc progress, Journey destinations |
| Hero creation | Identity, Race/appearance, Class, Ability Scores, mandatory Level 1 choices, starting equipment, Review/confirmation, success, save failure |
| Hero management and progression | Hero overview, permanent progression |
| Camp | Preparation, conversations/services entry, next descent |
| Inventory, equipment, and loadouts | Account Inventory, item comparison, transfer confirmation, Primary/Secondary configurations |
| Dungeon gameplay and Tactical Pause | HUD, locked state, charging state, frozen-world overlay |
| Abilities, spells, and targeting | Available/unavailable actions, resource presentation, targeting validity, action queue |
| Trait selection | Three unique sample cards, tier/branch/effect/requirements, teaser, selection confirmation |
| Rewards, death, exit, and results | Boss defeated/Exit Portal, committed rewards, death, manual-exit confirmation |
| Friends, Parties, and Quest selection | Friends/Saved/Recent, Hero selection, Party assembly, invitation, eligibility, ready check, outcome/dissolution |
| Story, dialogue, and objectives | Mission briefing, Arc/immediate objectives, Camp dialogue |
| Onboarding and context help | First-use movement overlay, field guide |
| Settings, accessibility, and localization | Audio controls, language selector presentation, text sizing, reduced motion, non-colour cues |

The authoritative screen-inventory document is still listed as required in `doc/05-ux/README.md`; this mockup inventory does not replace that document.

## Important boundaries

- No real sign-in, consent, invitations, database writes, inventory transfers, purchases, or permanent Hero creation happen.
- The sample Ability Score allocation is labelled as a proposal; the production method is still undecided.
- Quest eligibility is displayed as a sample service response. No Party-size limit, eligibility formula, reconnect deadline, or Quest reward model is invented.
- Solo rewards become secured only at the Exit Portal after the final Boss. Quest outcomes do not borrow solo reward rules.
- Normal gameplay and the co-op session itself are not simulated. The Quest-session flow is deliberately condensed to the outcome screen and labelled accordingly.
- Hero rules, appearance options, equipment, ability resources, and progression values in production must come from the published content and authoritative services.
- This is a representative screen-design set, not an exhaustive implementation of every error combination or production UX requirement.

## Optional local server

From the repository root:

```sh
python3 -m http.server 8080 --directory mockup
```

Then open `http://localhost:8080`. Directly opening `mockup/index.html` also works.
