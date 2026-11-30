# Assets wanted

SuspiciousChestStudios · Nov 17, 2026 · matches the framework version of `story.json`

Everything below goes in the `media` folder under the exact file name given. The show already looks for each file and skips any that are missing, so they can arrive one at a time with no code change. Stock photographs fill the picture slots until then.

Rules for all of it: invented company and suspect names, no real logos or brands, no real phone numbers or addresses. Police services and partners (OPP, RCMP, MAG, Dutch National Police, FBI, Eurojust) may be named.

## Audio

Format: `.ogg` preferred; `.wav` and `.mp3` also play. Normal speaking level.

| File | What it is | Length | Plays |
|---|---|---|---|
| `call-1.ogg` to `call-4.ogg` (in place, Nov 21: ElevenLabs, from `audio-src/CallN.mp3`) | Four 911 calls (Nov 20; scripts and voice direction in `docs/call-scripts.md`, each starts on "911, what's your emergency?"), played back to back over black before the title, in poll 1's option order: 1 new hire (cloned help-desk voice), 2 business owner (deepfake CFO call), 3 elderly bookkeeper (AI-written invoice email), 4 mother at the town office (fake online friend). Scripts are the call captions in `story.json`. Each call moves on when its file ends. | 10 to 20 s each | Opening, over black |
| `ring.ogg` (in place) | Two North American rings (8.6 s), played before call 1. Trimmed from "US ringback tone.ogg" by Edokter, Wikimedia Commons, **CC0** (no attribution required). | 8.6 s | Before each call |
| `ring-short.ogg` (in place) | One ring (2.5 s), cut from `ring.ogg`; played before calls 2 to 4 to keep the opening moving. | 2.5 s | Before calls 2 to 4 |
| `hangup.wav` (in place, generated) | A handset put down: click and clunk (0.9 s), after every call. Synthesised by `tools/make_audio.py`, so there is no licence. | 0.9 s | After each call |
| `voice-a.ogg` | A real person as an IT help desk technician: "Hi, it's IT. We're seeing a problem with your account…" | 6 to 10 s | "Clip A" |
| `voice-b.ogg` | The same lines in a cloned or generated voice. The answer screen says A is real; tell me if you swap them. | 6 to 10 s | "Clip B" |
| `vote.wav` (in place, generated) | Low bed for table talk: a clock, a pulse | 90 s (matches the table-talk timer) | Every vote, until the result |
| `result.wav` (in place, generated) | Short sting | 2 to 3 s | Every result screen |
| `alert.wav` (in place, generated) | Alert tone | 2 to 3 s | "Simulation start" and "The company says no" |
| `takedown.ogg` (in place: CC0 Freesound clip, not yet listened to) | Radio chatter, doors, "police, search warrant" | 10 to 15 s | Charge-approval screen (not needed if `takedown.ogv` has sound) |
| `ending-full.wav` (in place, generated) | Calm, resolved sting | 5 s | "Six arrested. Six charged." |
| `ending-partial.wav` (in place, generated) | Flat, unresolved sting | 5 s | "Six arrested. Two charged." |

Once the call files exist, send me the time each caller's second sentence starts and I will set the captions to match (the times in `story.json` are estimates). `opening.ogg` is no longer needed: the takedown is now a background card after the title.

## Images

Format: `.png` or `.jpg`, landscape, at least 1200 px wide. Each is pinned on the board as a 4:3 print, so keep the subject near the centre. A screen shows the first four files it finds, so a custom image pushes out a stock photo.

| File | What it shows | Screen |
|---|---|---|
| `seizure-banner.png` | "THIS SERVICE HAS BEEN SEIZED" notice for ASHFALL | Briefing 1 |
| `partner-package.png` | Cover page of the file from the Dutch and the FBI | Briefing 1 |
| `victim-list.png` | A list of Canadian victim organisations by type, names blacked out | Briefing 2 |
| `voice-call.png` | A phone showing an incoming call from "IT Help Desk" | Part 1 |
| `deepfake-call.png` | A video-meeting window with the "CFO" | Part 1 |
| `phish-email.png` | An email with a fake invoice attached | Part 1 |
| `persona-profile.png` | A social media profile of a made-up person (generated face only) | Part 1 |
| `ashfall-store.png` | The ASHFALL subscription page: price per month, support, updates | Part 2 |
| `market-listing.png` | A dark web market or forum listing for stolen logins | Part 2 |
| `firewall-log.png` | Firewall log lines with one IP address highlighted (use a documentation range such as 203.0.113.x) | Part 3 |
| `company-letter.png` | Letter from the company's counsel: "not subject to Canadian jurisdiction" | Part 4 |
| `lockscreen.png` | A phone lock screen: "8 attempts remaining" | Part 5 |
| `wallets.jpg` | Hardware wallets in a closet or in evidence bags | Part 6 |
| `blockchain.png` | A wallet balance page showing many small incoming payments | Part 6 |

Any stock photograph can also be replaced: save the new picture under the stock file's name (list in `media/CREDITS.md`).

## Video clips

Format: Ogg Theora `.ogv`, 1920x1080 or 1280x720, sound optional. A clip takes over the whole screen under the heading, so that screen's text is not shown while it plays.

| File | What it is | Length | Screen |
|---|---|---|---|
| `deepfake-call.ogv` | A few seconds of a deepfake video call: the "CFO" asking finance for a transfer | 10 to 15 s | Part 1 |
| `takedown.ogv` | Doors, arrests, exhibits coming out | 10 to 20 s | Charge approval |

Video playback has never been tested on this project because no `.ogv` file has existed yet. Send one early.

## Already in place

- 44 stock photographs (Pixabay licence, `media/CREDITS.md`).
- All animations: 48 in `fx/vignette.gd`, including one set piece per part.
- The command centre and its side screens are built from shapes; they need no files.
