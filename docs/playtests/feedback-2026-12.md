# Player feedback, December 2026: too simple for too long

Owner: game-designer. A record of what Bart passed on from players on 2 December 2026, what the
lead measured on generator version 7 (build/lead/FINDINGS.md, 3 December 2026), and the fix
list. The plan is GDD 6.9; the reasoning and my own numbers are docs/reviews/fun-4.md.

## What Bart said (2 December 2026)

"Users complain the game is too simple for far too long. The first few screens are fine, they
teach how to play, but it's not much of a logic puzzle after that. For many of the puzzles
random tapping wins more often than not. We need to make this better so the difficulty is
logical and escalates. People enjoy puzzle games because it feels like an accomplishment to
solve them. Do your best to impress me with what you can do."

## What the numbers say (version 7, levels 9 to 140)

Four test players of rising skill, 100 games each per level (GDD 6.9.1 has their exact rules):
random taps anything; careless matches when it can, else sends a random screw to the tray; one
ahead picks the tray tap that frees the most matches; the digger finds the shortest run of tray
taps to a match.

| Levels | random wins | careless wins | one ahead wins | digger wins |
|-|-|-|-|-|
| 9 to 15 | 96 to 100% on every level | 100% | 100% | 100% |
| 16 to 20 | 28 to 100% | 34 to 100% | 100% | 100% |
| 21 to 49 | 0 to 100%, no pattern (11 of 29 levels above 50%) | the same | 100% on 22 of 29 levels | 100% on 26 of 29 |
| 50 to 99 | 0 to 24% | 0 to 30% | 100% on 23 of 50 levels, 0 on 6 | mixed |
| 100 to 140 | about 0 | about 0 | 0 to 29% mostly | 0 or 100%, no pattern |

The players are right, and so is Bart's "random tapping wins": random play wins nearly every
level up to 15 and over half of 21 to 49. Two more things the table shows:

- **Nothing asks for thought until level 16,** and looking one tap ahead wins most levels up to
  49 and half of 50 to 99.
- **Difficulty jumps around inside every range.** It is not escalating; it is noise. The rules
  that judge a level (G1 to G10) count tray uses and test one fixed novice, but none of them
  measures what a player has to notice. And today's colorings make "anyone wins" levels about
  80 percent of the time.

## Ranked fix list

1. **Judge every level by the skill it takes to win (the skill ladder, G11).** Each tier is a
   rung with win share bands for the test players, so a level is only shown at a tier when the
   right kind of thinking is what wins it. Owner: level-engine-dev (generator version 8), numbers
   in data/tuning.json (game-designer, session 2). GDD 6.9.
2. **Color levels so such moments exist (the waves coloring).** The generator colors a level
   along one of its own solutions and plants moments where nothing fits and only the right
   screws dug out will do, spread through the level so the ending is tight too. Solvable by
   construction, then proved by the solver. Owner: level-engine-dev. GDD 6.9.3.
3. **A ramp by level that climbs and breathes:** a new habit every few levels to 25, then a
   sawtooth, stopping at level 100 (GDD 6.3 and 6.9.4, with fun-4's gentler steady state from
   100 and the Daily one tier lower).
4. **Teach each new habit once,** with one short line on the level where it is first needed
   (fun-4 has the ideas and levels; ux-designer writes the words).
5. **Keep losses fair:** show the rest of the box queue as small dots, so planning the tray
   never depends on boxes the player cannot see (a decision for Bart, fun-4 point 3).
6. **Keep stars and helpers in balance:** a little more par time per screw and tray par slack
   +1 after level 100 (fun-4 point 5). Prices and gifts stay.

## Status

Proposed by the lead on 3 December 2026, reviewed in docs/reviews/fun-4.md, and built the same
night as generator version 8 with all six of my number changes (GDD 6.9): items 1 to 3 and 6 are
in the build, and the hints table (GDD 6.9.10) lets levels 9 to 3000 be made in the time of one
attempt. Item 4 waits for UX's words; item 5 waits for Bart. Tight endings (a check that the last
wave still bites, fun-4 point 2) is parked in docs/LATER.md. Everything waits for Bart's
approval.
