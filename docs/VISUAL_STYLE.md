# Visual style guide

Operation Critical Care · SuspiciousChestStudios · written Nov 15, 2026 · revised the same day for the consultant's feedback

This records the visual practices **as they are in the code today**, so new work matches. It describes; it does not propose. When a practice changes, change the code and this file together. Where the code is the source of a value, the file is named so the value can be checked there.

## 1. Principles

These come from decisions logged in `docs/STATUS.md` (Nov 12).

1. **The audience is police and lawyers.** The screen looks like a case file, not a game: navy and paper-white, exhibits with labels.
2. **Simplicity.** Simple shapes only (boxes, capsules, spheres, cylinders). No added detail, textures or models.
3. **Lighting is as simple as possible.** One fixed light plus flat ambient per 3D world. No shadows, glow, fog or colour-changing lights.
4. **A result is never shown as right or wrong.** The winning option is marked paper-white, not green.
5. **Status is carried by colour in fixed places** (the command centre's light bars), never by lighting or effects. The audience dashboard itself no longer lists the statuses (consultant, Nov 15).
8. **Readable from the back of the room.** Large type, few words per screen, and a picture or video wherever one helps (consultant, Nov 15).
9. **No running cost.** There is no expense tracker anywhere (consultant, Nov 15).
6. **The flat dashboard must work alone.** Anything the 3D room shows must also be readable on the dashboard.
7. **Report register.** Text we write is factual, third person and terse.

## 2. Colour

### Interface palette (`ui/dashboard.gd`)

| Name | Hex | Used for |
|---|---|---|
| `BG` | `080c14` | Screen background |
| `PANEL` | `0f1726` | Panel fill |
| `LINE` | `2c3b55` | Panel borders, bar backgrounds, unset statuses, exhibit frame |
| `TEXT` | `e8e4d8` | Paper-white: main text, clock, the winning bar |
| `DIM` | `8793a8` | Sub-header, Slido join code, captions, percentages before a result |
| `ACCENT` | `7ea6e0` | Tags, option letters, bars that did not win |
| `RED` | `ff3b4e` | Red status, situation updates, clock under one minute |
| `AMBER` | `ffb020` | Amber status, outstanding issues, SAMPLE DATA, closing question |
| `GREEN` | `2fd67b` | Green status, result wording |

The console (`ui/console.gd`) reads these from the dashboard; it defines no colours of its own.

### Status levels

Green / Amber / Red map to `GREEN` / `AMBER` / `RED`. A status with no level yet shows `LINE`. The room's light bars show the worst current level, and `CALM` (`3a8cff`) when none is set.

### Vignette colour code (`fx/vignette.gd`)

Colour identifies who or what a shape is. Keep this meaning everywhere.

| Name | Hex | Meaning |
|---|---|---|
| `BLUE` | `4c7fd0` | Canadian police; neutral links and indicators |
| `SERGE` | `b3262e` | RCMP (used once, in `coordinate`) |
| `GREY` | `9aa7bd` | Other agencies and partners |
| `PAPER` | `e8e4d8` | Documents, buildings, neutral people (same value as `TEXT`) |
| `AMBER` | `ffb020` | The contractor, or something flagged; borders; evidence tags |
| `DARK` | `3a4a6b` | Unknown people or places |
| `RED` | `ff3b4e` | The attackers, or something compromised |
| `GREEN` | `2fd67b` | Secured or authorized |
| `STEEL` | `46597a` | Furniture, servers, wallets, floor plates |

Backdrop: `BG` `0f1726` (same as the interface `PANEL`), `GROUND` `111b2e`, `GRID` `22324f`, `FLOOR` `1b2a44`.

### Room (`test/room.gd`)

Walls and ceiling `0d1320`, floor `0b0f18`, riser `0d121c`, screen surrounds and monitor backs `05070c`, desk tops `141c2c`, desk fronts `0a0e17`, people `2a3448`, desk monitors `6fb8ff` (emissive). The room is darker than everything on a screen so the screens carry the eye.

## 3. Type

IBM Plex, bundled in `fonts/` (SIL Open Font License).

| Constant | Face | Used for |
|---|---|---|
| `SANS` | Sans Condensed Medium | Theme default; labels over 26 px with no other font given |
| `BOLD` | Sans Condensed SemiBold | Titles, clock, figures, option letters, all labels of 26 px and under, all room boards |
| `SERIF` | Serif Medium | Wording to be read closely: questions, body, consequences, 911 captions |

Rules in use:

- **Capitals** for headings, tags and labels. Sentence case for questions, options and body.
- **Separator** inside a heading is two spaces, a middle dot, two spaces: `DECISION 1  ·  VOTING OPEN`.
- **Option letters** A to E.
- Labels of 26 px and under default to `BOLD` (`_label()` does this).

Every size passed to `_label()` is multiplied by `type_scale` (1.3) for the audience screen; the console builds at 1.0. To make everything larger or smaller, change that one number and re-run screenshot mode to check the final screen still fits (it is the fullest).

**Fit (Nov 19):** a screen whose text is taller than the frame shrinks all its labels in 6% steps (up to eight) until it fits (`_fit()` in `ui/dashboard.gd`); most screens need no shrinking. After editing `story.json`, run `res://test/fit_check.tscn`: it renders every screen, result and branch variant and prints any that still overflow at 1920x1080. **Figures:** IBM Plex digits are fixed-width by default (checked Nov 19), so the clock and counts do not jitter. On the vote screen the letter and percentage columns have fixed widths, so option text never re-wraps when the results fill in.

| Size in code | On screen (1920x1080) | Use |
|---|---|---|
| (fixed) | 170 | Title screen |
| 100 | 130 | Clock |
| 84 | 109 | `huge` line style |
| 64 | 83 | `title` line style |
| 58 | 75 | 911 captions |
| 44 | 57 | `head` (poll question) |
| 40 / 38 | 52 / 49 | Option letter / percentage |
| 34 | 44 | `body` |
| 30 | 39 | Header title; Slido join code; option text; `warn`, `good`, `bad`; closing question |
| 26 | 34 | `tag`, `alert`, `dim` |
| 22 | 29 | Exhibit caption; vote count line; final-screen chart titles |
| 20 | 26 | Header sub-line; final-screen chart rows |

26 px is the smallest text on the audience screen.

Line styles for `story.json` (`"style|text"`, table `STYLE` in `ui/dashboard.gd`): `body`, `tag`, `alert`, `huge`, `title`, `head`, `warn`, `good`, `bad`, `dim`. A line with no style is `body`. New story text should use these, not new sizes.

## 4. Layout

- Canvas 1920x1080, 16:9, stretch mode `canvas_items`, aspect `expand`. Built with containers only; nothing is positioned by hand.
- Outer margin 48. Gap between the header and the stage 20.
- **Header:** where the room is in the show on the left (`part` in `story.json`: heading such as `PART 3 OF 6  ·  VICTIM TURNOVER` in `TEXT`, sub-line such as `LIVE INCIDENT  ·  DECISION 1 OF 4` in `ACCENT`; replaced the show name and file number on Nov 19), **clock centred**, Slido join code right. The left and right columns share the spare width equally, which is what keeps the clock centred; keep both shorter than about 700 px.
- **Stage:** one panel, full width, under the header. There is no side panel and no footer.
- **Title screen:** the show name alone, paper-white `BOLD` 170 on black, centred, between the 911 call and the first card. The clock starts when it is left.
- **Panels:** `PANEL` fill, 2 px `LINE` border, 32 padding, corner radius 2 (reads as square).
- **Bars:** 10 px high (8 on the final screen), `LINE` background, `ACCENT` fill; the winner's fill and percentage turn `TEXT`.
- **Stage content:** a column of lines, 18 apart. An aside (vignette or picture) sits to the right, 32 from the text.
- **Pictures:** 2 to 4 per screen, right of the text, pinned up like notes on a board: each 380x285 with an 8 px paper-white border, loosely placed in a 2x2 area, tilted up to 6 degrees, free to overlap slightly. Placement is random each time. This is the one hand-placed layout in the show.
- **Video:** fills the stage at 16:9 under the screen's heading line; the text version is not shown while it plays.
- **Exhibit:** 560 px square vignette in a 2 px `LINE` frame, captioned `EXHIBIT <poll>-<letter>  ·  RECONSTRUCTION`.
- **Console:** same margins, panels, fonts and colours; panel gap 24; a 640x360 mirror of the audience screen. Header line reads `NOT VISIBLE TO THE AUDIENCE`.

## 5. Screen headings

| Screen | Heading |
|---|---|
| Vote open / closed | `DECISION n  ·  VOTING OPEN` / `VOTING CLOSED` |
| Consequence | `DECISION RECORDED`, `RESULT`, `OUTSTANDING ISSUE` |
| Inject | `SITUATION UPDATE  ·  <title>` (never "inject") |
| Clip | `CLIP n  ·  <title>` |
| Trial | `PRE-TRIAL REVIEW  ·  SIX MONTHS AFTER THE INCIDENT` |
| Final | `ASSESSMENT  ·  <outcome>` |
| Generated numbers | `SAMPLE DATA  ·  NO AUDIENCE VOTES RECORDED`, in amber |

Poll questions, option text and quoted dialogue stay as the client wrote them.

## 6. The 3D command centre (`test/room.gd`)

An operational command centre since Nov 17 (it was a conference room before).

- Built in code from `BoxMesh`, `QuadMesh`, `CapsuleMesh` and `SphereMesh`. All surfaces matte (roughness 1.0).
- **Light:** one `OmniLight3D` (`cfdcf2`, range 18) at the ceiling, plus flat ambient `7f95c8` at 0.45. Black background. No shadows.
- The room starts dark for the opening call. On `screens_on`, over 1.5 s: light to 1.0, light bars to 1.2, desk monitors to 0.3, side screens to 0.9.
- **Main screen:** the live dashboard on an 8.0 x 4.5 quad, shown as emission at 1.0 so room lighting never tints it.
- **Side screens:** two each side (3.4 x 1.9, turned in 14 degrees). Set dressing only, drawn by `test/wall.gd` from shapes with no readable text: network map, scrolling feed, activity bars, two clocks. Redrawn four times a second. Colours: background `070b13`, `LINE`, `BLUE`, `PAPER`, `AMBER`. Their material's emission colour must stay black, because the texture is added to it.
- **Desks:** two rows of five facing the wall, the back row on a 0.3 riser; two monitors and one seated operator each; two supervisors standing at the sides.
- **Light bars:** above and below the main screen and along each desk front. They show the worst current status; red on a situation update; changes over 1.0 s. There is no status board and no table.
- **Camera:** FOV 55. Two shots only.
  - `CLOSE` (0, 3.1, -2.3): the screen fills the frame. Used for the title screen and every decision, clip, inject, trial and final screen.
  - `WIDE` (0, 3.5, 1.6), a short pull-back so the screen stays large, looking at (0, 2.5, -7): the room shows the impact. Drifts side to side by 0.4 on a slow sine.
  - Moves ease exponentially (rate 1.6). No cuts.
- **Order:** the close shot holds through the consequence text, then pulls back for the impact.

## 7. Vignettes (`fx/vignette.gd`)

- One per poll option: a small looping pictogram of what the room prioritised.
- **View:** orthographic camera, size 7, at (8, 7, 8) looking at (0, 0.7, 0). Own 3D world. MSAA 2x. Square, 560 px on the consequence screen (420 by default).
- **Light:** one `DirectionalLight3D` at (-55, -20, 0) plus white ambient at 0.55. Nothing else.
- **Backdrop:** drafting grid (1-unit ruled lines), a round stage of radius 3.3 with a blue rim, and one slow pulse ring (4 s, fading out). Keep the action inside the stage.
- **Materials:** matte. Indicator lights, tags, links and floor markings are unshaded, so they read the same in any light.
- **Kit** (use these before making a new prop): `_person`, `_rack`, `_monitor`, `_video`, `_table`, `_doc`, `_plate`, `_border`, `_link`, `_glass`, `_box`.
- **Recurring symbols:** amber floor line = national border; floor line between two things = a connection; glass box lowered over something = held, restrained or set aside; small green block = seal or lock; amber slip = evidence tag.
- **People:** capsule (radius 0.24, height 1.0) and sphere head (radius 0.2), one colour. No faces or limbs.

## 8. Motion

| Where | Motion | Timing |
|---|---|---|
| Vignette moves | Sine, ease in-out, speed scale `SPEED` 0.6 | `_go` 1.2 s, `_tint` 0.35 s (before scaling) |
| Vignette `_pop` | Scale from nothing, back ease-out (the only overshoot in the show) | 0.35 s |
| Vignette loop | 0.6 s lead-in, the action, 2.4 s hold, then rebuild | |
| Result bars | Grow to their percentage together | 1.2 s |
| Blackout after the 911 call | Fades out | 1.5 s |
| 911 captions | One line at a time | 3.0 s each |
| Room light-up; status bar settle | | 1.5 s |
| Table strip colour | | 1.0 s |
| Clock fast-forward | | 1.5 s |

Interface tweens use Godot's default linear curve. There is no bounce, shake, flash or particle effect anywhere, apart from the status bar flash and the vignette pop and pulse ring listed above.

Autoplay holds (seconds): title 5, card 5, clip 6, vote 5, reveal 4, consequence 14, impact 5, inject 7, trial 9.

## 9. Technical limits that shape the look

- Compatibility renderer, integrated graphics, Windows and Linux. No effect that needs Forward+ (glow, volumetric fog, SDFGI).
- Everything visible is built in code; there are no textures, models or shaders in the project.
- Pictures (`.png`, `.jpg`) and video (Ogg Theora, `.ogv`) load from the `media` folder beside the executable. Every slot has a text version, shown when the file is missing.
- Everything shown is fictional: names, wallets, records, evidence.

## 10. Inconsistencies found while writing this

Recorded, not changed. Decide each when this guide is next revised.

1. **Result wording is green.** `RESULT` text uses the `good` style (`GREEN`), which sits against the rule that a result never reads as right or wrong.
2. **"Square corners" are radius 2** (`_flat()` in `ui/dashboard.gd`).
3. **The console uses green for "YOUR NEXT KEY"** (and still shows the seven statuses, which the audience screen no longer does), where green otherwise means a status level.
4. **Two sizes of person.** Room figures are radius 0.22 / height 1.1 / head 0.17; vignette figures are 0.24 / 1.0 / 0.2.
5. **Duplicated values.** `TEXT` = vignette `PAPER`; `PANEL` = vignette `BG`; `RED`, `AMBER`, `GREEN` are defined in both files. Room colours are mostly unnamed literals.
6. **Three blues** for similar jobs: `ACCENT` `7ea6e0`, vignette `BLUE` `4c7fd0`, room `CALM` `3a8cff`.
7. **Interface tweens are linear** while vignette tweens are sine ease in-out.
8. **Pulse ring versus "no pulsing".** The lighting decision says no pulsing; the vignette backdrop has one pulse ring (approved the same day, and it is not a light).

## Opening calls (Nov 20)

Four caller boxes, 2x2, centred over black, 40 px gaps and 40 px padding, name in bold sans 40, role in accent 20. The speaking caller is lit (accent border, full opacity); the others sit at 35 % opacity with a flat dashed line. The voice graph is 56 mirrored accent bars, low frequencies in the middle.

## Readability pass (Nov 20)

- `type_scale` 1.5 (was 1.3). Outcome lines (good, warn, bad) 34, the same as body text (were 30); section labels, alert and dim lines 28 (were 26).
- No clock on the wall. It still runs, and the console shows it.
- No blue subline under the part heading, and no label at the top of each box (the first `tag|` line is dropped).
- Pictures are smaller to give text room: the photo board is 640x520 (was 800x660), with prints at 300x225; vignettes are 460 px (were 560).
- 3D room: the wide shot is a metre closer (`WIDE` z 0.6), and the pull-back eases in more slowly than the push-in (rate 0.7 against 1.6).
- The fit check now reports screens the fit pass shrank. At these sizes 11 shrink by one or two steps (injects with several follow-up lines, two long cards), and none ends up smaller than the old 1.3 scale.

## Titles and section labels (Nov 20)

- Screen titles (`head|`) are in the bold sans (IBM Plex Sans Condensed SemiBold) at 44, with a 120 x 3 px accent rule under them.
- Section labels inside a screen (`tag|` after the first line: RESULT, OUTSTANDING ISSUE) are centred over the text column.

- Table-talk ring (Nov 20): fills the bottom-right corner of the wide shot, 390 px wide; the countdown digits are about 85 px tall.
