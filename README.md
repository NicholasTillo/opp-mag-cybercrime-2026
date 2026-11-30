# The RedLine Bust — an interactive cybercrime investigation

The opening session of the **2026 OPP/MAG Cybercrime Training Days** (Toronto, November 24, 2026), built in Godot by **SuspiciousChestStudios**.

The room, about half police (OPP, RCMP and municipal services) and half Crown and defence lawyers, worked a cybercrime file together. Each table talked through every decision and voted on their phones. The room's choices set what happened next, and at the end whether the case held up in court.

![A decision result in the 3D command centre](docs/screenshots/show/3d_17_impact.png)

## What the audience saw

1. **Four 911 calls.** The show opens with four phone recordings from people who have just been defrauded: a cloned voice, a deepfake video call, an AI-written invoice and a fake online friend.
2. **The briefing.** Operation Magnus, the real October 2024 international takedown of the RedLine infostealer, has handed Canadian police a package of seized data. Those four victims are in it.
3. **Six decisions over 30 minutes.** Which victim file to work first, how to follow the stolen data, how to get records out of an uncooperative foreign host, what to do about locked phones, how to seize the cryptocurrency. Every decision is a real investigative and legal problem: production orders, MLATs, Charter sections 7 and 8, digital-asset warrants.
4. **Table talk, then the vote.** The camera holds on the question, then pulls back into the command centre while a 90-second timer runs. Tables vote on Slido and the operator enters the counts.
5. **Consequences.** Each result shows what the room's choice achieved and the problem it leaves behind. Risky choices are remembered.
6. **The Crown's assessment.** At the end, the choices that cut corners come back. Depending on the path, the Crown proceeds on all six suspects or on two.
7. **The debrief.** The room's whole path is drawn as a decision tree, then handed to the panel for discussion.

RedLine and Operation Magnus are real. Every company, suspect, victim, wallet and record shown is fictional.

## How it is built

- **Godot 4.7, GDScript, Compatibility renderer.** It had to run on unknown venue hardware with integrated graphics, with no network.
- **A 3D operational command centre** made from simple shapes and lighting. The camera pushes in to the wall screen for each decision and pulls back to the room for table talk. A flat 2D version runs on its own as a fallback.
- **The story is data, not code.** All 28 screens, the branching, the risk flags and both endings live in `story.json`. Later screens add lines depending on earlier choices (`when` / `flag`).
- **48 procedural animations** (`fx/vignette.gd`) illustrate the results: data moving through markets, wallets draining, locks, races against a clock.
- **An operator console** on a second screen: what is showing, what comes next, vote entry, clock control, camera adjustment and fullscreen. Every key has a button, so it can be run with a mouse under pressure.
- **Audio pipeline:** the 911 calls were voiced, then run through `tools/phone.sh` (ffmpeg) to sound like a real phone line: band-limited, 8-bit crushed, compressed and levelled. A live voice graph in each caller's box is driven by a spectrum analyser.
- **Fit check:** `test/fit_check.tscn` steps through every screen at 1080p and reports any text that overflows, so wording changes up to show day could not break the layout.
- **Review tooling:** `tools/make_decisions_pdf.py` and `tools/make_slides_pdf.py` generate PDFs from `story.json` for the subject-matter reviewers.

## Run it

**Windows build:** download the zip from [Releases](../../releases), unzip it, and run `OperationSkeletonKey.exe`. Keep the `media` folder beside the exe.

**From source:** open the folder in Godot 4.7.2 and run `test/room.tscn` (the 3D show) or `test/flat.tscn` (the flat fallback).

| Key | Action |
|---|---|
| Space | Next screen |
| T | Start table talk on a vote |
| C | Open or close the operator console |
| F11 | Fullscreen (drag the window to the projector first) |

`test/trailer.tscn` plays a one-minute reel of every screen type. A recording is in `docs/operation-skeleton-key-demo.mp4` (made before the final wording and audio passes).

## Repository

| Path | What it is |
|---|---|
| `story.json` | The whole show: screens, options, branches, endings |
| `ui/dashboard.gd` | Audience screen and show runner |
| `ui/console.gd` | Operator console |
| `test/room.gd`, `test/wall.gd` | 3D command centre and its side screens |
| `fx/vignette.gd` | The procedural animations |
| `media/` | Images, call recordings and sounds (loaded from beside the exe) |
| `tools/` | Audio processing and review-PDF scripts |
| `docs/` | Planning notes, visual style guide, screenshots and review PDFs |

## Credits

Design and development by **SuspiciousChestStudios**, with scenario direction and legal review from the OPP and Ministry of the Attorney General presenters who ran the session.
