# Playtest Gate 3: the skill ladder

Owner: game-designer. For Bart, on his own phone, with the Phase 8 build (branch
`difficulty-ladder`, generator version 8 with the rebuild of 3 December). Answers are blank for
you to fill in.

The one question for this gate: **from level 9 on, does each level ask you to think, and does
the thinking climb in a way that feels fair?**

## What this build is

- Levels from 9 are judged by four test players (GDD 6.9). Each tier is a rung: what you must
  notice to win it. Random tapping should win about half of 9 to 11, under half from 12, and
  under a quarter of any level from 21.
- A new coloring plants moments where nothing fits and only the right screws, dug out, will do.
- Since your "continue", two fixes from my review are built: every level from 21 to 34 forgives
  at least one wrong move, and a level near the edge of its rung is checked with more games before
  it is kept. To make room, the crane board is out of the game for now.
- Seven short habit lines, each shown once, on the first level of its tier: 9, 11, 21, 25, 35, 50
  and 75 (12 keeps the tray shrink line). A line stays at least 3.5 seconds, has no outline, and
  never shows on a replay, a Retry, the Daily or Relaxed.
- There is no way to jump to a level. A level you have unlocked (cleared, or the next one) can be
  replayed from the level screen (the progress map).

## What to play (about 30 minutes)

Do it in this order, because step 3 clears your progress.

1. **On your current save, replays, about 15 minutes.** From the level screen, as far as your save
   reaches: 20, 21 and 22; 25; 30, 31 and 35; 50; 75. Replays show no habit line. The first new
   level you start on this save may show one line, the highest one up to its tier, and none of
   the lines below it.
2. **One Daily and one Relaxed level** (any choice of easy, medium or hard), about 5 minutes.
3. **A fresh save, about 10 minutes.** Settings, progress reset (it clears progress on this
   device). Play levels 1 to 8 quickly, then 9 to 12 at your own pace. You should see the level 9
   line, the level 11 line and the shrink line at 12.

Jot a level number next to anything worth mentioning.

## What to watch for, by stretch

Answer each in a word or a number.

| Stretch | What it asks of you | Questions | Answers |
|-|-|-|-|
| 9 to 10 | match; a careless tray tap can now lose | Did a careless tap cost a level? Tries on 10? Did the line help? Long enough on screen? | |
| 11 | nothing fits: free a match | Did you look under a plank before using the tray? Tries? Did the line help? Long enough? | |
| 12 | the same, one slot fewer | Did the tray feel tight? Tries? | |
| 20 to 22 | 21: 3 slots, a match two screws deep | Tries on 21? Did you count the screws on top before digging? Did a loss feel unfair? | |
| 25 | take the dig that uses the tray least | Tries? Did you lose? Did a loss feel unfair? | |
| 30 to 35 | 31 is a breather; 35: the shortest dig is not always right | Did 31 feel like a rest? Tries on 35? Did a loss feel unfair? | |
| 50 | what waits in the tray matters | Tries? Did you lose? Did a loss feel unfair? | |
| 75 | no wrong move to spare; sometimes a match should wait | Tries? Did you lose? Did a loss feel unfair? | |
| Daily | tier 5, 3 slots | Tries? Could a player fresh from the tutorial win it with a retry? | |
| Relaxed | 5 slots, can't be lost | Did it feel calm? Any moment of real thought? | |

## The seven questions

1. **Where did you smile?**

2. **Where were you bored?**

3. **Where were you confused?**

4. **Did any loss feel unfair?**

5. **Did anything feel slow?**

6. **What did you want to do next?**

7. **Would you play again tomorrow?**

Anything else (optional):

## Your decisions

Nothing below changes until you choose. Any change means a rebuild of the level table. The
first three rows are already built: confirm them or reverse them. "Go back" means dropping the
one commit that built them, which returns the earlier build.

| Decision | This build does | Options | I suggest | Your choice |
|-|-|-|-|-|
| Wrong moves forgiven on 21 to 40 (your 22 October line says 2) | at least 1 on every level 21 to 34, nearly always exactly 1; the earlier build had some levels at 0 | keep / go back to the earlier build / other | keep: 2 would need the easier rung's digs | keep ("Yes") |
| Band edges (a few levels easier or harder than their rung) | a second look with more games for the careless and one ahead players, not the digger | keep / add the digger look (three more boards leave the late levels) / go back | keep | keep ("Yes") |
| Crane | in no mode now (it could not fit tier 5 with the second look) | accept / go back to the earlier build until crane has more covering | accept, and cover crane later | accept ("Yes") |
| Schedule from level 100 | tiers 7, 8, 8, 9, 10 | keep / 8, 8, 9, 9, 10 / 8, 9, 9, 10, 10 | keep: it has a breather | keep (no remark, the default stands) |
| Queue dots (the rest of the box queue as small dots) | no dots | yes / no | yes, not a blocker | yes ("yes") |
| The on-ramp (random tapping wins about half of 9 to 11) | an easy start | keep / start the wall at level 9 | keep | keep (no remark, the default stands) |
| Habit lines | at least 3.5 seconds, no outline | keep / change (say what) | keep, unless your answers above say otherwise | keep (no remark, the default stands) |

## Where the numbers are

- Wrong moves: GDD 6.9.4 (earlier build 0.9 on 21 to 30 and 0.8 on 31 to 40, some at 0; this
  build none at 0) and 6.9.5 (G10c); fun-4 sessions 5 and 6; qa-7 F3.
- Band edges: GDD 6.9.1 (the second look), 6.9.11 and 12 item 22d (widened fit 87 to 90 of 91;
  levels 70 and 110 back to 0 percent one ahead); fun-4 sessions 5 and 6; qa-7 F1 and F5.
- Crane: GDD 6.9.6 and 6.9.11 (0 of 300 attempts on tier 5 with the second look); fun-4
  session 6.
- From level 100: GDD 6.9.4 (wrong moves per level for each cycle); fun-4 points 1 and 9.
- Queue dots: fun-4 point 3 (the levels are fair without them).
- On-ramp: GDD 6.9.2 and 12 item 22g; qa-7 section 4 (random wins 56 percent on 9 to 11).
- Habit lines: GDD 6.9.8; UX 3.2.2a (the words and the timing); fun-4 point 7.

## Bart's answers (5 December 2026)

Bart played the build on his phone. His words: "Love the new game! This is great." On keeping
the second pass (one forgiven wrong move on 21 to 34, the second look, crane out): "Yes". On the
queue dots: "yes". On anything from his play that felt off: "nope, played great". He was told
that with no remarks the form's other defaults stand, so the schedule from level 100, the on-ramp
and the habit lines stay as built. He did not fill in the stretch table or the seven questions,
so they are left blank here.

## What happens next

Nothing to fix: no answer asks for a change, so there is no gate-3-fixes.md. The one new piece
of work is the queue dots Bart approved (GDD R4 and section 12 item 13f; UX gives the look).
