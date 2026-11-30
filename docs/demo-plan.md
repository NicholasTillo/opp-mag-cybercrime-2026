# Show plan: Operation Skeleton Key

SuspiciousChestStudios · revised Nov 17, 2026 (third revision) · built

**The scenario framework v1 (Nov 16) governs.** Where the earlier pasted notes disagree with it, the framework wins. From the notes we kept only what the framework is silent on: two endings, a command centre, audio, animations and a background screen at each part, a separate operator, 30 minutes.

## 1. Spine

A RedLine-style password stealer (called ASHFALL on screen). Dutch National Police and the FBI, coordinated through Eurojust, seize three servers, two domains and the sales channels, and recover the customer database. The file comes to Canada: Ontario suspects, and a mix of Canadian victims with no single victim. The simulation starts at victim notification and the turnover decision. Every decision is joint.

## 2. Running order (30:00 clock)

| Clock | Screen |
|---|---|
| before | Opening: the takedown abroad (narration over black), then the title |
| 30:00 | Briefing: what the partners sent; how this runs |
| 29:00 | **Part 1 · backstory · entry.** Deepfake background, two voice clips and a guess, then the vote |
| 24:30 | **Part 2 · backstory · the supply chain** |
| 20:00 | **Part 3 · SIMULATION START · victim turnover** |
| 15:30 | **Part 4 · the company that says no** |
| 11:00 | **Part 5 · device passwords** |
| 7:00 | **Part 6 · crypto seizure** |
| 3:00 | Charge approval, then the ending |
| 0:00 | Debrief card |

Each part: update, background screen with an animation, vote, result, pull-back to the command centre.

## 3. Choices

The options in every part are the framework's own, in its order (A to D in Part 1, A to E in Parts 2 to 6), reworded only to fit one line. The result text for each expands the framework's bracketed note.

| Part | Open to challenge ("at risk") | What the choice changes later |
|---|---|---|
| 1 Entry | none | The evidence the lead victim holds in Part 3 |
| 2 Supply chain | none | Which company refuses in Part 4; C and E cost days |
| 3 Turnover | B consent | C and D sour the victim (shown in Part 4) |
| 4 Cross-border | D voluntary compliance | E adds a line in Part 5 |
| 5 Passwords | A court-ordered password, B biometrics | A, B and C open the phone, which reveals a second key-holder in Part 6 |
| 6 Crypto | A exigent seizure, D transfer first | none |

**Endings.** Six arrested either way. No more than one at-risk choice: six charged. Two or more: two charged, with the room's own choices listed as the reasons. Slow choices add to a "days from the Dutch seizure to charges" line and do not change the ending.

The at-risk tags are ours and need a Crown (see `docs/QUESTIONS.md`).

## 4. Status

| Item | Status |
|---|---|
| Story on the framework (`story.json`; first story kept as `story-skeleton-key.json`) | Done |
| Choices that change later screens (`flag` / `when`) | Done |
| Two endings from the room's choices | Done |
| 3D command centre | Done |
| Audio playback | Built; untested, no sound files exist yet |
| Animations (48, one set piece per part) | Done |
| Custom images, audio and clips | Wanted list in `docs/ASSETS.md`; stock photos stand in |
| Reel script (`test/trailer.gd`) | Updated; not recorded |
| Windows export | Not done: Godot 4.7.2 export templates are not installed |

## 5. Questions for the consultant

All in `docs/QUESTIONS.md`.
