# Slido and the vote percentages

SuspiciousChestStudios · Operation Critical Care · written Nov 12, 2026

## Summary

- **The percentages in the current demo are not real.** The operator picks the winning option and the app generates the other numbers. They are placeholders.
- **At the show, the percentages come from vote counts the operator types in** from Slido. This was built on Nov 12; the generated numbers are gone from operator mode. Autoplay and the highlight video, which have no audience, show numbers marked "SAMPLE DATA".
- **Slido's official API cannot supply live results.** Its documentation states: "For now, the data is updated once per 24 hours, around 1 a.m. UTC." A vote cast during the show would not appear in the API until the next day. It is also restricted to large accounts. (Confirmed Nov 12.)
- **A direct, live connection to Slido is therefore not available through any supported route.** The choices are set out under "Options compared".
- **Recommendation:** the operator types the vote counts from Slido. The numbers on screen are then the real Slido numbers, about ten seconds after the poll closes.

## How the percentages worked before Nov 12 (now autoplay only)

1. The poll is shown on screen. The audience votes on their phones in Slido.
2. The operator presses a number key (1 to 5) for the winning option.
3. The app gives every option a random vote count and makes the chosen option the highest.
4. The app converts those counts to percentages and animates the bars.

Step 3 exists only so the demo has bars to show. No number on screen comes from Slido.

## How the percentages work at the show (typed counts, built)

1. The operator runs Slido on the console laptop and opens the poll.
2. Slido closes the poll after 30 to 45 seconds, as the client's script asks.
3. The operator reads the vote count for each option from Slido and types the counts into the console (for example `34 22 28 16`).
4. The app adds the counts, computes each percentage, marks the highest as the winner and animates the bars. The counts are kept for the first-and-last comparison on the final screen.

Notes:

- Slido can show multiple-choice results as vote counts and not percentages. This is a setting: Settings, Features, Live polls, Poll results.
- On a tie for first place, the console names the tied options and the operator presses the number of the one that carries.
- The wrong number of counts, or all zeros, is rejected with a message on the console. Backspace corrects.
- If Slido or the wifi fails, the moderator takes a show of hands and the operator types estimated counts or picks the winner. Nothing in the app depends on the network.
- The lawyer and police split works the same way, with a second row of counts, if Slido can report the two groups separately. That is still untested.

Typing four or five numbers takes about ten seconds. It is the only step between Slido and the screen.

## Reading Slido directly (the Slido Data API)

Slido publishes a Data API. What its documentation states:

| Item | Detail |
|---|---|
| Who can use it | Enterprise and Institutional accounts that have purchased at least 100 additional user seats, and users with Webex licences |
| Sign-up | `developer.slido.com`, signed in as an owner or admin of the Slido organization |
| Sign-in method | OAuth2. A "machine client" gets a client ID and secret, which are exchanged for an access token at `auth.slido.com` |
| Poll data | `POST /exports/polls`, `/exports/poll_options`, `/exports/poll_votes`, `/exports/poll_vote_values`, `/exports/events` |
| How data is returned | Each request starts an export job. The result is a CSV or JSONL file to download when the job finishes. |
| **Data freshness** | **"For now, the data is updated once per 24 hours, around 1 a.m. UTC."** |
| Limits | 300 requests per minute per account |
| Regions | Separate servers per region (`datapi-eu1.slido.com`, `datapi-us1.slido.com`) |

Slido support described it in March 2026 as a custom solution for Enterprise accounts with at least 100 additional seats, requiring technical work on the customer side.

What this means:

- **The API is a reporting tool, not a live feed.** Votes cast at 2:15 PM would first be readable at about 8 PM Toronto time that evening (1 a.m. UTC). It cannot drive the result bars during the show.
- It could be used after the event, to produce a report of every vote.
- The account restriction (Enterprise or Institutional with 100 or more additional seats, or Webex licences) would apply as well.

## Options compared

| Option | Real Slido numbers on screen | Works without internet | Effort | Risk on the day |
|---|---|---|---|---|
| A. Operator types the counts from Slido | Yes, about 10 seconds after the poll closes | Yes | About half a day | Low. A typing error is corrected on the console. |
| B. Slido Data API | No. Data arrives the next day. | No | Not applicable | Not usable for a live show. |
| C. Read Slido's live results page automatically (unofficial) | Yes, if it works | No | Unknown; two to four days to find out | High. Not supported by Slido, may breach its terms of use, and can break without notice. Needs option A as fallback. |
| D. Replace Slido with our own voting page, served by the show computer | Yes, instantly, and they are our own numbers | Needs the venue wifi to let phones reach the show computer | Three to five days | Medium to high. The client's script names Slido, and the venue network is unknown. |
| E. Replace Slido with a polling service that has a live API | Yes, if one qualifies | No | Unknown; needs research and an account | Medium. Changes the client's chosen tool 12 days before the show. |

## Recommendation

1. Build option A now. It removes the generated numbers and is the fallback for every other option.
2. Do not use the Data API for the live show (option B).
3. Consider C, D or E only if typing the counts is unacceptable. Each one adds risk in front of the audience and needs option A behind it.

## Information needed

1. Who owns the Slido account for the event, and on what plan?
2. Does that organization have Webex licences?
3. Will the show computer have reliable internet at the venue?
4. Decided Nov 12: option A, typed counts. Built.

## Sources

- Slido Data API documentation: https://datapi-eu1.slido.com/
- Slido Community, "Assistance Required: Accessing Slido Reports Data via API" (Slido staff reply, Mar 10, 2026): https://community.slido.com/community-q-a-7/assistance-required-accessing-slido-reports-data-via-api-7749
- Slido Community, "Display multiple choice results in number of votes": https://community.slido.com/poll-display-settings-221/display-multiple-choice-results-in-number-of-votes-509
- Slido Community, "Export your poll results and Q&A questions": https://community.slido.com/analytics-data-exports-230/export-your-poll-results-and-q-a-questions-532
