# WoodLogic game design document

Owner: game-designer. Status: Approved by Bart at Hard Stop 1, 19 October 2026. Phase 2 updates:
the library of 40 blueprints (section 10), the tutorial files (section 8), data/tuning.json
(section 9.4), rule B13 (section 9.2), and wider layer ranges and new covering targets for the
tiers (section 6.1). Approved by Bart at Hard Stop 2, 19 October 2026 (section 0). Phase 3
updates: the cover rule G8 and the soft step G9 (section 6.4), and covering added to eight
blueprints plus three new ones, 43 in all (section 10). Bart's decisions of 21 October 2026
(section 0) and Phase 4 updates: R35a and R36a (section 2.10), skyline and bookshelf retuned
(section 10.2). Gate 2 and the Phase 5 tuning proposal, round 1 (sections 0 and 6.8). The
Phase 8 proposal, the skill ladder, waiting for Bart (sections 0 and 6.9). Each change says why.

Board sizes come from docs/UX.md (section 3.2.1). The layout counts are the brief's defaults
and are unchanged. The data formats in section 9 are the ones docs/ARCHITECTURE.md section 3
points to.

## 0. One-page summary

**Core loop.** You see a wooden picture (a house, a boat, a windmill, or an abstract pattern)
made of planks in up to five layers, held to a back board by colored screws. You tap a free
screw. It spins out and flies to an open box of its color, or to the tray if no box of its
color has room. Three screws close a box and the next box slides in, pulling any matching
screws out of the tray. A plank on one screw swings to hang straight below it, and with no
screws it falls away. Clear every screw to win. If the tray is full and no free screw fits an
open box, you are out of room. Retry is free and gives the same level.

**Key numbers** (the brief's defaults, except the tray from level 12, Bart, Phase 5).

| Thing | Value | Why, in one line |
|-|-|-|
| Open boxes / slots per box / previewed boxes | 2 / 3 / 2 | the brief's defaults; enough room for planning, tight enough to matter; UX's layout fits them exactly |
| Tray slots | 5 in the tutorial and levels 9 to 11, 4 in 12 to 20, 3 from 21 (Relaxed always 5) | Bart's wrong move schedule, Phase 5 (section 6.8) |
| Board | 344 x 360 design units, same on every phone | level N must be identical for everyone (UX 3.2.1) |
| Screw head / touch target | 28 units across / 48 unit circle | UX numbers; every pair of screws is at least 48 apart, so targets never overlap in any state |
| Screws per level | 9 to 36 | at most 7 screws fit across the board; 36 keeps a hard level readable |
| Colors per level | 2 to 8 | |
| Layers | 1 to 5 | |
| Tutorial levels | 8 | one idea each, the brief's list |
| Difficulty stops climbing | level 100 | Bart's schedule: from 100 on, no wrong move; the tiers cycle 9, 9, 9, 10, 10 (Phase 8: 7, 8, 8, 9, 10, section 6.9) |

**Stars.** Cleared (always), Fast (within par time: 10 seconds plus 3.5 to 5.0 seconds per
screw by difficulty from Phase 8; 3.0 to 4.5 before), Clean (tray used no more than tray par, no
helpers). Tray par is the solver's fewest tray uses plus slack: +2 on levels 9 to 30, +1 from 31
on and on the daily (until Phase 8, 0 after level 100).

**Helpers and economy.** Undo 3 stars, Extra slot 5, Screwdriver 8 (Bart, Phase 5). Two free of
each when it first appears (Undo on level 8, Extra slot on 15, Screwdriver on 25), and a gift
of 2 Undos and 1 Extra slot on reaching levels 50 and 100. A player who plays
reasonably well earns about 19 to 25 stars per ten levels, which buys a helper every 2 to 3
levels. A careless player earns about 15, a helper every 3 to 4 levels.

**Difficulty.** Ten tiers, from 9 screws in 2 or 3 colors on 1 or 2 layers up to 36 screws in
8 colors on 4 or 5 layers. Each level's tier is a base for its level range plus a five step
sawtooth: breather, three climbing steps, then a hard level on every fifth level (10, 15, 20,
...). From Phase 5 the tiers follow Bart's wrong move schedule: one tier after another from
level 9 to 20, then tiers 5 and 6 to level 49, 7 and 8 to 99, and 9 and 10 from 100 (section
6.8). The daily is tier 6 for everyone (tier 5 from Phase 8). Relaxed offers easy (tiers 1 to 3), medium (4 to 6) and
hard (7 and 8), always with 5 tray slots. Phase 8 (section 6.9, waiting for Bart) judges each tier by
the skill it takes to win, measured by four test players.

**Themes.** Unlocked by playing, never by stars: walnut at level 10, brass screws at 25, maple
at 50, cherry at 100, ebony at 150, copper screws at a 3 day daily streak, black screws at 7.

**Decided by Bart at Hard Stop 1.** The look is the Workshop direction.

1. Undo costs the Clean star: Clean means no helpers of any kind (S3, R32).
2. Daily and Relaxed open once level 8 is cleared (section 7).
3. Out of room offers the helpers the player owns (Undo, Extra slot, and Screwdriver), never a
   purchase (R37).
4. A helper the player has none of offers "Get and use" for stars, only when the player taps
   it (section 5).
5. The queue beyond the two previewed boxes stays hidden, and tray par uses the full queue.
   Revisit at Gate 1. **Changed by Bart on 5 December 2026:** the rest of the queue is shown as
   small marks in their box colors (R4). Seeing it does not make a level easier for a test
   player (fun-4 point 3: a digger that sees the whole queue won 0.62, 0.53 and 0.05 of its games
   against the digger's 0.63, 0.47 and 0.08 on three rungs); it replaces memory by logic.
6. Difficulty stops climbing at level 151. Tune at Gate 2.
7. Every pair of screws is at least 48 units apart, center to center, in every state including
   rest poses (B5).
8. The timer starts at the first action, including a helper (S6).
9. Relaxed shows only the free Undo; Extra slot and Screwdriver are hidden (R33).
10. The small speed and clean markers beside the timer stay. Check at Gate 1 that they do not
    feel like pressure (S9). (The Gate 1 build shows no timer or stars, so this check moves to
    Gate 2.)
11. Pause covers the board (S6).
12. Quitting mid level brings the player back to the same level, restarted from the beginning
    (R36). A brand new player skips the title and opens into level 1.
13. Prices 4, 6 and 8 stars, as proposed.

**Decided by Bart at Hard Stop 2** (19 October 2026, approving all the recommendations).

1. The wider layer ranges per tier stay (section 6.1).
2. Covered at start is reported per level, not required (section 6.1).
3. The tutorial plank moves in levels 3, 5 and 6 stay (section 8).
4. The rename to Falling blocks (`falling-blocks`) stands.
5. The cover rule: a tier that needs k tray uses only takes blueprints with at least 2k + 1
   screws covered at the start (G8, section 6.4).
6. The softer step into Hard on tiers 7 to 10 (G9, section 6.4.1): the novice survives at
   least ceil(screws / 3) taps, and the fewest tray use solution does not put all its tray uses
   in the first third. After measuring I propose a change, waiting for Bart: require the
   survival part on tiers 7 and 8 only, and report (not require) the tray use position, because
   as approved 73 to 98 percent of hard levels would fall back to stored ones (6.4.1). Bart
   approved that change on 21 October 2026.
7. More variety: covering for eight blueprints and three new round ones, so every tier from 7 to
   10 has at least 8 boards (section 10.1).

**Decided by Bart on 21 October 2026** (after playing Phase 3 on his phone; Gate 1 passed).

1. G9 as proposed: G9a (the novice survives at least ceil(screws / 3) taps) required on tiers 7
   and 8 and reported on 9 and 10; G9b (the last tray use's position) reported only (6.4.1).
2. V1 instead of a blueprint rule B14: hanging planks are drawn clipped to the board panel and
   under the bars (9.2).
3. Skyline and bookshelf are retuned rather than kept off tiers 7 and 8 (10.2).
4. The Buy me a coffee button appears in more places: the title, the top bar of a level from
   level 4, Pause, Settings, Info, the progress map and Stats, and About keeps its Supporting
   block (UX 1.7). It never interrupts play: tapping it during a level pauses the level first
   (R36a, S6).
5. Settings opens from Pause in one tap and returns to the same paused level (R36a).
6. One nav dock on every menu screen; moving between menus keeps a paused level (R36a).
7. The progress map replaces the plain levels list (R35a): cleared levels can be replayed, the
   next level can be played, and a few locked levels beyond it are shown but can't be played.
8. Info is "How to play": the rules in a few lines, the helpers and the stars (UX 3.14). Its
   numbers come from this document.

**Playtest Gate 2** (Bart, on his phone, Phase 4 build, generator version 5, 22 October 2026;
the record is docs/playtests/gate-2.md). Everything is approved except difficulty: "Looks good,
love it everything works. Speed is good. Music and sound are good, keep them. Coffee buttons work
great. Folded and unfolded work great." On difficulty: "Levels are far, far too easy. I'm on
level 40 and even when I intentionally pull the wrong screws more than once I can recover and
solve the puzzle. By that level 2 wrong moves and you should need to start over; there's almost
no thought needed to solve this; you see what's hidden and the planning to solve is trivial. At
most I've had to think 1 move ahead; and I can make repeated errors and still end up with a
solve. It needs to get tougher, not a lot but a little."

**Bart's difficulty schedule** (22 October 2026, replacing the options A and B put to him):
"At level 10 to 20 we ramp up level by level the screw placement so the player learns they have
to think about which screw to remove, the puzzles need to show them that they can make up to 5
wrong moves at the most levels 9-15 and 15-20 they can make at most 3 wrong moves, above that
they can make only 2 wrong moves, at level 50 and above it's only 1 wrong move, at level 100 and
above it's only 0 wrong moves."

**Decided by Bart on 22 October 2026** (after the feasibility numbers for a higher peak alone).

1. Route B, "Tray now, then try": a smaller tray by level range (5, 4, then 3 slots) with low
   least peaks, G10, and a re-deal of the tiers to his ranges (section 6.8). This replaces
   decision 6 of Hard Stop 1: difficulty stops climbing at level 100, not 151. A wave coloring
   is the next experiment, only if he still finds the endings too easy.
2. Helpers "cheaper, with gifts": Undo 3 stars, Extra slot 5, Screwdriver 8, and 2 Undos and 1
   Extra slot as a gift on reaching level 50 and again at level 100 (section 5).
3. "One short line" the first time the tray shrinks, shown once; UX writes it (section 6.8).

**Gate 2 approved** (Bart, 22 October 2026, after playing the smaller tray build, commit
53011c0): "approved". His phone checks were "All fine": progress kept over the update, Back,
switching apps, folding, smoothness and the gift. Left open for later: the late-level softness
(a level is tight in its opening and forgives more in its second half, section 6.8); the wave
coloring experiment for it is parked in docs/LATER.md.

**Players: too simple for too long** (Bart, 2 December 2026; the record is
docs/playtests/feedback-2026-12.md): "Users complain the game is too simple for far too long.
The first few screens are fine, they teach how to play, but it's not much of a logic puzzle after
that. For many of the puzzles random tapping wins more often than not. We need to make this
better so the difficulty is logical and escalates." Measured on version 7: random tapping wins
nearly every level to 15 and over half of 21 to 49, and difficulty jumps around inside each
range.

**Phase 8 proposal, waiting for Bart** (the lead, 3 December 2026; section 6.9): the skill
ladder. Each tier becomes a rung, the thing a player must be able to do to win it, checked by
four test players with win share bands (G11). A new coloring, waves, plants moments where nothing
fits and only the right screws dug out will do, planned through the level (as built, many levels
are decided in their opening, 6.9.3). Tray sizes 5, 4 and 3 stay; the wrong moves forgiven come
out below 6.9.4's upper limits (about 1 on levels 21 to 40). After my review (docs/reviews/fun-4.md) the lead took all six number changes I asked for:
floors on the digger bands of tiers 8 and 9, the cycle 7, 8, 8, 9, 10 from level 100, the Daily
at tier 5, par time 0.5 s a screw longer, and tray par slack +1 from level 31 on with no 0 step.
Generator version 8 is built on those numbers (data/tuning.json), with a hints table that lets
every level up to 3000 be made in the time of one attempt (6.9.10). The whole of Phase 8 waits
for Bart's approval; sections 6.1, 6.3 and 9.4 keep the version 7 values marked "until Phase 8".

## 1. Board, units and geometry

### 1.1 Units and the grid

- All lengths are design units (du). On phones one du is at least one dp.
- **The board core** is 344 du wide and 360 du tall (UX 3.2.1). Levels use only the core.
  Extra back board on tall phones is for falling planks and drawing only.
- **The board grid.** Blueprints use integer coordinates on a grid of **4 du per grid unit**.
  The core is **86 x 90 grid units**. The origin is the core's top left corner, x grows to the
  right and y grows down.
- **Screw centers** sit in x 6 to 80 and y 6 to 84 (24 du in from each edge, inside UX's inset
  rectangle of 22 du).
- **Screw head** radius 3.5 units (14 du, so 28 du across). **Touch target** a circle of radius
  6 units (24 du).

### 1.2 Planks

Each plank has a **layer** (0 is the front, 4 the back), a **shape**, and one or more
**holes**. Each hole holds exactly one screw, and that screw holds only that plank. Shapes:

| Shape | Fields | Outline |
|-|-|-|
| bar | `path` (2 or more points), `width` (at least 10) | every point within width/2 of the polyline; a straight bar has round ends, a 3 point path makes an L |
| poly | `points` (3 or more, either winding, no self crossing) | the polygon; plates, triangles, trapezoids |
| disc | `center`, `radius` | the circle |
| ring | `center`, `radius`, `inner` (band at least 10) | the band between the two circles; whatever is inside the inner circle is not covered |

- **Signed distance** d(p, plank) is the distance from point p to the plank's outline,
  negative inside the plank.
- **Centroid** is the area centroid of the outline with uniform density. Holes are ignored.
- The logic may turn arcs into polygons, with an outline error under 0.05 units. The renderer
  draws the same outline the logic uses; bevels and edges are drawn inside it.

### 1.3 How many screws fit (the arithmetic)

- Screw centers span 74 units across (x 6 to 80) and 78 down (y 6 to 84), that is 296 by 312
  du.
- At the 48 du spacing (12 units): across, 6 gaps of 12 make 72 of the 74 units, so **7 screws
  fit across** (7 targets of 48 du take 336 du of the 344 du core). Down, y 6 to 78 gives
  **7 rows** (an 8th row would need y 90). A square lattice holds **49 screws**; a staggered one
  about 52.
- Caps: **36 screws per level** (73 percent of the lattice, so planks keep room to overlap and
  read as shapes) and **at most 24 free at the start** (UX's readability estimate).
- A 28 du head on 48 du spacing leaves at least 20 du of wood or board between any two heads.

## 2. The rules, as the logic model runs them

Each rule has an id so a unit test can name it.

### 2.1 State

- **R1.** A level is: planks (shape, layer, holes), each screw's color, the box queue (an
  ordered list of colors, one entry per box), the tray size (its tier's `tray`: 5, 4 or 3 slots;
  5 for the tutorial and in Relaxed, section 6.8), and par numbers.
- **R2.** The state is: which screws are on the board; for each plank whether it is fixed (two
  or more screws), hanging (one screw, with its rest pose) or fallen (none); the two open box
  positions (left 0, right 1), each empty or holding a box (color and screws in it, 0 to 3);
  the index of the next box in the queue; the tray slots (each empty or one screw); the tray
  use count; the helpers used this attempt; whether Extra slot was used this attempt.
- **R3.** Each color's screw count is three times its number of boxes in the queue. So the
  total number of screws is three times the number of boxes.

### 2.2 Level start

- **R4.** Box position 0 gets queue entry 0 and position 1 gets entry 1. If the queue has only
  one box, position 1 stays empty. The preview shows entries 2 and 3 (or fewer).
  **The rest of the queue** (Bart, 5 December 2026): every box still in the queue after the two
  previewed boxes is shown, in queue order, as a small mark in its box color. This is display
  only. It shows in every mode and on every level (tutorial, numbered, Daily, Relaxed), follows
  the play state at all times (a box closing, a cascade, Undo, Retry), and changes no rule, no
  par and no generator number. An empty rest shows nothing. docs/UX.md gives the look.
- **R5.** The tray is empty, the tray use count is 0, all planks are fixed or hanging at their
  authored pose. (Blueprints only put a one screw plank where it already hangs at rest, rule
  B9, so nothing moves at the start.)
- **R6.** At the start at least one free screw fits an open box (generator rule G5), so the
  first tap never has to go to the tray.

### 2.3 Covered and free

- **R7.** A screw on plank P is **covered** when some plank Q still on the board, in a layer
  strictly in front of P's (a smaller number), has d(screw center, Q's current outline) below
  3.5 units, the head radius. Otherwise it is **free**.
- **R8.** Planks in the same layer never cover each other, even when a swing makes them
  overlap. Planks never collide.
- **R9.** Covering is recomputed after every change to the board, at the moment of the tap.
- **R10.** While any screw is on the board, at least one is free. (The frontmost plank still on
  the board has no plank in front of it.)

### 2.4 A tap

- **R11.** Only a free screw can be tapped. A tap on a covered screw changes nothing in the
  state (the view wiggles the frontmost covering plank).
- **R12. Destination.** For a screw of color c: among the open boxes of color c with fewer than
  3 screws, the one holding the most screws; on a tie, the left one. If there is none, the
  leftmost empty tray slot. If there is none of either, the tap is **refused** (R25).
- **R13. Order of resolution.** One tap resolves completely, in this order, before the next
  tap is looked at:
  1. Pick the destination (R12). If refused, stop; nothing changes.
  2. Take the screw off the board. Update its plank (R14 to R17).
  3. Recompute covering (R9).
  4. Put the screw in its destination. If it went to the tray, add 1 to the tray use count.
  5. If a box now holds 3 screws, close it and run the queue (R18 to R21).
  6. Check for a win (R22), then for a loss (R23).
- **R14.** Taps are resolved in the order they arrive, each against the state left by the one
  before. Animations never delay or reorder the logic.

### 2.5 Planks swing and fall

- **R15. Fixed.** A plank with two or more screws does not move.
- **R16. Swing.** When a plank goes down to one screw, it turns about that screw's center (the
  pivot) to its **rest pose**: the pose in which its centroid lies straight below the pivot.
  The turn is applied to the plank's authored outline. Let r be the distance from pivot to
  centroid. If r is under 0.5 units, the plank does not turn. Angles are measured in degrees,
  positive turning clockwise on screen (from +x toward +y). The logic only knows the final
  pose; the view animates a damped swing toward it.
- **R17. Fall.** When a plank loses its last screw it leaves the board at once. It covers
  nothing from then on.
- A plank swings at most once per attempt (fixed, then hanging, then fallen), except that Undo
  can put it back.
- For determinism, the engine rounds every turned vertex to a fixed precision (suggested 1/1024
  of a unit), and blueprints keep every screw at least 0.25 units away from the covering
  threshold in every possible rest pose (rule B11), so no phone can disagree.

### 2.6 Boxes and the queue

- **R18.** When a box holds 3 screws it closes and leaves its position.
- **R19.** The next box in the queue (if any) takes that same position. If the queue is used
  up, the position stays empty.
- **R20. Auto jump.** Then the tray is scanned from the left slot to the right. Each screw of
  the new box's color moves into the box, until the box holds 3 or the scan ends. Tray slots
  that empty stay empty; the other tray screws do not shift.
- **R21.** If the auto jump fills the new box, it closes too and R19 and R20 run again for that
  position. This repeats until a box arrives that is not full or the queue is used up. Only the
  position that just changed takes jumps.
- **Invariant I1.** After every tap, no tray screw matches an open box with room. (A screw only
  goes to the tray when no box of its color has room, and every new box takes its jumps at
  once.)

### 2.7 Win and loss

- **R22. Win.** The level is won when no screw is left on the board and the tray is empty.
  This is checked before loss.
- **R23. Loss.** The level is lost when every tray slot is full and no free screw on the board
  has a destination (R12). Covered screws do not count.
- **R24.** A loss is checked after every tap and every helper use. Nothing else ends a level.
  Time never does.
- **R25. Refused tap.** A tap on a free screw that has no destination (tray full, no open box
  of its color with room, but some other free screw does fit) is refused: the state does not
  change, it is not a tray use, and it does not start the timer. The view says why (UX: a
  short turn back and the full tray nudging).

### 2.8 Undo

- **R26.** Undo takes back the last action (a tap or a Screwdriver removal). It restores
  everything that action changed: the screw back in its hole, its plank's pose (a fallen plank
  returns, a hanging plank returns to its earlier pose), the boxes, the queue position, the
  tray contents and the tray use count.
- **R27.** Undo does not restore: the clock, helper counts (the Undo is spent; an undone
  Screwdriver is not refunded), or the Extra slot (the tray keeps its sixth slot).
- **R28.** Undo can be used again and again, one Undo each, back to the start of the attempt.
  With nothing to take back, the button does nothing and nothing is spent.
- **R29.** Undo is allowed after a loss (from the out of room sheet, R37). The loss is cleared
  and play continues. It is not available after a win.

### 2.9 Helpers

- **R30. Extra slot.** Adds one more tray slot on the right for the rest of this attempt (a
  fourth, fifth or sixth, after the level's 3, 4 or 5). At most once per attempt (the button
  then reads "Used"). It may be used at any time while playing. Retry gives back the level's
  own number of slots.
- **R31. Screwdriver.** Removes any one screw on the board, free or covered, and sends it to
  its destination exactly as a tap would (R12, R13). It counts as an action for Undo. If that
  screw has no destination the removal is refused and the Screwdriver is not spent.
- **R32.** Using any helper in an attempt rules out the Clean star for that attempt.
- **R33.** Helpers work the same in numbered levels, replays and the daily. Relaxed shows only
  Undo, free and unlimited; Extra slot and Screwdriver are hidden there (section 6.6).
- **R37. Out of room.** At a loss the sheet offers each helper the player owns and can use:
  Undo (count 1 or more; R29), Extra slot (count 1 or more and not yet used this attempt; the
  sixth slot opens, so the tray is no longer full and play continues), and Screwdriver (count
  1 or more and at least one screw on the board, covered or not, fits an open box; the player
  then picks the screw as in R31). A helper the player owns none of is not shown on the sheet,
  and the sheet never offers a purchase. Using one clears the loss, counts as a helper for R32,
  and restarts the clock from where it stopped.
- **R38. Buying.** Tapping a helper button at count 0 during play, when the bank can pay, asks
  "Get and use" for its price (UX 3.13.3). It happens only on the player's tap, never as a
  prompt, never on the out of room sheet, never in Relaxed.

### 2.10 Retry, previous level, quitting mid level

- **R34.** Retry restarts the same level from R4: same planks, colors and queue. The clock,
  tray uses, helpers used and Extra slot all reset. Helpers spent stay spent.
- **R35.** Previous level loads level N minus 1 as a replay.
- **R36.** If the player quits mid level or the app is closed, the next Play opens the same
  level restarted from the beginning (R4), with a fresh clock. Helpers spent in the abandoned
  attempt stay spent. A brand new player skips the title and opens straight into level 1.
- **R35a. The progress map** (Bart, 21 October 2026; UX 3.6). Levels 1 to the highest cleared
  are replays (R35, S5), the next level (the one Play continues at) starts as usual, and the few
  levels shown beyond it are locked: a tap on one plays nothing. Starting any level from the map
  drops a paused level (R36a).
- **R36a. A paused level** (Bart, 21 October 2026; UX 4.1). From Pause the player can open
  Settings and move between the menu screens with the nav dock (or tap the coffee button); the
  level stays paused, unchanged in every way (board, tray, boxes, clock, helpers used, Extra
  slot), and "Back to level" returns straight into it. The clock stays stopped the whole time
  and starts again when the board is showing (S6). A paused level is dropped, and comes back
  restarted from the beginning under R36, when the player quits to the title, starts another
  level (from the map, Daily or Relaxed), resets progress, or the app is closed.

### 2.11 Worked examples (seeds for unit tests)

These use the shipped blueprints in data/blueprints/.

- **E1, covering (house).** The wall (layer 1) screw at (14, 40) starts covered: it lies inside
  the roof triangle (layer 0), 2 units above the roof's lower edge, so d = -2. The wall screw
  at (14, 82) is free: the nearest front plank is far away.
- **E2, swing of 180 degrees (house chimney).** The chimney is a bar from (68, 6) to (68, 20),
  width 10, screws at (68, 8) and (68, 20), centroid (68, 13). Take (68, 8) first: it hangs on
  (68, 20) with the centroid above the pivot, so it turns 180 degrees and its path becomes
  (68, 34) to (68, 20). Take (68, 20) first instead: it hangs on (68, 8), the centroid is
  already straight below, and the angle is 0.
- **E3, a swing that covers (windmill gallery).** The gallery bar (layer 0) runs from (28, 62)
  to (58, 62), width 10, screws at (30, 62) and (56, 62), centroid (43, 62). Take (56, 62): it
  hangs on (30, 62) and turns +90 degrees, so its path becomes (30, 60) to (30, 90). The tower
  screw (29, 84) on layer 3 was free (d = 17) and is now covered (d = -4).
- **E4, tray order and auto jump.** Open boxes A (0 screws) and B (2 screws), next in queue C.
  Tray holds [C, -, C, -, -]. Tap a B screw: B fills and closes, C slides into position 1, the
  tray C screws at slots 0 and 2 jump in (C now holds 2), and the tray is empty.
- **E5, cascade.** Same as E4 but the tray holds three C screws and the queue after C is D.
  C fills from the tray, closes, and D slides into position 1 in the same tap.
- **E6, loss.** Tray full with [D, D, E, E, F], open boxes A (1) and B (0), and the only free
  screws are colors D, E and F: lost. If one free screw were A or B, play would continue, and
  tapping a free D would be refused (R25).
- **E7, fullest box first.** Open boxes are both color A, holding 0 and 2. An A screw goes to
  the right one and closes it.

## 3. Counts and every "designer decides" item

| Item | Decision | Reason |
|-|-|-|
| Open boxes | 2 | two live colors make every tap a small choice; three would make early levels trivial, and one would make the tray the whole story |
| Slots per box | 3 | each color's count is a multiple of 3, and a box closes often (a small win every three right taps) |
| Previewed boxes | 2 | enough to plan two closes ahead; UX's row fits exactly 2. Until 5 December 2026 the boxes after those were hidden; since then (Bart) each is shown as a small mark in its color, in queue order (R4), because seeing the whole queue made no level easier for a test player (fun-4 point 3) and replaces remembering the queue from one try to the next with reading it. Tray par is computed on the full queue. |
| Tray slots | 5 in the tutorial, levels 9 to 11 and Relaxed; 4 in levels 12 to 20; 3 from level 21 and in the Daily | Bart's wrong move schedule (Gate 2): with 5 slots everywhere a player could make 3 or more needless tray taps and still win at level 40. A smaller tray is the direct lever: the wrong moves a level forgives are its tray minus its least peak (section 6.8). |
| Tutorial levels | 8 | one per idea in the brief's list; UX already wrote a line for each |
| Tray par slack | +2 levels 9 to 30, +1 from level 31 on and the daily (until Phase 8, 0 from 101); tutorial levels set their own | new players learn the tray before we ask for neat solves; from Phase 8 the tray and the bands already squeeze, so the Clean star doesn't take a second cut |
| Par time | 10 s plus 3.5 s per screw (Easy tiers), 4.0 (Medium), 4.5 (Hard), 5.0 (Expert), rounded up to 5 s (until Phase 8: 3.0, 3.5, 4.0, 4.5) | harder levels need more thinking per tap, and from Phase 8 the waves put that thinking mid level, where the clock runs; a mid level of 24 screws gets 1:50 |
| Timer start | the first action (tap or helper), not when the board appears | reading the board is free; looking first is the skill we want to reward |
| Daily band | tier 5 (tier 6 until Phase 8), tray slack +1, Medium par time | a good puzzle for most players, and the same for everyone; tier 5 is winnable with a retry by a player fresh from the tutorial (6.9.6) |
| Relaxed bands | easy tiers 1 to 3, medium 4 to 6, hard 7 to 8 | Relaxed is for unwinding, so it stops below Expert |
| Where difficulty stops climbing | level 100 (151 until Phase 5, section 6.8) | after that variety comes from blueprints; Phase 8 keeps 100 (6.9.4) |
| Extra slot per attempt | once | keeps the tray at most one slot above the level's own (UX layout) and keeps it a rescue, not a habit; on a 3 slot tray it is exactly one more wrong move |
| Two open boxes of one color | allowed; the fuller box fills first | simple and kind; the generator avoids it at the start (G6) |
| Tray gaps | stay where they are | the tray never rearranges itself, so the player's memory of it holds |

## 4. Stars, par and the clock

- **S1. Cleared:** win the level.
- **S2. Fast:** win with elapsed time at most the par time. Helpers are allowed.
- **S3. Clean:** win with tray uses at most tray par, and no helper used in this attempt.
- **S4.** Stars are independent: Fast can come without Clean and the other way round.
- **S5.** A level's record is its best star count. Replaying adds to the star bank only the
  stars above that record (the record is the best total, not a per star memory).
- **S6. Clock.** Starts at the first action (tap or helper use) of the attempt. Stops while
  paused (the pause screen covers the board, so pausing gives no free thinking time), while
  a menu opened from Pause is showing (R36a), while a helper sheet or the buy dialog is open, at
  the win and at the loss. A tap on the coffee button during a level pauses it first. The win
  time is taken at the winning tap (the logic moment), not after the animation. It is compared
  in milliseconds against the par in whole seconds.
- **S7. Tray par** is the fewest tray uses the solver found plus the slack in section 3.
- **S8. Par time** is 5 x ceil((10 + k x screws) / 5) seconds with k from section 3. Examples:
  18 screws on tier 4 gives 10 + 72 = 82, so 85 s; 30 screws on tier 7 gives 10 + 135 = 145 s;
  36 screws on tier 10 gives 190 s. (Until Phase 8: 75, 130 and 175 s.)
- **S9. What shows when.** The timer, the speed and clean pips and the star bank appear from
  level 4 (UX's suggestion). Levels 1 to 3 still award stars, with generous par from their data.
  The pips stay; Gate 1 checks that they do not feel like pressure.
- Relaxed has no stars, no clock and no par.

## 5. Helpers and the economy

| Helper | Price | First appears (2 free) | Why that level |
|-|-|-|-|
| Undo | 3 stars (4 until Phase 5) | level 8 (tutorial) | the tutorial teaches it |
| Extra slot | 5 stars (6 until Phase 5) | level 15 | the third hard level; the tray first gets tight here |
| Screwdriver | 8 stars | level 25 | a hard level with real covering, and the brass unlock |

- Buying happens on the level screen: a helper at count 0 shows its price, and a tap asks to
  get and use one (UX 3.13.3). Stars are never spent anywhere else.
- Using a helper also costs that attempt's Clean star, so the real price is one star more when
  the Clean star was in reach.
- **Gifts** (Bart, Phase 5; UX 3.13.4): 2 Undos and 1 Extra slot on reaching level 50, and again
  on reaching level 100, the two steps where the tray forgives one fewer wrong move. A gift is
  due once the player's next level is 50 (or 100) or higher and that gift has not been given;
  it is paid on the next numbered level clear, a replay clear included, so a save already past
  50 when the update arrived gets it too. If both are due, one note shows the sum. Each gift is
  given once (the save keeps one flag per gift; a progress reset clears them), never in
  Relaxed. It shows as a quiet plaque on the level clear screen, in the same scrolling notes
  plaque as the unlock notes, with no button and no sheet, so Next stays one tap. On the next
  level the Undo and Extra slot badges count up from the old counts to the new ones, one soft
  tick per step.
- The worked economy below is the Phase 1 estimate at the old prices. Section 6.8 has the
  Phase 5 estimate with the tray schedule and the new prices, and 6.9.7 the Phase 8 one.

**Worked economy.** Assumed rates for a player who plays reasonably well (a guess to be
checked against bot data and Gate 2), with an assumed buying mix of 2 Undo : 1 Extra slot :
1 Screwdriver, so an average price of (4 + 4 + 6 + 8) / 4 = 5.5 stars.

| Levels | Base tier | Cleared | Fast | Clean | Stars per level | Per 10 levels | Undos (4) | Extra slots (6) | Screwdrivers (8) | Mixed helpers | One helper every |
|-|-|-|-|-|-|-|-|-|-|-|-|
| 9 to 30 | 2 to 3 | 1.00 | 0.80 | 0.70 | 2.50 | 25 | 6.2 | 4.2 | 3.1 | 4.5 | 2.2 levels |
| 31 to 100 | 3 to 6 | 1.00 | 0.70 | 0.55 | 2.25 | 22.5 | 5.6 | 3.8 | 2.8 | 4.1 | 2.4 levels |
| 101 to 150 | 6 to 7 | 1.00 | 0.60 | 0.45 | 2.05 | 20.5 | 5.1 | 3.4 | 2.6 | 3.7 | 2.7 levels |
| 151 on | 8 | 1.00 | 0.55 | 0.35 | 1.90 | 19 | 4.8 | 3.2 | 2.4 | 3.5 | 2.9 levels |
| careless player, any band | | 1.00 | 0.40 | 0.15 | 1.55 | 15.5 | 3.9 | 2.6 | 1.9 | 2.8 | 3.5 levels |

Arithmetic, first row: 1 + 0.8 + 0.7 = 2.5 stars per level, 25 per ten; 25 / 4 = 6.2 Undos,
25 / 6 = 4.2, 25 / 8 = 3.1; 25 / 5.5 = 4.5 helpers, so one every 10 / 4.5 = 2.2 levels.

- By the end of the tutorial a player has about 22 stars (levels 1 to 3 give 3 each, levels 4
  to 8 about 2.6 each), plus 2 free Undos.
- The daily adds about 2.1 stars a day.
- Target met: a helper every 2 to 3 levels for a good player, every 3 to 4 for a careless one.
  Nobody needs one: every level is solved without helpers, and Retry is free.
- **Tuning rule.** If bot data shows the bank growing past 60 unspent stars for a typical
  player by level 100, helpers are too cheap or unneeded and we leave prices alone (unspent
  stars are fine). If a careless bot cannot afford one helper per 5 levels, lower Undo to 3.

## 6. Difficulty

### 6.1 Tiers

**From Phase 8 (generator version 8, waiting for Bart; section 6.9).** Every tier takes 1 to 5
layers, the novice policy is "either" (not checked), and covered at start is 0 to 100 percent
(reported only). Each tier's bands for the test players are in 6.9.2, its waves in 6.9.3. The
table is the one decided in fun-4 session 6 (3 December 2026) and built in the rebuild after it:
the peak ceiling on tiers 5 and 6 (G10c, 6.9.5), and house off tier 2, crane off tier 5 and
ziggurat off tier 9.
Before it, tiers 5 and 6 had no ceiling and tiers 2, 5 and 9 dealt 9 boards each.

| Tier | Group | Screws | Colors | Fewest tray uses (solver) | Tray | Least peak | Peak ceiling | Skip | Boards dealt |
|-|-|-|-|-|-|-|-|-|-|
| 1 | Easy | 15 to 18 | 3 to 4 | 0 to 2 | 5 | 0 | | lighthouse, rocket, sailboat, snowman | 8 |
| 2 | Easy | 15 to 18 | 4 | 0 to 3 | 5 | 0 | | house, pagoda, rocket, snowman | 8 |
| 3 | Easy | 15 to 21 | 4 to 5 | 1 to 3 | 4 | 1 | | lighthouse, rocket, snowman | 11 |
| 4 | Medium | 18 to 21 | 4 to 5 | 1 to 4 | 4 | 1 | | lighthouse, rocket | 8 |
| 5 | Medium | 18 to 24 | 5 | 1 to 4 | 3 | 1 | 2 | barn, butterfly, crane, lighthouse, rocket, train | 8 |
| 6 | Medium | 21 to 27 | 5 to 6 | 2 to 5 | 3 | 2 | 2 | barn, rings, train | 8 |
| 7 | Hard | 24 to 30 | 6 to 7 | 2 to 6 | 3 | 2 | | butterfly, crane, dominoes | 8 |
| 8 | Hard | 27 to 33 | 6 to 7 | 2 to 6 | 3 | 2 | | dominoes, falling-blocks, jellyfish, skyline, ziggurat | 10 |
| 9 | Expert | 27 to 36 | 7 to 8 | 3 to 7 | 3 | 3 | | bookshelf, catface, dominoes, falling-blocks, ferris-wheel, skyline, ziggurat | 8 |
| 10 | Expert | 30 to 36 | 7 to 8 | 3 to 7 | 3 | 3 | | catface, dominoes | 9 |

**Until Phase 8** (generator version 7):

| Tier | Group | Screws | Colors | Layers in use | Fewest tray uses (solver) | Novice policy (6.4) | Covered at start (reported, not a rule) |
|-|-|-|-|-|-|-|-|
| 1 | Easy | 9 to 12 | 2 to 3 | 1 to 2 | 0 | must win | 0 to 20 percent |
| 2 | Easy | 12 to 15 | 3 | 2 to 3 | 0 to 1 | must win | 0 to 30 |
| 3 | Easy | 15 to 18 | 3 to 4 | 2 to 4 | 0 to 1 | must win | 0 to 35 |
| 4 | Medium | 18 to 21 | 4 | 3 to 4 | 1 to 2 | either | 0 to 35 |
| 5 | Medium | 21 to 24 | 4 to 5 | 3 to 5 | 1 to 2 | either | 0 to 50 |
| 6 | Medium | 24 to 27 | 5 | 3 to 5 | 1 to 3 | either | 5 to 50 |
| 7 | Hard | 27 to 30 | 5 to 6 | 4 to 5 | 2 to 3 | must lose | 14 to 50 |
| 8 | Hard | 30 to 33 | 6 to 7 | 4 to 5 | 2 to 4 | must lose | 25 to 50 |
| 9 | Expert | 33 to 36 | 7 | 4 to 5 | 3 to 4 | must lose | 25 to 55 |
| 10 | Expert | 33 to 36 | 7 to 8 | 4 to 5 | 3 to 5 | must lose | 25 to 60 |

Each tier also has a tray size and a least peak (Bart's wrong move schedule, section 6.8): tiers
1 and 2: 5 slots, peak 0; 3: 4, 0; 4: 4, 1; 5 and 6: 3, 1; 7 and 8: 3, 2; 9 and 10: 3, 3 (until
Phase 8; the Phase 8 table above changes tier 3 to peak 1 and tier 6 to peak 2).

Colors never exceed screws / 3. "Tray pressure" is the fewest tray uses column together with
the novice policy column: a careless order must be able to fail from tier 7 up. The same numbers
are in data/tuning.json (section 9.4).

**Phase 2 changes, and why** (both confirmed by Bart at Hard Stop 2).

- **Layers are wider ranges.** With the Hard Stop 1 ranges (tier 2 exactly 2 layers, tiers 4 and
  5 exactly 3, tiers 7 and 8 exactly 4, tier 10 exactly 5), half of the first ten blueprints
  suited no tier at all (windmill, bridge, lighthouse, rings and lattice). Layers are a weak
  lever on their own: what makes a level hard is how many screws are covered, how deep, and the
  coloring. So each tier now takes one more layer count, and tier 10 takes 4 or 5 like tier 9.
  Tier 10 still differs from tier 9 by colors (up to 8) and tray uses (up to 5). With 5 layers
  only, tier 10 had three blueprints; with 4 or 5 it has six.
- **Covered at start is reported, not a rule.** It is not one of G1 to G9, and the generator's
  variations (a changed layer order, a dropped plank) move it a lot. tools/levels reports it per
  level so we can see the spread. The ranges match what the blueprints give as authored
  (section 10, where percentages are rounded; in Phase 2 castle and crates covered 4 of 27,
  14.8 percent, and all 43 of Phase 3 still fall inside their tiers' ranges), so a report
  outside them means the variation changed the board a lot, which is worth a look but is not a
  reason to reject the level. The cover rule G8 (section 6.4) is separate: it counts covered
  screws on the authored blueprint to decide which tiers may use it.

### 6.2 Readability caps (every tier, every level)

- At most 36 screws, 8 colors, 5 layers, 16 planks.
- At most 24 free screws at the start.
- At most 3 planks over any screw at the start.
- Every pair of screws at least 48 du apart, so free screws' 48 du targets never overlap in any
  state (section 1.3). Blueprint rules B5 to B12 keep covering easy to read.

### 6.3 The sawtooth

**From Phase 8 (section 6.9.4)** the tiers are listed by range, in the `ranges` form of
`sawtooth` in data/tuning.json: [first level, tiers] entries. An entry of five tiers cycles by
(N - 1) mod 5 (breather, three climbs, the hard level on every fifth); any other entry lists its
levels one by one.

| Levels | 9, 10 | 11 | 12 to 15 | 16 to 20 | 21 to 30 | 31 to 49 | 50 to 74 | 75 to 99 | 100 on |
|-|-|-|-|-|-|-|-|-|-|
| tiers | 1 | 2 | 3 | 4 | 5, 5, 5, 5, 6 | 5, 6, 6, 6, 7 | 6, 7, 7, 7, 8 | 7, 8, 8, 8, 9 | 7, 8, 8, 9, 10 |

So the hard levels climb 6 (25, 30), 7 (35 to 45), 8 (50 to 70), 9 (75 to 95) and 10 (from 100),
and difficulty stops climbing at level 100. From 100 each five levels are a breather (tier 7), two
climbs (8), a hard level (9) and a very hard one (10); the lead's first draft had 8, 9, 9, 10, 10
(fun-4 point 1). Everything below, to the end of 6.3, is **until Phase
8**.

tier(N) = clamp(base(N) + step(N mod 5), 1, 10), for numbered levels N from 9 (1 to 8 are the
tutorial).

In data/tuning.json, `sawtooth.steps` lists the steps in the order of this table, so the step
for level N is `steps[(N - 1) mod 5]`. `sawtooth.bases` lists [first level, base] pairs: base(N)
is the base of the last pair whose first level is at most N.

**From Phase 5** (Bart's wrong move schedule, section 6.8) the steps and bases are:

| N mod 5 | 1 | 2 | 3 | 4 | 0 |
|-|-|-|-|-|-|
| role | breather | climb | climb | climb | hard |
| step | -1 | -1 | -1 | 0 | 0 |

| Levels | 9 to 10 | 11 | 12 to 13 | 14 to 15 | 16 to 18 | 19 to 20 | 21 to 49 | 50 to 99 | 100 on |
|-|-|-|-|-|-|-|-|-|-|
| base | 1 | 3 | 4 | 3 | 5 | 4 | 6 | 8 | 10 |
| tiers | 1 | 2 | 3 | 3 | 4 | 4 | 5, 5, 5, 6, 6 | 7, 7, 7, 8, 8 | 9, 9, 9, 10, 10 |

The bases in 9 to 20 only cancel the steps, so those levels climb one tier after another with no
breather: 9 and 10 tier 1, 11 tier 2, 12 to 15 tier 3, 16 to 20 tier 4. From level 21 each range
has two tiers with the same tray and least peak; the breather and the climbs are the smaller one,
the last two of each five the larger one.

Levels 9 to 30 in full: 9: 1, 10: 1, 11: 2, 12: 3, 13: 3, 14: 3, 15: 3, 16: 4, 17: 4, 18: 4,
19: 4, 20: 4, 21: 5, 22: 5, 23: 5, 24: 6, 25: 6, 26: 5, 27: 5, 28: 5, 29: 6, 30: 6.

Every hard level (10, 15, 20, ...) from level 21 is followed by a breather one tier lower,
with the same tray and least peak, so it is smaller but never looser. Theme milestones (10, 25,
50, 100, 150) all land on hard levels, so the reward follows the effort. From level 100 the
tiers cycle 9, 9, 9, 10, 10 for good.

Until Phase 5 the steps were -2, -1, 0, +1, +2 and the bases 2 (levels 9 to 20), 3 (21 to 35), 4
(36 to 55), 5 (56 to 80), 6 (81 to 110), 7 (111 to 150) and 8 (151 on), with a breather four
tiers below each hard level and the climb ending at level 151.

Mid game levels (from Phase 8 tiers 5 and 6, 18 to 27 screws) at 4.0 seconds a screw (Medium)
get 85 to 120 seconds of par (18 x 4.0 + 10 = 82, so 85; 27 x 4.0 + 10 = 118, so 120): inside the
checklist's 1 to 3 minutes. (Until Phase 8, 21 to 27 screws at 3.5 s: 85 to 105 seconds.)

### 6.4 Generator acceptance rules

A variation is shown only if all of these hold. Otherwise the generator tries the next one.

- **G1.** Screws, colors and layers in use are inside the tier's ranges. Every color count is a
  multiple of 3.
- **G2.** The varied layout still passes every blueprint rule (B4 to B13), after mirroring,
  shifts, swapped shapes, dropped or added planks and a changed layer order.
- **G3.** The solver solved it, and its fewest tray uses is inside the tier's range.
- **G4.** The novice policy's result matches the tier (must win, either, must lose).
- **G5.** At the start at least one free screw fits an open box.
- **G6.** The queue never has the same color twice in a row, and the two starting boxes differ.
- **G7.** The blueprint was not used in the previous 5 numbered levels.
- **G8. The cover rule** (approved by Bart at Hard Stop 2). A tier whose fewest tray uses range
  starts at k (its `tray_uses` low end in data/tuning.json) only uses blueprints with at least
  2k + 1 screws covered at the start, counted on the blueprint as authored
  (`LevelCatalog.suits_tier`). Tiers with k = 0 (1 to 3) take any blueprint whose screws and
  layers fit. So tiers 4 to 6 need 3 covered, tiers 7 and 8 need 5, tiers 9 and 10 need 7. Why:
  a board with nothing covered never needs the tray, whatever its colors (every screw can be
  taken in queue order), and each forced tray use needs about two covered screws to hide the
  screws that make it. This decides which blueprints a tier may draw (G7's deal); it is not
  checked again on the varied board.
- **G9. The soft step into Hard** (tiers 7 to 10, approved by Bart at Hard Stop 2, with a
  proposed change). See section 6.4.1.
- **G10. The least peak** (Bart's wrong move schedule, Phase 5). On a tier whose least peak P is 2
  or more, a coloring is kept only if no solution exists with a tray of P - 1 slots. See section
  6.8.
- **G11. The skill ladder** (Phase 8). On a tier with bands, the test players' win shares must
  be inside the tier's bands. On such a tier G4 and G9a are reported, not required. See section
  6.9. From Phase 8 numbered levels and dailies are made from the hints table (6.9.10), so the
  fallbacks and generation times measured in 6.4.1 and 6.8 apply only past its end.

**Novice policy** (a cheap stand in for a careless player, deterministic): at every step, if
some free screw fits an open box, tap the topmost such screw (smallest y, then smallest x);
otherwise tap the topmost free screw. It never uses helpers.

**Measures the solver records** for every level (brief section 5): screws, colors, layers,
planks, fewest tray uses, the novice policy's result, and a trap measure the engine defines
(suggested: the share of random playouts that lose). Bots in tests/bots report the rest.

### 6.4.1 G9: the soft step into Hard

**Why.** In the Hard Stop 2 bot run (build/bots/hs2-run.txt) the novice won 76 percent of tier 6
levels and none on tiers 7 to 10, and the random bot fell from 57 to 7 percent. The novice lost
after about 8 taps on 30 screws: the tray was full by then, so one opening decided the whole
level and the other 20 taps carried no pressure. On the Phase 3 library the same generator gives
the same picture: of 148 hard levels (151 to 350), the novice is out by tap 7 on 88, and the
solver's solution makes its last tray use by tap 7 on 133.

**Where it applies.** Every generated level of tiers 7 to 10: numbered, Relaxed (hard band) and
the stored fallback levels. Not the daily (tier 6) or the tutorial. As approved by Bart on 21
October 2026, G9a is required on tiers 7 and 8 and reported on 9 and 10, and G9b is reported
only.

**G9a. Survival.** Let n be the level's screws. Play the novice policy (section 6.4) from the
start, exactly as `Solver.measure` does for `SolveResult.novice_won`. Its survival s is the
number of taps it makes before the level is lost: every tap counts, into a box or into the tray,
and the tap after which R23 holds is the last one counted. (The novice never makes a refused
tap, because it only taps a screw that has a destination, and it uses no helpers.) G4 already
requires it to lose on these tiers, so s is below n. The rule:

  **s >= ceil(n / 3)**, required on tiers 7 and 8; on tiers 9 and 10 reported, not required
  (approved by Bart on 21 October 2026; at Hard Stop 2 it was required on all four).

| Screws | 27 | 28 to 30 | 31 to 33 | 34 to 36 |
|-|-|-|-|-|
| ceil(n / 3), taps | 9 | 10 | 11 | 12 |

**G9b. Late tray use.** Number the taps of the solver's solution (`SolveResult.solution`, one tap
per screw, the order that reaches the fewest tray uses) from 1 to n. A tap is a tray use when its
screw goes to the tray (R12; the tap that R13 step 4 counts). A tray use's position is its tap
number p. The solution puts all its tray uses in the first third when every tray use has
3p <= n. At Hard Stop 2 such a coloring was to be turned down; as approved on 21 October 2026,
tools/levels and the bot report show the last tray use's position for every level, and nothing
is turned down for it.

**When a coloring fails G9.** It is turned down like a coloring that fails G4: the generator
goes on to its next attempt (the next coloring of the same variation, then the next variation),
and the attempt counts toward the attempt and state budgets. The coloring pressure does not
change (measured: lowering it after a G9 failure made no difference). G4 and G9a are checked
first, before the search, because they need only the novice playout (one playout of at most n
taps, about 1 ms); only colorings that pass them are searched for G3. The rules for keeping a level
are the same; only the order of the walk through the colorings differs (so levels can differ,
which is part of why the golden levels changed with version 4), and it makes the hard tiers
about 3.5 times faster (searches per level on tier 7 fell from 43 to 4, on tier 8 from 40
to 6, with the same fallbacks). G9b, where it is reported, needs one replay of the solution
after the search.

**With the per-tier tray cap.** Unchanged. The search still stops past the tier's top tray use
count (`over_cap`), the fewest tray uses must still be inside the tier's range (G3), and G9 never
widens or narrows that range.

**With the fallbacks.** The stored fallback levels of tiers 7 and 8 must pass G9a (rebuild them
once G9 is in). When a level's attempts run out, the order stays: the tier's own stored levels,
then the closest solved attempt, then a neighboring tier's stored levels. When choosing the
closest attempt, one that passes G9a beats one that does not, before the existing order (most
tray uses, then the novice result the tier wants). A neighbor's stored level from tier 6 or 9
needs no G9.

**Measured, and why I propose a change.** A scratch copy of the generator with G9 added, on
levels 151 to 350 (40 levels per tier, the Phase 3 library), counting the levels that ran out of
attempts and fell back to a stored level. "Today's budget" is 12 variations, 60 attempts and
1.2 million states per level; "double" is 24, 120 and 2.4 million.

| Generator | Tier 7 | Tier 8 | Tier 9 | Tier 10 |
|-|-|-|-|-|
| as now, no G9 | 0% | 5% | 20% | 5% |
| as approved: G9a at n / 3 and G9b, today's budget | 73% | 88% | 98% | 98% |
| G9a at n / 3 only, today's budget | 25% | 28% | 73% | 58% |
| G9a at n / 3 only, double budget | 13% | 10% | 60% | 43% |
| G9a at n / 3 on tiers 7 and 8 only, double budget (proposed) | 13% | 10% | 20% | 5% |

On the accepted levels with G9a, the novice survives 13 to 15 taps on average (today 8 to 10),
and the trap measure barely moves (0.88 on tier 7 instead of 0.90), so a careless order still
loses, just not in the opening.

- **G9b measures the solver more than the level.** The solver is a breadth first search by tray
  uses that keeps the first solution it reaches, and its order of exploring puts tray uses
  early: today 133 of 148 hard solutions make their last tray use by tap 7. Requiring a late one
  turned down nearly every coloring.
- **G9a fits the step into Hard, not yet Expert.** The hard tiers color with a deep opening (the
  two open boxes need screws that only come free after several removals), which is exactly what
  fills the novice's tray by tap 6 or 7. Enough of those colorings survive n / 3 on tiers 7 and
  8, given a bigger budget. Tiers 9 and 10 also need 3 or more tray uses, and too few colorings
  manage both: even with the double budget, 43 to 60 percent of those levels would be stored
  ones, which undoes the variety work of section 10.1. The cliff Bart saw is between tiers 6 and
  7, so the rule goes there first; Expert stays sharp for now.
- **What would let the approved version work** (for level-engine-dev, a suggestion): a second
  coloring that gives the deep screws to boxes 3 and 4 (the previewed ones) and screws free at
  the start to boxes 1 and 2. In my scratch copy every level it produced passed G9a at n / 3,
  but on its own it fell back as often as the deep opening on Expert (35, 18, 75 and 60 percent
  on tiers 7 to 10 at today's budget), and mixing the two did not help there. Expert needs a
  better coloring before G9a can be required on it; then measure again.
- **Acceptance.** G9 ships when tools/levels shows at most about 10 percent fallbacks on tiers 7
  and 8 over levels 9 to 400 (13 and 10 percent in my scratch run with the double budget), and
  the generation times on the phone stay acceptable. If the engine can't get there, the numbers
  come back to me and Bart; nobody relaxes them silently.
- **Measured with generator version 4** (level-engine-dev, levels 9 to 400, double budget). Fell
  back: tier 7 12 percent (8 of 69), tier 8 19 percent (12 of 64), tier 9 14 percent, tier 10 10
  percent. A triple budget brings tier 7 to 3 percent but leaves tier 8 at 13; a quadruple adds
  nothing. Two boards cause most of it: skyline falls back 5 of 6 times on tier 7, and bookshelf
  4 of 6 on tier 8, 5 of 8 on tier 9 and 4 of 6 on tier 10 (the fallback builder found no tier 8
  bookshelf level in 160 tries). Jellyfish and ship-wheel each miss 2 on tier 8. On accepted tier
  7 and 8 levels the novice survives a median of 13 taps (at least 9 and 10). On Expert, where
  G9a is only reported, 7 of 48 tier 9 levels and 7 of 40 tier 10 levels pass it, with a median
  of 7 novice taps. Levels 358 and 368 hand out the same stored level. So the gate is not met on
  tier 8.
- **Recommendation for Bart.** Ship Gate 1 as it is: every fallback is still a solved, checked
  level, Gate 1 is about feel, and the player meets tier 7 first at level 60 and tier 8 at level
  85, past where the Gate 1 sittings reach. In Phase 4, fix the data, with the version bump that
  goes with it. I prefer retuning skyline and bookshelf (deeper or more covering, so colorings
  that let the novice survive also need 2 or more tray uses) over keeping them off tiers 7 and 8:
  skyline suits only tiers 7 and 8, so dropping it there drops it from the game and leaves tier 7
  with 7 boards, and bookshelf fails on tiers 9 and 10 too. Then measure again against this gate,
  and check that no two levels within 5 of each other hand out the same stored level.
- **Decided by Bart on 21 October 2026.** Gate 1 passed as it was, and the two boards are
  retuned rather than kept off tiers 7 and 8. Done in Phase 4 (section 10.2): on its own board
  skyline now falls back 8 percent of the time on tier 7 (was 35) and 0 on tier 8 (was 13), and
  bookshelf 13 percent on tier 8 (was 78), 5 on tier 9 (was 73) and 0 on tier 10 (was 63).
  Generator version 5 measures the whole gate again.

### 6.5 Evidence so far

A scratch reference model of rules R1 to R25 (Python, outside the repo, for my checks only)
solved random colorings of three blueprints by full search: house with 5 colors, windmill with
5, bridge with 6. Fewest tray uses came out 0 to 2 and under 2 percent of reachable states were
losses. So random colors give tiers 1 to 4 at most. The higher tiers need the generator to
color with intent (early free screws in colors late in the queue) and denser blueprints. That
is the main thing to prove at Hard Stop 2.

### 6.6 Daily and Relaxed

- **Daily:** tier 6 every day (3 tray slots, least peak 1, section 6.8; from Phase 8 tier 5,
  see 6.9.6), tray slack +1, Medium par time (k = 3.5, 4.0 from Phase 8). Opens after level 8.
  Built from the local date and the generator version (from Phase 8 with the day's hint, 6.9.10). Stars as for any level; replays add only above best.
  **Streak:** solving the daily of date D adds one if the last counted daily was D minus 1,
  otherwise the streak becomes 1. A daily counts only if its date is later than the last
  counted date, so moving the clock back gains nothing. The daily keeps the date it was started
  on (UX 4.3).
- **Relaxed:** opens after level 8. Its own seed stream. Easy picks a tier from 1 to 3, medium
  from 4 to 6, hard from 7 to 8, by seed, and applies G1 to G10 (from Phase 8: 6.9.6). Every
  Relaxed level has 5 tray slots (`relaxed_tray`) and its tier's least peak, so it stays calm.
  No stars, no clock. Undo is free and unlimited. When R23 would make the level lost, it is not lost: the stuck sheet offers a
  free Undo (UX 3.5). Relaxed does not move the level count or the stats beyond "helpers used".

### 6.7 Band names for Stats

Stats times are grouped by tier group: **Easy** (tiers 1 to 3), **Medium** (4 to 6), **Hard**
(7 and 8), **Expert** (9 and 10). The daily counts in its group (Medium). Tutorial levels and
Relaxed are not timed in Stats.

### 6.8 Phase 5 tuning: Bart's wrong move schedule, route B (the tray by tier)

**Bart's schedule** (22 October 2026): "At level 10 to 20 we ramp up level by level the screw
placement so the player learns they have to think about which screw to remove, the puzzles need
to show them that they can make up to 5 wrong moves at the most levels 9-15 and 15-20 they can
make at most 3 wrong moves, above that they can make only 2 wrong moves, at level 50 and above
it's only 1 wrong move, at level 100 and above it's only 0 wrong moves." **His route** (22
October 2026): "Tray now, then try": a smaller tray by level range now, and a wave coloring
experiment later only if he still finds the endings too easy.

**The idea.** A wrong move is a screw sent to the tray needlessly. At the tightest moment of the
best line the tray holds the level's least peak, so the wrong moves a level forgives are its
tray size minus its least peak. Raising the peak alone (route A, measured in Phase 5) failed on
today's boards: 70 to 84 percent of levels fell back. Shrinking the tray reaches the same counts
with low peaks that nearly every board carries.

**The schedule.** Each range is one or two tiers with one tray and one least peak, so tray and
peak are tier properties (data/tuning.json: each tier's `"tray"` and `"peak"`).

| Levels | Tiers dealt | Tray | Least peak | Wrong moves forgiven | `tray_uses` |
|-|-|-|-|-|-|
| 1 to 8 (tutorial) | | 5 | 0 | any | 0 |
| 9 to 11 | 1, 1, 2 | 5 | 0 | 5 | 0 to 0, 0 to 1 |
| 12 to 15 | 3 | 4 | 0 | 4 | 0 to 1 |
| 16 to 20 | 4 | 4 | 1 | 3 | 1 to 2 |
| 21 to 49 | 5, 5, 5, 6, 6 | 3 | 1 | 2 | 1 to 2, 1 to 3 |
| 50 to 99 | 7, 7, 7, 8, 8 | 3 | 2 | 1 | 2 to 3, 2 to 4 |
| 100 on | 9, 9, 9, 10, 10 | 3 | 3 | 0 | 3 to 4, 3 to 5 |

- Bart's "up to 5" for 9 to 15 and "at most 3" for 16 to 20 are met; 12 to 15 already moves to 4
  slots as the first step of his level by level ramp.
- **The deal by level.** Levels 9 to 20 go one tier after another (no breathers): 9 and 10 tier
  1, 11 tier 2, 12 to 15 tier 3, 16 to 20 tier 4. From level 21 the sawtooth works inside each
  range, by (N - 1) mod 5: breather and two climbs on the smaller tier, then two on the larger
  (5, 5, 5, 6, 6; 7, 7, 7, 8, 8; 9, 9, 9, 10, 10). In data/tuning.json this stays the `sawtooth`
  format: `"steps": [-1, -1, -1, 0, 0]`, `"bases": [[9, 1], [11, 3], [12, 4], [14, 3], [16,
  5], [19, 4], [21, 6], [50, 8], [100, 10]]`.
- Difficulty stops climbing at level 100 (it was 151). The theme milestones 50 and 100 land
  where the game gets stricter, and so do the helper gifts.
- `tray_uses` were already at or above each tier's least peak, so they don't change. The cover
  rule G8 (Hard Stop 2, 2k + 1 covered screws for k tray uses) stays as it is: with least peaks of
  0 to 3 it asks for 0 to 7 covered screws, which today's boards have.
- Tray par slack is unchanged (+2 to level 30, +1 to 100 and on the Daily, 0 after): the tray
  already does the squeezing, and the Clean star should not take a second cut. (From Phase 8 the
  0 step is gone: +1 from level 31 on, 6.9.7.)

**G10, the least peak** (generator, level-engine-dev). For a tier with least peak P of 2 or more,
a coloring is kept only if no solution exists with a tray of P - 1 slots (one more search on a
smaller tray); P = 1 is G3's "fewest tray uses at least 1", and P = 0 asks nothing. A coloring
that fails is turned down and the generator goes on to its next attempt, like G9. G10 makes sure
that at some moment every solution holds P screws in the tray at once, so a level on a tray of T
forgives T - P wrong moves there.

**The Daily and Relaxed.** The Daily is tier 6: 3 slots, least peak 1, two wrong moves, slack +1.
Relaxed stays calm: `"relaxed_tray": 5`, so a Relaxed level of any tier has 5 slots and its
tier's least peak (5 - P wrong moves at the tightest moment), and it still can't be lost (free
Undo).

**The tutorial** (levels 1 to 8) keeps 5 slots (the top level `"tray_size": 5`) and doesn't
change.

**The first smaller tray.** The first time a player starts a level whose tray is smaller than
the one before (level 12, 5 to 4 slots), one short line like a tutorial line shows, once. UX
writes the words. (Level 21, 4 to 3 slots, gets no line unless Bart asks.)

**The capability deal.** A board stays off a tier whose tray and least peak it can't carry
reliably. Measured with the real generator's code (a scratch copy with the schedule above, 12
seeds per board and tier, budget twice the base):

| Tier (tray, peak) | Boards that carry it | Taken off | Why |
|-|-|-|-|
| 1 to 6 | all their boards (6: 12 of 12 seeds each) | none | |
| 7 (3, 2) | castle, crates, ladybug, robot (12 of 12), ziggurat (11), dominoes, steamboat (10) | skyline (8 of 12) | it carries tier 8 (12 of 12) |
| 8 (3, 2) | skyline, ziggurat (12), dominoes, jellyfish, lattice (11), falling-blocks (10) | bookshelf (8), catface, ferris-wheel, ship-wheel (5 of 12 each) | too deep for a least peak of 2 inside tier 8's cap; all four carry tier 9 |
| 9 (3, 3) | bookshelf, catface, falling-blocks, jellyfish, lattice, tiles (12), ship-wheel (9), ferris-wheel (8) | none | |

In data/tuning.json each tier may list `"skip": [blueprint ids]`, taken off that tier's deal
before G7 (tier 7: skyline; tier 8: bookshelf, catface, ferris-wheel, ship-wheel). Boards per
range after the deal: 12 (9 to 11), 12 (12 to 15), 7 (16 to 20), 13 (21 to 49), 11 (50 to 99) and
8 (100 on). No board needs redrawing.

**Fallbacks, measured** (the same scratch copy; levels 9 to 249):

| Levels | Levels run | Fell back | Notes |
|-|-|-|-|
| 9 to 20 | 12 | 0 | |
| 21 to 49 | 29 | 0 | the earlier 31 to 39 percent came from small boards dealt as breathers, which the new deal no longer does |
| 50 to 99, no skips | 50 | 8 (16%) | |
| 50 to 99, with the skips | 50 | 6 (12%) | per board and tier, about 6% on tier 7 and 7% on tier 8; with 3 times the budget on tier 8, 3% |
| 100 to 249 | 150 | 3 (2%) | all three ferris-wheel on tier 9 |

So the 10 percent gate is met everywhere except possibly 50 to 99, where it needs the skips and
a budget of 3 times the base on tiers 7 and 8 (level-engine-dev's call). These runs used the
engine's code while version 6 was being written; level-engine-dev measures the gate again on
version 6.

**What a player feels.** Levels 9 to 11: everything forgives. 12 to 15: one slot fewer, nothing
else changes. 16 to 20: the first screw that must wait. 21 to 49: the third needless tray tap
loses. 50 to 99: the second does. From 100: the exact plan, or Undo, Extra slot or Retry.

**What stays soft, and the next experiment.** Where a level is tight, it is tight in its
opening: the least peak comes early (taps 3 to 11), and later the tray drains. In the second half
a level forgives up to its tray size (3) in needless taps at quiet moments, not its W. That is
better than the 5 of before, but not Bart's literal count all the way through. If Bart still
finds the endings too easy, the next experiment is a wave coloring: the generator makes a second
peak after halfway ("from halfway, the rest still needs P slots"). Its success rate is unknown,
so it is measured before anything ships.

**Helpers and the star economy** (Bart: "Cheaper, with gifts").

- Prices: Undo 3 stars (was 4), Extra slot 5 (was 6), Screwdriver 8. First appearance and the
  two free of each unchanged (levels 8, 15, 25).
- Gifts: 2 Undos and 1 Extra slot on reaching level 50, and again at level 100, paid on the
  next numbered level clear (a replay clear included) and shown as a quiet plaque on the clear
  screen; the badges count up on the next level (section 5, UX 3.13.4). In data/tuning.json:
  `"gifts": [{"level": 50, "undo": 2, "extra_slot": 1}, {"level": 100, "undo": 2,
  "extra_slot": 1}]`.
- Extra slot on a 3 slot tray is exactly one more wrong move for that try (R30), so from level
  100 it turns "no wrong move" into "one", which is what a helper is for.
- Estimates, with the helper mix of section 5 (average price now (3 + 3 + 5 + 8) / 4 = 4.75):

| Levels | Wrong moves | Stars a level | Per 10 levels | Helpers per 10 levels | One helper every |
|-|-|-|-|-|-|
| 9 to 20 | 3 to 5 | 2.50 | 25 | 5.3 | 1.9 levels |
| 21 to 49 | 2 | 2.05 | 20.5 | 4.3 | 2.3 levels |
| 50 to 99 | 1 | 1.85 | 18.5 | 3.9 | 2.6 levels |
| 100 on | 0 | 1.75 | 17.5 | 3.7 | 2.7 levels |
| careless, 50 on | 0 to 1 | 1.35 | 13.5 | 2.8 | 3.5 levels |

  Plus the gifts. A retrying bot (qa-tester) should check these; if a careless player buys less
  than one helper per 5 levels, Undo goes to 2.

**Data changes** (in data/tuning.json with generator version 6, commit 53011c0): each tier's
`tray`, `peak` and `skip`, the `sawtooth` above, `relaxed_tray` 5, the prices and the `gifts`.
No blueprint changes.

### 6.9 Phase 8: the skill ladder (generator version 8, waiting for Bart)

**Why.** Players said the game is too simple for too long (Bart, 2 December 2026, section 0).
Measured on version 7 (docs/playtests/feedback-2026-12.md): random tapping wins nearly every
level up to 15 and over half of 21 to 49, looking one tap ahead wins most levels to 49, and
difficulty jumps around inside every range. G1 to G10 count tray uses and test one fixed
novice; none of them measures what a player has to notice. Phase 8 (the lead's proposal of 3
December 2026, with the changes of docs/reviews/fun-4.md) judges each level by the skill it
takes to win. The numbers below are the ones in data/tuning.json.

#### 6.9.1 The four test players

Each plays the level from the start without helpers until it wins or R23 holds. "Fits" means
the screw has an open box of its color with room (R12). Ties are broken at random.

- **Random:** any free screw that has a destination (R12), at random.
- **Careless:** a random free screw that fits, if there is one; otherwise a random free screw
  to the tray.
- **One ahead:** a random fitting screw if there is one; otherwise the tray tap after which the
  most free screws fit (ties: the most screws newly free, then random).
- **Digger:** a random fitting screw if there is one; otherwise the first tap of a shortest run
  of tray taps after which some free screw fits, looking as far as the tray has room (ties: the
  run with the most screws whose color is one of the two previewed boxes, then random).

A player's **win share** is the share of its games it wins: 32 games for the careless player, 16
each for one ahead and the digger, from a fixed seed, so every phone gets the same share. A
player stops early once its band is out of reach.

**The second look, G11b** (fun-4 session 6, built; `"second_look": {"margin": 10,
"careless": 128, "one_ahead": 64, "digger": 0}`). A careless or one ahead share that lands inside
its band but within 10 points of an edge (0 and 100 are not edges) plays 128 more careless or 64
more one ahead games, and is judged on the total (160 or 80 games). A band narrower than the
margin always takes it, so the levels of tiers 5 to 10 play 160 careless games. The digger
takes no second look (count 0). Relaxed takes none. Why: a level is kept from many attempts, so
a lucky 16 game sample got kept (6.9.11). In the rebuild, of 322 sampled numbered levels and
Dailies, 316 took the careless look and 227 the one ahead look.

#### 6.9.2 G11 and the rungs

**G11.** An attempt is kept for a tier only if each test player's win share is inside the
tier's band (percent, both ends included; no band means not measured). Each tier is a rung:
what a player must be able to do to win it.

| Tier | Tray, least peak (floor) | Careless | One ahead | Digger | What the player must do |
|-|-|-|-|-|-|
| 1 | 5, 0 | 45 to 90 | 80 to 100 | | match colors; a wrong tray tap can now cost the level |
| 2 | 5, 0 | 15 to 50 | 75 to 100 | | when nothing fits, pick the tray tap that frees a match |
| 3 | 4, 1 | 5 to 35 | 70 to 100 | | the same, with less room for slips |
| 4 | 4, 1 | 0 to 25 | 65 to 100 | | the same, with less room again |
| 5 | 3, 1 | 0 to 10 | 25 to 80 | 70 to 100 | sometimes look two taps ahead |
| 6 | 3, 2 | 0 to 10 | 0 to 35 | 60 to 100 | find the shortest way in |
| 7 | 3, 2 | 0 to 10 | 0 to 15 | 25 to 90 | the shortest way in is not always right |
| 8 | 3, 2 | 0 to 10 | 0 to 10 | 15 to 50 | plan the tray: which colors come back soon |
| 9 | 3, 3 | 0 to 5 | 0 to 10 | 5 to 32 | the same, with no wrong move to spare; sometimes a match should wait |
| 10 | 3, 3 | 0 to 5 | 0 to 5 | 0 to 13 | the same, harder |

The floors on tiers 8 and 9 keep the top three rungs apart: without a floor, depth 3 waves land
near 0 (prototype: a digger band of 20 to 60 kept levels with a mean of 0.40, one of 0 to 30 a
mean of 0.03), and tiers 8 to 10 would all be the same wall (fun-4 point 1).

Random tapping does worse than the careless player in practice (it also parks screws that would
fit), so from level 11 it should win less than half the time and from level 21 almost never.
That answers "random tapping wins" directly, and QA checks it (22g).

**Measured in the prototype** (build/lead/gen2.gd, three levels per blueprint and rung, at most
40 attempts; its rungs R1 to R8 are close to tiers 1, 2, 4, 5, 6, 7, 8 and 9 to 10, without the
floors):

| Rung | Accepted | Fewest tray uses | Peak | Careless | One ahead | Digger |
|-|-|-|-|-|-|-|
| R1 | 68% | 0.5 | 0.5 | 0.73 | 1.00 | |
| R2 | 55% | 1.0 | 1.0 | 0.38 | 0.97 | |
| R3 | 54% | 1.7 | 1.7 | 0.11 | 0.94 | |
| R4 | 36% | 1.8 | 1.7 | 0.03 | 0.53 | 0.96 |
| R5 | 47% | 2.5 | 2.4 | 0.00 | 0.11 | 0.96 |
| R6 | 20% | 2.9 | 2.6 | 0.00 | 0.04 | 0.63 |
| R7 | 17% | 2.8 | 2.6 | 0.01 | 0.01 | 0.40 |
| R8 | 34% | 3.3 | 2.9 | 0.00 | 0.00 | 0.03 |

#### 6.9.3 The waves coloring

The generator colors a level by walking one way of taking every screw off the board, from the
first tap to the last, and giving each screw its color as the walk takes it.

- **Flow.** Most taps take a free screw and give it the color of an open box.
- **A wave** is a planned moment when nothing on the board fits either open box. Its depth d (1
  to 3) is how many screws must go to the tray before a match comes free. The walk picks a set
  of d free screws, sends them to the tray (with colors of boxes still in the queue), and gives
  the open boxes' colors only to what that set uncovers.
- **A decoy** is every other free screw at that moment. It is barred from the open colors, and
  so is every screw a shorter or a different dig would uncover, so a decoy sent to the tray
  fills a slot and frees no match. Covered screws show their color through the wood, so the
  right dig can be read off the board.
- **When a wave fires.** A plan lists the depths, for example [2, 1]; each tier lists the plans
  it may use (`waves`). Wave w of W may fire once 1 + w x n / W screws are taken (n screws), plus
  a seeded delay of up to n / (4W) taps. On tiers 6 to 10 no wave fires before 3 screws are
  taken, and a one wave plan waits until a third of the screws are taken. On tiers 1 to 5
  (`"first_wave": 1`) the first wave may fire once one screw is taken: on boards of 15 to 24
  screws with 4 or 5 tray slots a later first wave meets too few free screws to bite, and only
  1 attempt in 60 to 300 landed in the bands (6.9.11). Once allowed, a wave waits for a moment
  where a careless player would find the dig by luck at most a set chance (aimed so that the
  whole level lands in the middle of the careless band), and fires at the latest before the next
  wave's start.
- **Far colors.** On tiers 8 to 10, half the attempts (`"far": 50`) give the dug screws the
  colors of the latest boxes in the queue instead of the soonest, so they wait in the tray
  longer.
- **Solvable by construction.** The walk is itself a solution. The solver still proves every
  level with a complete search (G3) and measures it, and anything outside the bands is turned
  down. If a wave can't be built (nothing deep enough is covered), the walk goes on without it;
  if a barred screw must take an open color after all (a leak), that wave is looser than planned,
  and the bands decide whether the level is kept.
- **As built** (QA, docs/reviews/qa-7.md F4, the 142 kept levels from 9 to 150). Plans are often
  not built in full: 91 levels report at least one leak, and many build fewer waves than planned
  (a tier 10 plan of 3-3 built 3-0; level 11's 1-1-1 built 1-0-0). The last built wave fires after
  half the screws (a tight ending) on 36 to 63 percent of levels on tiers 6 to 10, on 20 to 33
  percent on tiers 4 and 5, on 2 of 4 on tier 3, and on none on tiers 1 and 2. So many levels,
  most of all on tiers 1 to 5, are decided in their opening. The levels are still on their rung,
  because the bands judge the finished level, not the plan.

#### 6.9.4 The schedule, and what a player feels

The tiers by level are in 6.3. Wrong moves forgiven at the tightest moment are the tray minus
the level's true least peak: the fewest slots any solution needs at once (6.8). A tier's `peak`
is only a floor on that (G10 proves it on tiers 6 to 10), so the "at most" column below, the tray
minus the tier's floor, is an upper limit, not a promise. The waves push the true peak above the
floor: a wave of depth 2 sends two screws to the tray at once, and the decoy rule bars the other
ways in, so a tier 5 level with a depth 2 wave (three of tier 5's four plans) usually needs 2
slots there and forgives at most 1; a screw still parked when the next wave comes makes it 3.
The measured column is QA's (docs/reviews/qa-7.md F3, acceptance.gd on levels 9 to 40: mean,
then the least of the range) on the build before the peak ceiling; later ranges are not
measured yet. The ceiling (G10c, 6.9.5, built) sets a floor too: every level of tiers 5 and 6
forgives at least 1. In the engine's profile for it (build/engine/p5/) the kept tier 5 levels went
from 0 on 2 levels, 1 on 21 and 2 on 1, to 1 on 23 and 2 on 1; tier 6 from 0 on 3 and 1 on 10, to
1 on all 13. As built (build/engine/levels-p5-final/report.md, a sample): tier 5 forgives 1 on 11
levels and 2 on 1, tier 6 1 on all 19, the Daily 1 on 27 and 2 on 3; none 0. So every level from
21 to 34, and every level to 49 but the tier 7 levels 35, 40 and 45, forgives 1 or 2, nearly
always 1.

| Levels | Tiers | Tray | Wrong moves, at most | Measured: mean, least | What the player feels |
|-|-|-|-|-|-|
| 9, 10 | 1 | 5 | 5 | 4, 4 | matching wins most of the time, but a careless tray tap can now lose |
| 11 | 2 | 5 | 5 | 2 | the first level where you must choose which screw to park |
| 12 to 15 | 3 | 4 | 3 | 2.5, 2 | the same choice with one slot fewer |
| 16 to 20 | 4 | 4 | 3 | 2.4, 2 | careless play loses most levels; choosing well wins |
| 21 to 30 | 5, 5, 5, 5, 6 | 3 | 2, then 1 on 25 and 30 | 0.9, 0 | a match can be two screws deep; count before you dig |
| 31 to 49 | 5, 6, 6, 6, 7 | 3 | 2 or 1 | 0.8, 0 (31 to 40) | most levels want the shortest way in; every fifth punishes the obvious one |
| 50 to 74 | 6, 7, 7, 7, 8 | 3 | 1 | | the obvious way is often wrong: what waits in the tray matters |
| 75 to 99 | 7, 8, 8, 8, 9 | 3 | 1, then 0 on every fifth | | every fifth level is an exact plan |
| 100 on | 7, 8, 8, 9, 10 | 3 | 1 on three levels in five, 0 on the last two | | a breather, two planning levels, then two exact plans |

Against Bart's schedule of 22 October (2 wrong moves from 21, 1 from 50, 0 from 100) the upper
limits are a sawtooth around his line: tiers 6 and 7 forgive at most 1 inside 21 to 49, tier 9
forgives 0 inside 75 to 99, and from 100 three levels in five forgive at most 1. fun-4 point 9
gives the reasons and a middle way (8, 8, 9, 9, 10 from 100). As measured, levels 21 to 40 sit
below his line: about 1 wrong move where he asked for 2, and before the ceiling some levels
forgave none. The levels stay fair (by the generator's 16 games, the digger wins all of them on
9 of the levels from 21 to 30 and 11 of 16 on level 30, about 97 percent), but the count is not
his: with the ceiling it is 1 on nearly every level from 21 to 49, not 2. Forgiving 2 on tier 5
would need depth 1 waves only, which is the rung below (fun-4 session 5). Bart decides.

#### 6.9.5 The other rules

- **G3** stays, with the wider `tray_uses` ranges of 6.1.
- **G4** (the novice result) and **G9a** (novice survival) are reported, not required, on a tier
  with bands: the careless band does G4's job with a fairer player, and the waves are meant to
  spread the squeeze through the level (as built, often less than planned: 6.9.3). G9b stays
  reported.
- **G8** (the cover rule) stays: tiers 3 to 5 need 3 covered screws, 6 to 8 need 5, 9 and 10
  need 7.
- **G10** stays: on tiers 6 to 10 no solution may exist with a tray of least peak minus one (in
  the code, G10a replays the solution's tray loads and G10b is that search).
- **G10c, the peak ceiling** (fun-4 session 6, built; a tier's `"peak_max"`). The level must have
  a solution whose most crowded tray holds at most `peak_max` screws. Tiers 5 and 6 have 2, so on
  a 3 slot tray every level of tiers 5 and 6 forgives at least one wrong move (6.9.4). No other
  tier has one, and Relaxed is exempt.
- **G11b** is the second look (6.9.1, built).
- **Tight endings (G11c), open.** Proposed in fun-4 point 2 (named G11b there, before the second
  look took that name): from the start of the last wave the
  careless player wins at most 50 percent (tiers 5 and 6) or one ahead at most 50 percent (7 to
  10). Not built: every kept level keeps its walk and the tap where its last wave
  fired, so the check can be added later (docs/LATER.md). Until then a level can be decided in
  its opening, and often is: a plan of two or three waves squeezes again late only where its later
  waves are built and fire after half the screws, which QA measured on 0 to 63 percent of levels
  per tier (6.9.3, "As built").

#### 6.9.6 The Daily, Relaxed and the boards with nothing covered

- **Daily:** an ordinary level of tier 5, with tray slack +1 and Medium par time; everything else
  as 6.6. Tier 5 rather than 6 because the Daily opens after level 8: a player fresh from the
  tutorial can win a tier 5 Daily with a retry. After the skip lists of fun-4 session 6, tier 5
  deals 8 boards (balloon, bricks, bridge, owl, pagoda, rings, tree, weave; 6.1). The Daily walks
  a seeded order of them, one a day, so a board comes back every 8 days (9 before crane came
  off).
- **Relaxed:** colored with waves, but the bands are not checked: it is played on 5 slots, can't
  be lost, and the waves only give it a few moments of thought.
- **Boards with little or nothing covered.** A wave needs covered screws. Seven boards fit no
  tier at all (heart, kite, mug, mushroom, signpost, flower, target: 9 or 12 screws); rocket and
  snowman (one covered screw each) are skipped on tiers 1 and 2, the only tiers they fit; and
  dominoes is skipped on every tier it fits (7 to 10). So no numbered level and no Daily deals
  those ten. Lighthouse and sailboat (two covered screws each) are skipped on tier 1 but dealt on
  tier 2 (in the profile they kept 2 and 13 of 300 attempts there), so among numbered levels they
  can only be level 11. Relaxed easy draws every board from 9 screws up with no skip list, so all
  the small boards live there; Relaxed hard honors the skip lists, so dominoes is out of the game
  until it is deepened (docs/LATER.md).
- **Crane** (3 of 24 screws covered, 13 percent, the lowest share among tier 5's boards) suits
  only tier 5, and
  after the second look it kept 0 of 300 attempts there, so fun-4 session 6 takes it off tier 5.
  Relaxed medium honors the skip lists too and Relaxed easy stops at 21 screws, so crane is out
  of the game, like dominoes, until it gets more covering (docs/LATER.md).

#### 6.9.7 Stars, par and helpers

- **Par time** (S8): 10 s plus 3.5 (Easy), 4.0 (Medium), 4.5 (Hard) or 5.0 (Expert) seconds a
  screw, 0.5 more than before: the waves put the thinking mid level, where the clock runs.
- **Tray par slack** (S7): +2 on levels 9 to 30, +1 from 31 on (no 0 step at 101): the tray and
  the bands already squeeze, so the Clean star doesn't take a second cut.
- **Prices and gifts** stay (3, 5, 8; gifts at 50 and 100). Retry is free and Fast and Clean are
  judged per attempt, so a win on a later try usually still earns them; helpers are what get
  used more. Estimate (helper mix of section 5, average price 4.75):

| Levels | Cleared | Fast | Clean | Stars a level | Per 10 levels | Helpers per 10 | One helper every |
|-|-|-|-|-|-|-|-|
| 9 to 20 | 1.00 | 0.75 | 0.65 | 2.40 | 24 | 5.1 | 2.0 levels |
| 21 to 49 | 1.00 | 0.65 | 0.50 | 2.15 | 21.5 | 4.5 | 2.2 levels |
| 50 to 99 | 1.00 | 0.55 | 0.45 | 2.00 | 20 | 4.2 | 2.4 levels |
| 100 on | 1.00 | 0.50 | 0.40 | 1.90 | 19 | 4.0 | 2.5 levels |
| a weaker player, 21 on | 1.00 | 0.35 | 0.20 | 1.55 | 15.5 | 3.3 | 3.1 levels |

  The Phase 5 rule stays: if the retrying bot shows a weaker player buying fewer than one helper
  per 5 levels, Undo goes to 2.

#### 6.9.8 Teaching

The tutorial (levels 1 to 8) is unchanged. Each new habit gets at most one short line, shown once
at the start of the level where it is first needed, in the style of the shrink line (UX writes
the words and places it). The ideas, by level: 9 (a level can now be lost: look first), 11
(nothing fits: free a match), 12 (the shrink line as it is), 21 (a match can be two screws deep),
25 (take the shortest way in), 35 (the shortest way is not always best), 50 (park screws whose
boxes come next), 75 (sometimes a match should wait). fun-4 point 7 has examples.

#### 6.9.9 Data

In data/tuning.json each tier gains `careless`, `one_ahead` and `digger` (bands in percent,
[low, high]), `waves` (a list of plans, each a list of depths), on tiers 8 to 10 `far` (the
percent of attempts with far colors), and on tiers 1 to 5 `first_wave` (the screws taken before
the first wave may fire, 1 to 30; without it, the rule of 6.9.3 for tiers 6 to 10). `novice` is
`"either"`, `layers` [1, 5] and `covered_pct` [0, 100] on every tier. `sawtooth` uses `ranges`
(6.3). No blueprint changes. The QA items are in section 12 (22d to 22j). From the rebuild of
fun-4 session 6: the top level `second_look` (6.9.1) and `"peak_max": 2` on tiers 5 and 6
(6.9.5), with the skip lists of 6.1.

#### 6.9.10 The hints table

Only 1 to 5 percent of attempts land inside a tier's bands, so a phone sized search (40 attempts
a level) fell back to a stored level on 63 percent of levels. But an attempt is a pure function
of the level's seed and its number, so the search can be run once, offline, with a budget of a
few thousand attempts per level, and the game ships one small number per level: which attempt is
the first one kept.

- **On the phone** the level makes that one attempt and judges it in full, every rule and the
  complete solver search, before showing it. So every level is still solved and proved on the
  phone, in the time of one attempt. If the hinted attempt is somehow not kept, the phone searches
  as if there were no hint.
- **Coverage:** numbered levels 9 to 3000 and several years of Dailies. Past the table the phone
  searches with its own budget and falls back to stored levels as before.
- **Tied to the data:** the table names the generator version and a fingerprint of the tuning
  and the blueprints, and is ignored if either differs, so a changed number can never pair a
  level with the wrong hint.
- Relaxed has no bands, so its short search needs no hints.
- A level is the same with or without the table whenever the phone's own search finds it.

#### 6.9.11 What was measured

- Version 8 (level-engine-dev): every kept numbered level from 9 to 300 was solved by a complete
  search and is inside its bands.
- Keep rates per attempt (the lead's profile, 120 attempts per board and tier, build/lead/p-*.csv
  and x-*.csv): with no wave before 3 screws, tier 1 1.6 percent, tier 2 0.3, tier 4 0.4, tier 5
  0.55, kept on 1 to 4 boards; with `first_wave` 1, 4.6, 4, 2.3 and 2.5 percent, spread over 6 to
  8 boards. My check (60 attempts per board, build/designer/t2*.csv and t4*.csv): without the
  early first wave, far colors and plans of four waves keep 0.2 to 1.9 percent on tiers 2 and 4;
  with it, far colors add nothing (2.5 to 2.7 percent on tier 2, 1.9 to 2.1 on tier 4). The early
  first wave is the lever.
- Skip lists (the lead's profile of 300 attempts per board and tier, build/lead/cap/, with
  `first_wave` 1 on tiers 1 to 5): a board that keeps 0 of 300 on a tier is skipped there, and so
  is one that keeps 1 of 300 where the tier still deals 8 boards without it; every tier must deal
  at least 6. The lists and the boards each tier deals are in 6.1. Rocket (nothing covered) is in
  no numbered tier, and dominoes (0 of 300 on tiers 7 to 10: many covered screws, but each freed
  by one removal) is in no tier at all. Rocket stays in Relaxed easy (no skip list); dominoes
  leaves the game, Relaxed hard included, until it is deepened (docs/LATER.md).
- Bands widened so tiers keep enough boards (3 December 2026): tier 4 careless 0 to 20 became 0
  to 25 (kept attempts 52 to 85 of 3000, every board with a real rate); tier 5 one ahead 35 to 80
  became 25 to 80 (57 to 88 kept of 4200, from 3 to 7 boards with 2 or more; raising the top to
  90 adds 3 more and blurs the rung, so it stays 80); tier 9 digger 5 to 25 became 5 to 32 (1 to
  5 wins in 16 instead of 1 to 4; 42 to 55 kept, 9 to 10 boards). Tiers 8 (15 to 50) and 10 (0 to
  13) are unchanged, so the top three rungs still differ.
- QA, fresh games (docs/reviews/qa-7.md, 193 numbered levels: 9 to 150, then a sample to 3000;
  200 random and careless games and 100 one ahead games a level, 500 on the outliers). No level
  fell back. 167 levels (87 percent) are inside both bands as written and 188 (97 percent) inside
  the bands widened by 10 points (22d). Kept levels lean toward the lucky side of a band's edge:
  the generator judges one ahead on 16 games (one win is 6 points) and the offline search tries
  many attempts, so a rare lucky sample gets kept (a level whose one ahead share is really 23
  percent shows 0 wins in 16 with chance 0.77^16, about 1.5 percent). On average the generator's
  one ahead share is 1.3 points under QA's. Easier than meant and outside even the widened bands:
  level 70 (tier 8, lattice, one ahead 28.8 percent against 0 to 10) and level 110 (tier 10,
  jellyfish, 23.2 against 0 to 5); 9 of the 73 levels of tiers 7 and 8 are above their one ahead
  band. Inside the widened bands only: level 11 is harder than meant (tier 2, one ahead 67 percent
  against 75 to 100, so that player loses a third of its games on the first choice level), and
  levels 18 and 46 are easier (careless 35 against 0 to 25, and 19.8 against 0 to 10 with random
  at 23). A fix waits for a planned rebuild (fun-4 session 5).
- QA, the waves as built and the wrong moves forgiven: 6.9.3 ("As built") and 6.9.4.
- The second look and the peak ceiling (level-engine-dev, build/engine/p5/, 300 attempts per
  board and tier, the same seeds; fun-4 session 6). Kept attempts before, then with both rules
  and the digger look at 0 (the decided values); tiers 1 to 4 have no ceiling and the digger look
  does not reach them:

  | Tier | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
  |-|-|-|-|-|-|-|-|-|-|-|
  | Before | 125 | 66 | 194 | 93 | 84 | 134 | 49 | 67 | 52 | 89 |
  | After | 119 | 44 | 146 | 50 | 57 | 74 | 44 | 65 | 48 | 88 |
  | Change | -5% | -33% | -25% | -46% | -32% | -45% | -10% | -3% | -8% | -1% |

  Split on tier 5: the second look alone keeps 58, the ceiling alone 83; on tier 6, 122 and 84
  (bricks 47 to 15, castle 9 to 2). Boards at 0 of 300 after: house on tier 2, crane on tier 5,
  ziggurat on tier 9, so they come off those tiers (the skip rule above). Every other board keeps
  at least 1, which the offline search (up to 5000 attempts a level) turns into its levels: before
  the rules, crane kept 1 of 300 on tier 5 and still had a sixth of tier 5's levels. With a digger
  look of 48 games as well, tiers 7 to 10 would lose 11 to 27 percent instead of 1 to 10, skyline
  (tier 7) would also reach 0, and steamboat (tier 8) and jellyfish (tier 10) would fall to 1 of
  300, so the skip rule would take three more boards off the late tiers.
- Fresh check of the two rules (level-engine-dev, 91 kept levels of tiers 5 to 10 including QA's
  outliers and 12 Dailies, 200 games per player). Every share inside its band: 67 before, 68
  after (72 with a digger look). Inside the bands widened by 10 points: 87 before, 90 after (91
  of 91 with a digger look). Worst miss: 20 points before (level 70, digger 70 percent against 15
  to 50), 12.5 after (level 30, digger 47.5 against 60 to 100; 8.5 with a digger look). QA's levels
  70 and 110 go to 0 percent one ahead.
- The rebuild (level-engine-dev, build/engine/levels-p5-final/report.md). Every numbered level
  from 9 to 3000 (2992) and all 1826 hinted Dailies have a kept attempt. The hardest to find: a
  Daily on owl (tier 5) needed 4501 of the 5000 attempts, and six owl Dailies and eight catface
  levels on tier 8 needed over 2000. Owl on tier 5 is the board to watch in a later rebuild: if
  it misses, its Dailies fall back to stored levels. Make time per level on the PC, median: tier
  5 22 to 30 ms, 6 62 to 96, 7 87 to 119, 8 to 10 about 167 to 180 as before, Dailies 15 to 24
  (a phone is 3 to 5 times slower, and the next level is made in the background). Relaxed easy
  and hard are unchanged; most Relaxed medium levels changed because crane left its deal.

## 7. Unlocks

| What | When |
|-|-|
| Undo (2 free) | level 8 |
| Daily, Relaxed | level 8 cleared |
| Extra slot (2 free) | level 15 |
| Screwdriver (2 free) | level 25 |
| Oak wood, steel screws | from the start |
| Walnut wood | level 10 cleared |
| Brass screws | level 25 cleared |
| Maple wood | level 50 cleared |
| Cherry wood | level 100 cleared |
| Ebony wood | level 150 cleared |
| Copper screws | best daily streak 3 |
| Black screws | best daily streak 7 |

- "Level N cleared" means the highest level cleared reaches N. Streak unlocks use the best
  streak, so a broken streak never takes anything away. Unlocks are permanent; a progress
  reset clears them.
- If the graphic designer ships more themes, the next milestones are levels 200 and 300 and
  best streaks of 14 and 30.
- In data/tuning.json, `unlocks` lists the themes (oak and steel with `"level": 0`, meaning from
  the start; the rest with the level or best streak above), `helpers` gives each helper's first
  level and its 2 free, and `modes_open_after_level` is 8.

## 8. Tutorial levels

Levels 1 to 8, written by hand as data in data/tutorial/tutorial-1.json to tutorial-8.json.
Colors are shown as A, B, C, D: palette indices 0 to 3, which in DESIGN.md's order are red,
yellow, sky and blue. That is the order DESIGN.md picked so the first four are the most distinct
set (worst pair 0.221 in OKLab), and sky and blue also differ strongly in lightness and have
different symbols (diamond and cross). Levels 2 to 6 use only red, yellow and sky; blue first
appears in level 7. Coordinates are grid units (section 1.1).

Every one was solved by full search in my scratch model (every reachable state visited) and by
the engine's solver in src/logic, and both agree. None of them has a reachable losing state, so
a new player can only fail to get a star. No plank in a tutorial ever hangs across a screw of
its own layer, so a screw the player can tap is never drawn under a hanging plank. Lines are
UX's (UX 5.3), unchanged.

| Level | Idea | Line | Board | Queue | Tray par / par time | Fewest tray uses | Hand points at |
|-|-|-|-|-|-|-|-|
| 1 | Tap a screw | none (UX: "Tap a screw." after 8 s idle) | one bar (25, 45) to (61, 45), width 12, screws A A A | A | 2 / 30 s | 0 | the left, right, then middle screw, so the bar never swings and falls at the end |
| 2 | Screws go to their box | "Screws fly to the box of their color." | two upright bars at x 25 and x 61, screws at y 25, 45, 65: A B A and B A B | A B | 2 / 50 s | 0 | the first screw |
| 3 | The tray | "No open box? The screw waits in the tray." | three upright bars at x 19, 43, 67 (y 25 to 65), screws at y 25, 45, 65: A C B, C A C, B B A | A B C | 3 / 65 s | 0 | the C screw at (19, 45) (it goes to the tray, then jumps to C's box) |
| 4 | Covered screws | "Covered screws are stuck. Free the plank on top." | back bar (layer 1) at y 45 with A A B at x 19, 43, 67; front upright bar (layer 0) from (43, 21) to (43, 69), width 12, screws A and B, covering the middle back screw; a B disc at (67, 21) | A B | 2 / 50 s | 0 | the covered screw (wiggle), then the front bar's screws |
| 5 | A plank falls | "Take out every screw and the plank falls." | front plate (layer 0) 23 to 63 by 28 to 66 with three A screws; back bar (layer 1) at y 47 with C B B B C, the three B under the plate; a C disc at (13, 80) | A C B | 2 / 65 s | 0 | the plate's three screws |
| 6 | A plank swings | "With one screw left, a plank swings." | two front bars at y 24 and y 76 (x 25 to 61), screws A A and B B at the ends; behind each bar's middle a disc: B at (43, 24), A at (43, 76) | A B | 2 / 50 s | 0 | the right screw of the top bar (it swings down from (25, 24) and frees the B disc) |
| 7 | The box queue | "The next boxes are shown. Plan ahead." | four upright bars at x 13, 33, 53, 73, screws at y 25, 45, 65: C A D, B D A, A C B, D B C | A B C D | 1 / 85 s | 0 | none (a steady ring on the preview) |
| 8 | Undo | "Tapped the wrong one? Try Undo." | front uprights at x 25 (A top, B bottom) and x 61 (B top, A bottom), y 21 and 69; back bar (layer 1) at y 45 with C at x 25, 43, 61 (the outer two covered); D discs at (43, 21), (43, 69), (43, 84); an A disc at (73, 84) and a B disc at (13, 84) | A B C D | 1 / 85 s | 0 | none (the ring on Undo, after the helper sheet) |

- Par time for tutorials is 10 s plus 6 s per screw, rounded up to 5. Level 1 has 3 screws, so
  30 s, which also matches the "level 1 in under 30 seconds" check.
- Level 7's tray par of 1 is the point of the level: the Clean star asks the player to use the
  preview. Level 8 gives 2 Undos; using one costs the Clean star (decision 1).
- Hint lists name screws as [plank, hole] in file order (UX's `hint` field, section 9.3).
- **Phase 2 changes, and why.** Level 3's bars stand upright instead of lying flat: a flat bar
  left on its end screw swung down across the bars below it and was drawn over their free
  screws. An upright bar only ever hangs straight down or flips below its last screw. Level 5's
  C disc moved from just below the plate to the bottom left corner: the plate, left on its
  bottom screw, turned over and hung across the disc. Level 6's bars are shorter and further
  apart for the same reason. The ideas, lines, counts and par numbers are unchanged.
- Each file's `name` is the Idea column.

**Checks on the files** (from my scratch model, which counts states its own way; the engine's
solver counts fewer on the levels that use the tray, 512, 192, 4047 and 2295 for levels 3, 5, 7
and 8, but gives the same fewest tray uses and novice result on all eight):

| Level | Screws | Reachable states | Fewest tray uses | Losing states | First tap fits a box (G5) | Novice policy |
|-|-|-|-|-|-|-|
| 1 | 3 | 8 | 0 | 0 | yes | wins |
| 2 | 6 | 64 | 0 | 0 | yes | wins |
| 3 | 9 | 708 | 0 | 0 | yes | wins |
| 4 | 6 | 48 | 0 | 0 | yes | wins |
| 5 | 9 | 318 | 0 | 0 | yes | wins |
| 6 | 6 | 49 | 0 | 0 | yes | wins |
| 7 | 12 | 16191 | 0 | 0 | yes | wins |
| 8 | 12 | 8079 | 0 | 0 | yes | wins |

## 9. Data formats

docs/ARCHITECTURE.md section 3 points here for blueprints and tutorial levels. Plain JSON, no
comments, integers only (the tuning file has a few decimal seconds), coordinates in grid units
(4 du).

### 9.1 Blueprint

An example showing all four shapes (data/blueprints/ holds the real files):

```json
{
  "format": 1,
  "id": "example",
  "name": "Format example",
  "kind": "pattern",
  "board": [86, 90],
  "planks": [
    {"layer": 0, "shape": "poly", "points": [[3, 42], [43, 6], [83, 42]], "holes": [[43, 18], [29, 34], [57, 34]]},
    {"layer": 1, "shape": "bar", "path": [[68, 6], [68, 20]], "width": 10, "holes": [[68, 8], [68, 20]]},
    {"layer": 0, "shape": "disc", "center": [20, 58], "radius": 7, "holes": [[20, 58]]},
    {"layer": 2, "shape": "ring", "center": [29, 31], "radius": 17, "inner": 6, "holes": [[17, 31], [29, 19]]}
  ]
}
```

- `format` 1. `id` is lowercase letters, digits and hyphens, the same as the file name.
  `name` is for reports. `kind` is `silhouette` or `pattern`. `board` is always [86, 90].
- `planks` in any order; a screw is named [plank index, hole index] in file order.
- No colors: the generator assigns them.

### 9.2 Blueprint rules (the validator checks these)

- **B1.** `format` 1, `board` [86, 90].
- **B2.** 1 to 16 planks; layers start at 0 and have no gaps; at most 5 (0 to 4).
- **B3.** Every plank has at least one hole. The total is a multiple of 3, from 9 to 36.
- **B4.** Every hole is inside x 6 to 80, y 6 to 84.
- **B5.** Every pair of holes is at least 12 units (48 du) apart, center to center.
- **B6.** Every hole sits at least 4.5 units (18 du) inside its own plank (the 14 du head plus
  a 4 du rim of wood). Bars and ring bands are at least 10 wide.
- **B7.** Every plank lies inside the core (0 to 86 by 0 to 90) as authored.
- **B8.** Planks in the same layer do not overlap.
- **B9.** A plank with one hole is at rest: its centroid is within 0.5 units of straight below
  the hole (or on it).
- **B10.** Clear covering at the start: for every screw and every plank in front of it, d is at
  most 0 (the screw's center is under wood, so it is plainly covered) or at least 5.5 (a gap of
  at least 8 du between head and wood, so it is plainly free). Nothing in between.
- **B11.** Safe swings: for every plank with two or more holes and every one of its holes as
  pivot, in the rest pose (R16), every screw behind it has |d - 3.5| of at least 0.25 units.
  (Rest poses are fixed per plank and pivot, so this is a finite, static check.)
- **B12.** At most 24 screws free at the start; at most 3 planks over any screw.
- **B13.** The margin around R16's cutoff (ARCHITECTURE.md section 2): for every plank and every
  one of its holes as pivot, the distance r from the pivot to the centroid is below 0.25 or
  above 0.75 units, never in between, so no phone can disagree about whether it turns.

**Planks hanging below the core: a view rule, not a B14** (asked for in Phase 3 review;
approved by Bart on 21 October 2026). A plank on its last screw hangs straight below it (R16), so a long plank near the bottom hangs far below the 90 gu core: in level 40 the
weave's full width bar (86 gu long) hangs from (67, 55) down to y 122. On the base phone UX
3.2.1 leaves no room for that: the board panel is exactly the core, with 8 units (2 gu) of gap
above, below and at each side before the tray, the helper bar or the screen edge. I measured the
reach of every rest pose (BoardGeometry's `hang_outline` for every screw, the furthest vertex
outside x 0 to 86, y 0 to 90):

| Allowed reach outside the core | 1 gu | 2 gu | 15 gu (the tall phone's extra back board) | 30 gu | 45 gu |
|-|-|-|-|-|-|
| Files that fail, of 43 blueprints and 8 tutorials | 49 | 49 | 47 | 35 | 27 |

Every tutorial fails, and so would almost any picture with a long plank near the bottom (bases,
hulls, branches, rails, shelves): the worst reach is 91 gu. A data rule tight enough to keep
poses on the base phone's board would mean redrawing nearly the whole library and losing most of
its long planks, and it would still not cover the fall (planks drop off the board, R17) or the
swing's overshoot, which are drawn outside the core anyway. Below the core a plank covers
nothing (there are no screws there), so this is purely a drawing question. So the rule goes to
the view:

- **V1.** The board view draws planks (resting, hanging, swinging and falling) clipped to the
  board panel of UX 3.2.1 (on the base phone exactly the core; on taller phones the panel with
  its extra back board), and the top bar, boxes, tray and helper bar are drawn above the board
  layer. A hanging plank is cut off at the panel's edge and never covers a bar or a button.
- The logic and the rules are unchanged; the validator gets no new check.

**House rules I hold my own blueprints to** (stricter than B1 to B13, not checked by the game):
a one hole plank has its centroid exactly on the vertical through its hole (or on the hole), and
a covered screw is at least 2 units (8 du) under the wood that covers it. The Phase 1 ten keep
their shallower covered screws (fish, tree, rings, sailboat and windmill), which Bart saw at
Hard Stop 1.

### 9.3 Tutorial level

A blueprint plus play data. `kind` is `tutorial`.

```json
{
  "format": 1,
  "id": "tutorial-4",
  "name": "Covered screws",
  "kind": "tutorial",
  "board": [86, 90],
  "planks": [
    {"layer": 0, "shape": "bar", "path": [[43, 21], [43, 69]], "width": 12, "holes": [[43, 21], [43, 69]], "colors": [0, 1]},
    {"layer": 1, "shape": "bar", "path": [[19, 45], [67, 45]], "width": 10, "holes": [[19, 45], [43, 45], [67, 45]], "colors": [0, 0, 1]},
    {"layer": 0, "shape": "disc", "center": [67, 21], "radius": 6, "holes": [[67, 21]], "colors": [1]}
  ],
  "queue": [0, 1],
  "tray_par": 2,
  "par_time": 50,
  "line": "Covered screws are stuck. Free the plank on top.",
  "hint": [[1, 1], [0, 0], [0, 1]]
}
```

- `colors` lists each hole's color as a palette index (0 to 7; DESIGN.md section 3.2 has the
  order), in hole order.
- `queue` lists the boxes in order by color index; each color appears (its screws / 3) times.
- `par_time` in seconds, `tray_par` in tray uses, `line` may be "" (no line), `hint` is the
  order of screws the hand points at, as [plank, hole].
- Tutorial levels pass B1 to B13 except the 9 screw minimum (level 1 has 3, levels 2, 4 and 6
  have 6).

### 9.4 Tuning: data/tuning.json

ARCHITECTURE.md section 3.3 gives the format. Every number in it is in this document, and this
document wins if they ever differ:

| Key | Section here |
|-|-|
| `tray_size`, `open_boxes`, `box_slots`, `preview`, `tutorial_levels` | 3 |
| `tiers` (screws, colors, layers, tray uses, novice policy, covered at start) | 6.1 |
| each tier's `tray`, `peak` and `skip`, `relaxed_tray` | 6.8 (from Phase 8: 6.1) |
| each tier's `careless`, `one_ahead`, `digger`, `waves`, `far` and `first_wave` (from Phase 8) | 6.9.2, 6.9.3, 6.9.9 |
| each tier's `peak_max`, and `second_look` (fun-4 session 6) | 6.1, 6.9.1, 6.9.5 |
| `sawtooth` (`steps` and `bases` until Phase 8, `ranges` from Phase 8) | 6.3 |
| `tray_par_slack`, `par_time` | 3, 4 (S7, S8) |
| `daily`, `relaxed` | 6.6 |
| `helpers`, `gifts` | 5 |
| `unlocks`, `modes_open_after_level` | 7 |
| `recent_blueprints_excluded` | 6.4 (G7) |

## 10. The blueprint library

There are 43 blueprints in data/blueprints/: ten from Phase 1, thirty added in Phase 2 and three
added in Phase 3, each an original picture or pattern. "Suits tiers" means
`LevelCatalog.suits_tier` accepts the blueprint as authored: its screw count and layer count are
inside the tier's ranges (section 6.1), and it has enough covered screws for the tier's tray uses
(the cover rule, G8 in section 6.4). The generator's variations (a dropped plank) can reach a
neighboring tier too. The table is sorted by screws.

| Blueprint | Picture | Kind | Screws | Planks | Layers | Free at start | Covered at start | Suits tiers | Added |
|-|-|-|-|-|-|-|-|-|-|
| heart | Heart | silhouette | 9 | 2 | 2 | 9 | 0 (0%) | none | Phase 2 |
| kite | Kite | silhouette | 9 | 4 | 2 | 9 | 0 (0%) | none | Phase 2 |
| mug | Mug | silhouette | 9 | 4 | 2 | 9 | 0 (0%) | none | Phase 2 |
| mushroom | Mushroom | silhouette | 9 | 5 | 2 | 9 | 0 (0%) | none | Phase 2 |
| signpost | Signpost | silhouette | 9 | 4 | 2 | 8 | 1 (11%) | none | Phase 2 |
| flower | Flower | silhouette | 12 | 11 | 2 | 12 | 0 (0%) | none | Phase 2 |
| target | Target | pattern | 12 | 3 | 1 | 12 | 0 (0%) | none | Phase 2 |
| car | Car | silhouette | 15 | 7 | 3 | 13 | 2 (13%) | 1, 2 | Phase 2 |
| fish | Fish | silhouette | 15 | 9 | 3 | 11 | 4 (27%) | 1, 2, 3 | Phase 1 |
| house | House | silhouette | 15 | 6 | 2 | 12 | 3 (20%) | 1, 2, 3 | Phase 1 |
| sailboat | Sailboat | silhouette | 15 | 7 | 3 | 13 | 2 (13%) | 1, 2 | Phase 1 |
| snowman | Snowman | silhouette | 15 | 9 | 3 | 14 | 1 (7%) | 1, 2 | Phase 2 |
| windmill | Windmill | silhouette | 15 | 7 | 4 | 10 | 5 (33%) | 1, 2, 3 | Phase 1 |
| bridge | Bridge | silhouette | 18 | 5 | 4 | 14 | 4 (22%) | 1, 2, 3, 4, 5 | Phase 1 |
| lighthouse | Lighthouse | silhouette | 18 | 9 | 4 | 16 | 2 (11%) | 1, 2 | Phase 1 |
| owl | Owl | silhouette | 18 | 7 | 4 | 13 | 5 (28%) | 1, 2, 3, 4, 5 | Phase 2, covered more in Phase 3 |
| pagoda | Pagoda | silhouette | 18 | 9 | 4 | 15 | 3 (17%) | 1, 2, 3, 4, 5 | Phase 2 |
| rocket | Rocket | silhouette | 18 | 15 | 3 | 17 | 1 (6%) | 1, 2 | Phase 2 |
| tree | Tree | silhouette | 18 | 7 | 3 | 15 | 3 (17%) | 1, 2, 3, 4, 5 | Phase 1 |
| balloon | Hot air balloon | silhouette | 21 | 9 | 4 | 16 | 5 (24%) | 3, 4, 5, 6 | Phase 2, covered more in Phase 3 |
| barn | Barn | silhouette | 21 | 10 | 4 | 17 | 4 (19%) | 3, 4, 5 | Phase 2 |
| rings | Rings | pattern | 21 | 10 | 5 | 17 | 4 (19%) | 3, 4, 5 | Phase 1 |
| train | Train | silhouette | 21 | 10 | 3 | 16 | 5 (24%) | 3, 4, 5, 6 | Phase 2, covered more in Phase 3 |
| bricks | Brick wall | pattern | 24 | 10 | 4 | 12 | 12 (50%) | 5, 6, 7 | Phase 1 |
| butterfly | Butterfly | silhouette | 24 | 8 | 4 | 19 | 5 (21%) | 5, 6, 7 | Phase 2, covered more in Phase 3 |
| crane | Tower crane | silhouette | 24 | 8 | 5 | 21 | 3 (13%) | 5 | Phase 2 |
| weave | Weave | pattern | 24 | 8 | 3 | 20 | 4 (17%) | 5 | Phase 2 |
| castle | Castle | silhouette | 27 | 10 | 4 | 19 | 8 (30%) | 6, 7, 8, 9 | Phase 2, covered more in Phase 3 |
| crates | Crates | pattern | 27 | 9 | 5 | 19 | 8 (30%) | 6, 7, 8, 9 | Phase 2, covered more in Phase 3 |
| ladybug | Ladybug | silhouette | 27 | 11 | 4 | 17 | 10 (37%) | 6, 7, 8, 9 | Phase 3 |
| robot | Robot | silhouette | 27 | 16 | 4 | 20 | 7 (26%) | 6, 7, 8, 9 | Phase 2, covered more in Phase 3 |
| steamboat | Steamboat | silhouette | 27 | 12 | 4 | 21 | 6 (22%) | 6, 7, 8 | Phase 2, covered more in Phase 3 |
| dominoes | Dominoes | pattern | 30 | 14 | 5 | 20 | 10 (33%) | 7, 8, 9, 10 | Phase 2 |
| skyline | City skyline | silhouette | 30 | 9 | 5 | 22 | 8 (27%) | 7, 8, 9, 10 | Phase 2, rebuilt in Phase 4 |
| ziggurat | Step temple | silhouette | 30 | 5 | 5 | 21 | 9 (30%) | 7, 8, 9, 10 | Phase 2 |
| bookshelf | Bookshelf | silhouette | 33 | 16 | 4 | 16 | 17 (52%) | 8, 9, 10 | Phase 2, retuned in Phase 4 |
| catface | Cat | silhouette | 33 | 7 | 4 | 23 | 10 (30%) | 8, 9, 10 | Phase 2 |
| falling-blocks | Falling blocks | pattern | 33 | 13 | 5 | 23 | 10 (30%) | 8, 9, 10 | Phase 2 |
| ferris-wheel | Ferris wheel | silhouette | 33 | 15 | 5 | 19 | 14 (42%) | 8, 9, 10 | Phase 3 |
| jellyfish | Jellyfish | silhouette | 33 | 11 | 5 | 24 | 9 (27%) | 8, 9, 10 | Phase 2 |
| lattice | Lattice | pattern | 33 | 7 | 4 | 24 | 9 (27%) | 8, 9, 10 | Phase 1 |
| ship-wheel | Ship's wheel and lifebuoys | silhouette | 33 | 9 | 5 | 21 | 12 (36%) | 8, 9, 10 | Phase 3 |
| tiles | Tiles | pattern | 36 | 9 | 5 | 20 | 16 (44%) | 9, 10 | Phase 2 |

**How many blueprints each tier can use, as authored** (measured with `LevelCatalog.suits_tier`,
section 10.1):

| Tier | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|-|-|-|-|-|-|-|-|-|-|-|
| Before Phase 3 (with the cover rule) | 7 | 6 | 12 | 4 | 5 | 5 | 3 | 8 | 6 | 6 |
| Now | 7 | 6 | 12 | 7 | 8 | 9 | 8 | 10 | 8 | 8 |
| After the Phase 5 skips (section 6.8: skyline off tier 7; bookshelf, catface, ferris-wheel and ship-wheel off tier 8) | 7 | 6 | 12 | 7 | 8 | 9 | 7 | 6 | 8 | 8 |
| Phase 8 tiers (6.1), before the skips | 12 | 12 | 11 | 8 | 12 | 9 | 10 | 15 | 15 | 11 |
| Phase 8, after the skips (the boards each tier dealt in version 8) | 8 | 9 | 11 | 8 | 9 | 8 | 8 | 10 | 9 | 9 |
| After fun-4 session 6 (house off 2, crane off 5, ziggurat off 9; built) | 8 | 8 | 11 | 8 | 8 | 8 | 8 | 10 | 8 | 9 |

The "Suits tiers" column above is `suits_tier` as authored, before the skips, with the Phase 8
tiers of 6.1 (screws, layers 1 to 5, and the cover rule on the new `tray_uses`); "none" means the
board fits no tier and appears only in Relaxed easy (6.9.6).

G7 itself needs only two boards per tier, but the more a tier has, the longer a player goes
before seeing the same board at that tier again.

**The deal from Phase 8** (`Generator.numbered_schedule`). The numbered levels' boards are fixed
once, walking the levels in order: each level takes, among the boards its tier deals and not
used in the previous 5 levels (G7), the one used least on that tier so far, then the one used
least on any tier, then a seeded tie break. From level 100 the list repeats every 60 levels. So
each tier deals its boards in about equal shares. Measured by QA over numbered levels 9 to 3000
(docs/reviews/qa-7.md section 2, test_qa7_schedule): every tier from 5 up deals every board it
suits, and the largest single board's share of a tier is tier 5 crane 16.7 percent, tier 6
butterfly 15.8, tier 7 ziggurat 16.6, tier 8 ferris-wheel 12.5, tier 9 castle 16.6 and tier 10
falling-blocks 16.7 (from 100, a 60 level stretch has 12 levels of tiers 7, 9 and 10 for 8 or 9
boards, so one or two each, and 24 of tier 8 for 10 boards, so two or three each). Levels 9 to
60 use 24 different boards and 61 to 150 use 18. Those are version 8's numbers. After the skips of
fun-4 session 6, as built (build/engine/levels-p5-final/report.md, levels 9 to 3000): every tier
from 5 up still deals every board on its list (8, 8, 8, 10, 8 and 9 boards on tiers 5 to 10), the
largest share is 16 percent on tiers 5, 7, 9 and 10, 15 on tier 6 and 12 on tier 8, G7 holds, and
levels 9 to 60 use 22 boards. Crane is gone, and house and ziggurat are on fewer tiers. The
stored fallback pools were rebuilt too; tier 2's holds 7 levels (lighthouse made none in its
tries).
The Daily (tier 5 from Phase 8) walks a seeded order of its boards, so a board comes back every 8
days (9 in version 8). (Until Phase 8: from level 151 tiers 6 to 10 shared 20 blueprints, and the
Daily was tier 6 with 9 boards.)

### 10.1 Phase 3 changes: covering for the middle and hard tiers

Why: under the cover rule (G8), a tier that needs k tray uses only takes blueprints with at least
2k + 1 screws covered at the start, so tiers 4 to 6 needed 3 covered and tiers 7 to 10 needed 5
or 7. Robot, train and balloon had none covered and butterfly and steamboat two, so those five
suited no tier at all and the owl (one covered) only tier 3; tier 7 had only 3 boards, and hard levels repeated
boards (Hard Stop 2 bot run: levels 159, 169 and 179 were the same stored bookshelf level).

What changed (pictures in build/blueprints-p3/, before and after):

| Blueprint | Screws (was) | Covered (was) | What covers what now |
|-|-|-|-|
| castle | 27 (27) | 8 (4) | pointed roofs on both towers cover the towers' top screws; the wall rises in front of the keep and covers its two lower screws |
| crates | 27 (27) | 8 (4) | the top crate is wider and covers two screws of the crates beside it; the left and right stacks reach further and cover one each |
| robot | 27 (21) | 7 (0) | a visor and a mouth plate cover the head's two screws; the arms start under the torso; the chest panel and a belt cover three torso screws; two antennae and two ears are new |
| steamboat | 27 (24) | 6 (2) | a deck rail covers the cabin's three lower screws; a wheelhouse stands behind the cabin with one screw under it; the funnels still cover the cabin's top screws |
| ladybug (new) | 27 | 10 | the shield in front of the head covers one head screw and one body screw; the wing cases cover two body screws and, with the body, the inner screws of all six legs |
| butterfly | 24 (24) | 5 (2) | the forewings overlap the hindwings and cover one screw each; the body covers the screw where the antennae meet |
| train | 21 (21) | 5 (0) | a crate on the wagon covers two wagon screws; the coupling bar covers one screw of the engine and one of the wagon; the engine covers the chimney's lower screw |
| balloon | 21 (21) | 5 (0) | the envelope covers the tops of the two ropes; the middle stripe covers two envelope screws; a small cloud covers the sun |
| owl | 18 (18) | 5 (1) | big eyes cover one body screw each; the body covers three branch screws |
| ferris-wheel (new) | 33 | 14 | the hub covers the six inner spoke screws and the rim covers the six outer ones; the base covers both feet of the stand; eight cabins ring the wheel |
| ship-wheel (new) | 33 | 12 | the hub covers the six inner spoke screws, and the three spokes cover six of the rim's twelve; four lifebuoys fill the corners |

- The three new boards are round, so the hard tiers no longer look like rows of rectangles
  (tiles, falling blocks, cat, skyline, step temple, dominoes, lattice).
- The Ferris wheel and the ship's wheel are built alike (a hub, a rim and three spokes that cross
  in the middle) but play differently: on the Ferris wheel the rim is in front and locks the outer
  spoke screws until all six rim screws are out; on the ship's wheel the spokes are in front and
  each spoke that falls frees two rim screws.
- Robot, steamboat, castle, crates and the ladybug serve tiers 6 and 7; the Ferris wheel and the
  ship's wheel serve 8 to 10. Train, balloon, owl and butterfly stay medium boards (tiers 3 to 6):
  tiers 4 and 5 needed boards as badly as tier 7 did, and those four pictures are too small to
  hold 27 screws and stay readable.
- Every picture keeps its idea and its outline; nothing is taken from any reference game.

**How I checked.**

- The engine's validator (src/logic/blueprint_validator.gd, `bash tools/test.sh validator`)
  passes all 43 blueprints and the 8 tutorials.
- My house rules hold for all eleven boards: every covered screw is at least 2 units (8 du)
  under its wood, and every one hole plank hangs exactly on the vertical through its hole.
- B11 margin: in every rest pose of the eleven boards, no screw comes within 0.44 units (1.8
  du) of the covering threshold. The closest in the whole library was the windmill (0.32
  units) until the Phase 4 skyline (0.31, section 10.2).
- The counts above come from a scratch script that calls `LevelCatalog.suits_tier` for every
  blueprint and tier, before and after the change.

### 10.2 Phase 4 changes: skyline and bookshelf retuned

Why: with generator version 4 these two boards caused most of the fallbacks on tiers 7 and 8
(section 6.4.1). Bart approved retuning them on 21 October 2026, rather than keeping them off
those tiers.

- **skyline**, rebuilt on a wider grid (screws 14 apart across and 14 down), so every free screw
  is 7 units from the nearest edge in front of it and every covered one 7 under: nine buildings
  on five layers (was six on four), the same 30 screws and 8 covered, but the covered screws now
  sit one, two or three buildings deep instead of all behind one big block. The picture is the
  same idea: a tall tower, a thin needle, a wide block, and low buildings in front.
- **bookshelf**: the two side panels moved in front of the shelves (layer 0, the shelves layer 1),
  so they now cover the six shelf ends. A shelf only comes down after both side panels, and the
  books behind it after that. 17 screws covered instead of 11, and 16 free instead of 22. The
  picture is unchanged.

**Measured** with the real generator (`Generator._try`, version 4 with its G9 budget) on 40 seeds
per tier, building a level from that one board, percent that ran out of attempts:

| Board, tier | Before | After |
|-|-|-|
| skyline, tier 7 | 35% | 8% |
| skyline, tier 8 | 13% | 0% |
| bookshelf, tier 8 | 78% | 13% |
| bookshelf, tier 9 | 73% | 5% |
| bookshelf, tier 10 | 63% | 0% |

On the accepted tier 7 and 8 levels the novice survives a median of 12 or 13 taps. Both boards
pass the validator; skyline's closest swing comes 0.31 units from the covering threshold, the
bookshelf's 0.50; the shallowest covered screw is 3 units deep. Level-engine-dev measures the
whole gate again with generator version 5.

### 10.3 Phase 2 checks and notes (still true)

**What I checked, and how.** Every file was checked by my scratch validator (Python, outside the
repo) against B1 to B13 and my house rules (section 9.2), and drawn and looked at. B11 and B13
were checked for every plank and every hole as pivot. The engine's validator in
src/logic/blueprint_validator.gd, run headless on the same files, also passes all forty and all
eight tutorials.

- No two screws closer than 48 du anywhere in the library; the thinnest wood rim around a hole is
  18 du (B6's minimum).
- In the thirty new blueprints, every covered screw is at least 8 du under its wood and every
  one hole plank hangs exactly on the vertical through its hole. The Phase 1 ten keep their
  shallower covered screws (fish 2.8 du, tree 2.9, rings and sailboat 4.0, windmill 5.1).
- B11: in every rest pose of the new blueprints, no screw comes within 1.4 du (0.36 units) of
  the covering threshold; across the whole library the closest is 1.3 du (windmill).
- B13: the closest r to the forbidden band is 0.79 units (the car body hanging on its middle
  hole). Bars with three or more points that hang near their centroid (the kite's tail, the
  barn's Z braces) are point symmetric about their hole, so r is exactly 0 however the arcs are
  flattened.

**Changes to the Phase 1 ten.** Free screws at the start are unchanged for all ten.

- fish: the bottom fin's top edge moved up one unit, so its one hole sits on the centroid. Before,
  r was 0.667, inside B13's band.
- bricks: the four side bricks are 18 wide and centered on their holes. Before, the centroid was
  half a unit to the side of the hole: B9 allowed it, but the plank was not truly at rest.
- lattice: the middle cross bar moved to its own layer, so lattice has four layers and suits
  tiers 8 to 10. With three layers it suited no tier.

**What the engine and the tiers will find hard.**

- **Tray pressure must come from coloring.** The new dense blueprints cover 27 to 44 percent of
  their screws at the start (most of the mid ones 0 to 20). That is enough for order to matter,
  but tiers 7 to 10 ("must lose" for the novice, 2 to 5 fewest tray uses) will mostly come from
  coloring with intent: early free screws in colors late in the queue (section 6.5).
- **Search size.** Tiles (36 screws), bookshelf (33 screws on 16 planks) and the other 33 screw
  blueprints are the largest searches. They are where `max_states` will bite first.
- **A hanging plank can be drawn over a free screw of its own layer.** Same layer planks never
  cover each other (R8), but after a swing a plank can hang across another plank's screw on the
  same layer. 24 blueprints have at least one such pose (19 in Phase 2: target 12, bricks 10,
  bookshelf 8, skyline 6, sailboat 5; the Phase 3 boards add the ship's wheel 14, the Ferris
  wheel and the ladybug 10 each, and fewer in the rest); no tutorial has one. The renderer
  should draw every screw above every plank of its own layer, so the screw stays visible and
  tappable, as the rules say.
- **Hanging planks reach below the core.** Most blueprints have a pose (a long bar flipping
  under its last screw) that hangs below the bottom edge of the core. That is drawing only (UX
  3.2.1), but the board view must not clip it oddly.
- **Few planks, many holes.** Step temple has 5 planks (one with 12 holes) and the cat 7 (its
  head has 14), so those planks only swing near the end. That is fine for play, but a generator
  variation that drops such a plank removes many screws at once and leaves its tier.

## 11. Fun checklist

From the brief:

1. First minute: level 1 is cleared in under 30 seconds, with no reading.
2. Every tap answers within 100 ms, with motion and sound.
3. No dead taps: a covered screw shows what covers it.
4. Tray pressure is visible: slots fill, and there is a warning at one free slot.
5. Fair failure: every loss traces back to choices the player could see.
6. Fast retry: from a loss to playing again in under 2 seconds.
7. A plank falling is the best moment, and it looks and sounds great.
8. A box closing feels like a small win every time.
9. Breathers follow hard levels.
10. Mid game levels take 1 to 3 minutes.
11. No two levels in a row look alike.
12. From level clear to the next level in one tap.

Added by the designer:

13. Look first: nothing on the board moves and the clock waits until the first tap.
14. The first tap of a level never has to go to the tray (G5).
15. Hard means order, not hunting: at most 24 free screws, nothing more than 3 planks deep, and
    covering that is never a near miss (B10).
16. A swing that covers or uncovers a screw changes that screw's look at the tap.
17. An auto jump out of the tray reads as a chain, one screw at a time, left to right.
18. Every star is explained: the clear screen shows each star's target.
19. Helpers are a choice: no level needs one, and the bots prove it.
20. A refused tap (tray full) says why, and costs nothing.
21. Thinking wins and tapping doesn't (Phase 8): from level 11 random tapping loses
    most levels, each tier asks for one named habit (6.9.2), and each new habit is introduced
    once with one short line.

## 12. Acceptance list for QA

Walk these on Windows (tests and bots) and on the phone. Each item names how to check it.

**Rules (unit tests in tests/logic, one or more per rule)**

1. R7 to R9: covering, including E1, a ring's inner hole not covering, and same layer planks
   not covering.
2. R10: on random generated levels, every state with screws on the board has a free screw.
3. R12: destination order, including E7 and the tray's leftmost empty slot after a gap.
4. R13: the resolution order, checked by a tap that both drops a plank and closes a box.
5. R16: rest angles for E2 (0 and 180 degrees) and E3 (+90 degrees), and no turn for a disc
   held at its center.
6. R17: a fallen plank never covers.
7. R18 to R21: E4 and E5, and a queue that runs out.
8. I1: holds after every tap of 1000 generated levels played by the random bot.
9. R22 and R23: E6, and the win check coming before the loss check.
10. R25: a refused tap changes nothing and does not start the clock.
11. R26 to R29: undo after a box closes, after a plank falls, after a swing, after a cascade,
    after a loss, and five undos in a row back to the start.
12. R30 and R31: Extra slot once per attempt; Screwdriver on a covered screw; Screwdriver
    refused and not spent when there is nowhere to go; undo after Screwdriver.
13. R34: Retry gives an identical level and resets clock, tray uses and Extra slot.
13a. R36: quitting mid level and pressing Play restarts the same level from the beginning; a
    brand new install opens straight into level 1.
13b. R37: the out of room sheet shows exactly the owned, usable helpers (Undo; Extra slot if
    not used this attempt; Screwdriver if some screw fits an open box), each clears the loss,
    and the sheet never offers a purchase.
13c. R38: a helper at count 0 asks "Get and use" only after the player taps it, and never in
    Relaxed.
13d. R35a: on the progress map a cleared level replays, the next level plays, and a locked level
    plays nothing.
13e. R36a: Pause, then Settings, other menus and Back to level: the board, tray, boxes, clock
    and helpers are exactly as they were, and the clock did not run in between. Quit to title
    or starting another level restarts the paused one from the beginning next time.
13f. The rest of the queue (R4, from 5 December 2026): on a tutorial level, a numbered level, a
    Daily and a Relaxed level, at every moment the marks shown equal `level.queue` from index
    (next box + previewed boxes) to the end, in order and in their box colors: at the start,
    after each box closes, after a cascade, after Undo (each kind of R26 to R29) and after
    Retry. When that rest is empty no mark shows. Tray par, par time and the level itself are
    the same as without the marks.

**Data**

14. Every file in data/blueprints/ passes B1 to B13, and its id is its file name.
15. Every tutorial level passes B1 to B13 except the 9 screw minimum, is solvable, has no
    reachable losing state, and its fewest tray uses matches section 8 (0 for all eight).
15a. data/tuning.json loads, and every number in it matches section 9.4's sections.

**Stars and economy**

16. S2 and S6: Fast earned at exactly par, missed at par plus one second; the clock waits for
    the first action and stops in pause and dialogs.
17. S3: Clean lost by one tray use over par, and by any helper.
18. S5: a replay with more stars adds only the difference; a replay with fewer adds nothing.
19. Prices are 3, 5, 8 (from Phase 5); each helper arrives with 2 free on levels 8, 15 and 25, once only.
20. Bot data per band matches section 5 within a factor of 1.5, or the designer is told.

**Difficulty**

21. tier(N) matches section 6.3 for levels 9 to 30 and 100 to 110 (from Phase 8, its `ranges`
    table, also for 45 to 55, 70 to 80 and 95 to 105).
22. 100 generated levels per tier pass G1 to G7, and G9a on tiers 7 and 8. The report gives
    the fallback rate, the novice survival and the last tray use position per tier next to it.
22a. G8: `LevelCatalog.suits_tier` gives section 10's "Suits tiers" column for every
    blueprint, and every tier from 7 to 10 has at least 8 suitable blueprints before the Phase 5
    skips and at least 6 after them.
22b. Tray and G10: every generated level has its tier's tray (5, 5, 4, 4, 3, 3, 3, 3, 3, 3 for
    tiers 1 to 10), Relaxed levels 5 and tutorial levels 5; on tiers with a least peak of 2 or
    more no level can be solved with one slot fewer than that peak. Each tier's `skip` list keeps
    those boards out of its deal. The report gives, per range of 6.9.4, the wrong moves forgiven
    (tray minus the true least peak), least and mean: never above 6.9.4's "at most" column. From
    the rebuild of fun-4 session 6, G10c is required: every level of tiers 5 and 6 has a
    solution whose tray never holds more than 2 screws, so it forgives at least 1 (no level from
    21 to 34 at 0).
22c. Gifts: a due gift (next level 50 or 100 or higher, not yet given) is paid once on the next
    numbered level clear, a replay clear included, as a plaque in the clear screen's notes (both
    due: one note with the sum); never in Relaxed, never twice, again after a progress reset.
    On the next level the Undo and Extra slot badges count up from the old counts. Prices are 3,
    5 and 8.
22d. Phase 8, G11: on 100 generated levels per tier, a fresh run of 100 games per test player
    (6.9.1) puts at least 80 percent of levels inside their tier's bands widened by 10 points
    each way. The report gives each tier's median win shares. The 10 points are there because a
    kept level leans toward the lucky side of its band's edge (16 one ahead games, one win is 6
    points). QA 7 measured 97 percent inside the widened bands and 87 percent inside the bands as
    written; levels 70 and 110 are outside even the widened bands (one ahead 28.8 and 23.2
    percent against 0 to 10 and 0 to 5) and level 11 is inside only widened (67 against 75), see
    6.9.11. From the rebuild of fun-4 session 6 the careless and one ahead shares take the second
    look (6.9.1); the engine's fresh check of 91 levels of tiers 5 to 10 then had 90 inside the
    widened bands (87 before) and 70 and 110 at 0 percent one ahead. The 80 percent rule and the
    10 points stay.
22e. Phase 8, waves: every generated level of tiers 1 to 10 that did not fall back was colored
    by waves and proved by the solver; the report gives the planned and built wave depths and the
    leaks per level.
22f. Phase 8, schedule and boards: levels 9 to 400 follow the 6.3 `ranges` table, and every
    level in 9 to 400 that did not fall back is inside its tier's ranges in 6.1 (screws, colors,
    fewest tray uses, tray, G10). Every numbered level's and Daily's board suits its tier
    (`LevelCatalog.suits_tier`) and is not on that tier's skip list. No numbered level and no
    Daily uses heart, kite, mug, mushroom, signpost, flower, target, rocket, snowman or dominoes,
    nor (from the rebuild of fun-4 session 6) crane.
    Lighthouse and sailboat appear in numbered levels only on tier 2, which is level 11. Over
    numbered levels 9 to 3000, every tier from 5 up deals every board on its list and no board
    takes more than a quarter of a tier's levels (section 10, "The deal from Phase 8").
22g. Phase 8, Bart's complaint (random tapping wins), with at least 200 fresh games a level and
    the random player's win share reported per level and per range of 6.9.4. Levels 9 to 11 are
    the on-ramp: there the promise is the careless band (tier 1: 45 to 90, tier 2: 15 to 50
    percent), and a fresh measure may sit up to 10 points outside it, because a kept level
    leans toward the lucky side of its band's edge (on version 8 QA measures level 11, an
    owl on tier 2, at 39 to 40 percent careless over 400 to 1000 games against the generator's
    44, and 52 to 53 percent random; its outlier is now one ahead, 67 percent over 500 games
    against a band of 75 and up, 22d). From level 12, random tapping wins
    under 50 percent on every level. From level 21, it wins under 25 percent on every level and
    under 10 percent on average over each range.
22h. Phase 8, Daily and Relaxed: the Daily is an ordinary tier 5 level (6.9.6) and passes G11;
    Relaxed levels are colored by waves and are not checked against the bands; Relaxed easy can
    deal every board from 9 screws up, including the boards that 22f keeps out of numbered levels
    (dominoes and crane excepted: they have more than Relaxed easy's screws, and Relaxed medium
    and hard honor the skip lists).
22i. Phase 8, the hints table (6.9.10): for every numbered level from 9 to 3000 and every hinted
    Daily, the level made from its hint is identical (board, colors, queue, par numbers) to the
    one a full search with no table finds; no numbered level from 9 to 3000 comes from the stored
    pool; a table whose generator version or data fingerprint differs is ignored, and the levels
    are then made by the phone's own search.
22j. Phase 8, waves: tiers 1 to 5 have `first_wave` 1 and tiers 6 to 10 none (6.9.3). The report
    gives, per tier, the median tap where the last wave fired as a share of the level's screws,
    and the share of kept levels whose last wave fired after half the screws were taken (the
    tight endings figure, until G11c is built).
23. Until Phase 8: the novice policy wins every tier 1 to 3 level and loses every tier 7 to 10
    level (G4). The greedy novice bot's win rates per tier are reported next to it. From Phase
    8, G4 is reported only on tiers with bands.
24. No level shows more than 36 screws, 8 colors, 5 layers or 24 free screws at the start.
25. On every reachable state of the solver's solution path, free screws are at least 48 du
    apart (UX 7.3 test).

**Modes and unlocks**

26. Daily is tier 5 (tier 6 until Phase 8), the same for two installs on the same date and
    version, opens after level 8, and the streak follows section 6.6 (consecutive days, a
    skipped day, the clock moved back).
27. Relaxed: right tier range per choice, no stars, free unlimited Undo, the stuck sheet at a
    would be loss.
28. Each unlock in section 7 appears at its milestone and survives a restart.

**Fun checks (Gate playtests and the designer's review)**

29. Level 1 cleared in under 30 seconds by a new player, no text read.
30. From level 21, the level after each hard level (25 and 26, 30 and 31, ...) is one tier lower with the
    same tray and least peak; levels 9 to 20 climb without a breather (section 6.3). From Phase 8:
    the level after each hard level is the breather of its range (6.3): 1 tier lower after 25 and
    30, 2 lower from 35 to 99 (7 to 5, 8 to 6, 9 to 7), and 3 lower from 100 (10 to 7), and
    at the next playtest the tester names, for a few levels per range, what they had to notice
    to win; it should match the rung in 6.9.2.
31. The fun checklist in section 11, item by item, with notes.

## 13. Notes for the other roles

- **ux-designer.** Answers to your questions: helpers appear on levels 8, 15 and 25; the
  timer, pips and star bank from level 4; tutorial lines on levels 2 to 8 as in your table;
  band names Easy, Medium, Hard, Expert; unlocks in section 7; Extra slot once per attempt.
  New items for you: a refused tap needs feedback (R25), Daily and Relaxed are locked until
  level 8 (they need a short note on the title buttons), the `hint` field is in 9.3, and the out of room sheet now lists every owned, usable helper
  (R37), not only Undo.
- **level-engine-dev.** Rules R1 to R38, worked examples E1 to E7, generator rules G1 to G9,
  the novice policy, and B1 to B13 for variations. Please round turned vertices to a fixed
  precision (R17 note). Higher tiers will need coloring with intent (section 6.5). Phase 2:
  the tier layer ranges changed (6.1), covered at start is a report, not a filter, the
  sawtooth steps are indexed by (N - 1) mod 5 (6.3), and tutorials 3, 5 and 6 moved some planks
  (8). Tutorial `hint` entries are [plank, hole] in the file. Phase 3: the cover rule is written
  down as G8 and the soft step as G9 (6.4, 6.4.1); eight blueprints changed and three are new
  (10.1), so `GENERATOR_VERSION` goes to 4, the golden fingerprints are renewed, the fallback
  levels are rebuilt (tiers 7 to 10 must pass G9), and the expected table in
  tests/logic/test_validator.gd (`test_b12_shipped_blueprints_free_at_start_match_the_gdd`)
  takes its numbers from section 10's table. Phase 5: each tier's `tray` and `peak`, `relaxed_tray`, the new
  sawtooth steps and bases, G10 (no solution on a tray of least peak minus one), each tier's
  `skip` list (off the deal before G7), the `gifts`, and a budget of 3 times the base on tiers 7
  and 8 if the fallback gate needs it (section 6.8).
- **graphic-designer.** The palette needs at least 8 screw colors usable in one level. Plank
  outlines drawn by the renderer must match the logic outline (section 1.2). Please draw every
  screw above every plank of its own layer: after a swing, a plank can hang across a free screw
  of the same layer (section 10).
- **gameplay-dev, graphic-designer and ux-designer.** View rule V1 (section 9.2): planks are
  drawn clipped to the board panel and under the bars, because a hanging plank can reach up to
  91 gu outside the core (for example level 40's weave bar, down to y 122).
- **qa-tester.** Section 12, and bot reports per tier group so section 5's table can be
  checked. Phase 8: items 22d to 22h, using the four test players of 6.9.1.
- **Phase 8 (6.9).** level-engine-dev: G11, the waves coloring, `first_wave`, the `ranges`
  sawtooth and the hints table, generator version 8; the second look (G11b) and the peak ceiling
  (G10c) after fun-4 session 6; tight endings (G11c) later. ux-designer: one short line per new
  habit (6.9.8, ideas in
  docs/reviews/fun-4.md point 7), and the queue marks Bart approved on 5 December 2026 (R4,
  12 item 13f).
