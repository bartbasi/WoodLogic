# Fun review 4: the skill ladder (Phase 8 proposal)

Reviewer: game-designer, 3 December 2026. Material: Bart's words of 2 December 2026
(docs/playtests/feedback-2026-12.md), the lead's build/lead/FINDINGS.md and its prototype
results (g-all.csv through analyze_g.py), the draft data/tuning.json (working tree), GDD 0, 4, 5,
6 and 6.8, gate-2.md, fun-3.md and docs/LATER.md. Two small runs of my own on the lead's
prototype (build/designer/bots_d.gd and gen_d.gd, scratch; output in d1.log, d2.log and
d3.log): a fifth test player who sees the whole box queue, and a blame probe that finds the tap
that turned a winnable game into a lost one.

**APPROVE** the skill ladder (G11) and the waves coloring, with the changes below before the
numbers freeze. Points 1 to 3 matter most.

The diagnosis is right and the fix aims at the right thing. Today's rules count tray uses; the
ladder measures what a player has to notice, which is what Bart and the players are asking for.
The order of habits is the right one for this game: match, then pick the one tray tap that frees
a match, then dig two deep, then find the shortest dig, then judge between digs by what they
leave in the tray. Every one of them can be read off the board: covered screws show their color
through the wood, so a player can see what a dig will uncover.

## Ranked fixes

### 1. The top three rungs collapse into one wall, and from level 100 it is four levels in five

**Fails:** checklist 9 (breathers follow hard levels), and "escalates logically": tiers 8, 9 and
10 would not differ.

**Evidence.** The draft gives tiers 8 to 10 digger ceilings (50, 25, 13 percent) but no floors.
In the prototype a band without a floor lands at the bottom: R7 with a digger band of 20 to 60
accepted levels the digger won 40 percent of the time on average, but R8 with 0 to 30 gave 3
percent. Depth 3 waves on a 3 slot tray simply come out near 0. So tiers 8, 9 and 10 would all
be "the digger almost never wins". My blame probe on 12 R8 levels (castle, crates, ladybug,
lattice, robot, tiles; 8 digger games each): on 8 of them every lost game was decided by the
first dig, at taps 2 to 4, and was over by tap 5 to 7 of 27 to 36. On 6 of them the digger lost
all 8 games at the same tap. These are opening puzzles: fine as a hard level, a wall as a steady
diet.

With the draft's 100 on cycle (8, 9, 9, 10, 10) and the prototype's averages (tier 7 like R6,
0.63; tier 8 like R7, 0.40; tiers 9 and 10 like R8, 0.03), the digger's mean over five levels is
(0.40 + 4 x 0.03) / 5 = 0.10. Four levels in five are near certain losses for anything short of
a full plan, with no slack, forever.

**Fix.**
- Floors, so each rung is its own step: tier 8 digger 15 to 50, tier 9 digger 5 to 25, tier 10
  stays 0 to 13. With 8 digger games a 5 percent floor means "won at least once"; see point 6.
- From level 100: tiers 7, 8, 8, 9, 10 (breather, two climbs, a hard level, a very hard one),
  not 8, 9, 9, 10, 10. Mean digger share (0.63 + 2 x 0.40 + 2 x 0.03) / 5 = 0.30. Still the
  hardest stretch of the game (75 to 99 is 7, 8, 8, 8, 9), still climbing to the end, and the
  very hard level stays on every fifth (100, 105, ...).

### 2. The bands cannot see the second half of a level, so "tight endings" is not fixed yet

**Fails:** Bart's open item from Gate 2 (a level forgives in its second half), and G9's reason
for being, which the draft drops.

**Evidence.** The win shares are dominated by the first wave: in the probe the digger's lost
games ended by tap 5 to 7, so a second wave planned at tap n / 2 is never reached by the player
the band measures. A level whose late wave leaks (FINDINGS: leaks happen in most colorings,
mostly near the end) passes the same bands as one whose late wave bites. Also, a one wave plan
([1], [2], [3]) starts at tap 1, so on those levels the whole puzzle is the opening. On R6 (about
tier 7) the blame was spread from tap 2 to tap 21 and included matches taken at taps 11 to 18,
which is the shape we want.

**Fix.**
- **G11b, tight endings** (tiers 5 to 10): replay the waves walk to the start of its last wave,
  play the test players from there, and require the careless player to win at most 50 percent
  from that point on tiers 5 and 6, and the one ahead player at most 50 percent on tiers 7 to
  10. Cheap: a few more playouts from one state.
- **Wave starts:** no wave before tap 3, and a one wave plan starts at tap ceil(n / 3). Multi
  wave plans keep 1 + w x n / W, so their last wave is already at n / 2 or later.
- Report the median tap of the digger's deciding mistake per tier (the probe's number), as G9b
  reported the last tray use.

### 3. Fair failure holds; show the queue anyway, and name the one habit the ladder misses

**Fails:** nothing yet; checklist 5 (fair failure) needs watching on tiers 7 to 10.

**Evidence.**
- Cause and effect stay close: in the lost probe games the level ended 0 to 7 taps after the
  deciding mistake (3 or fewer on all but one level), so a few Undos or a fast Retry show the
  player what went wrong.
- The hidden queue is not what makes the levels hard. My fifth player is the digger with the
  whole queue in view (among equally short digs it parks the colors whose box comes soonest). On
  51 prototype levels its average win share matched the digger's: 0.62 against 0.63 on R6, 0.53
  against 0.47 on R7, 0.05 against 0.08 on R8. So the decisions that decide these levels are
  readable from the board and the two previewed boxes.
- But with more losses, more Retries, and "far" tray colors, players will memorize the queue
  from one try to the next. That is memory, not logic, and Bart asked for logic.
- On 3 of the 12 R8 levels the deciding mistake was a match (taps 3 to 9), not a tray tap:
  filling a box early brought the next box too soon, or a swing covered a screw. Every test
  player matches first, so the ladder never names this habit, yet it decides some top levels.

**Fix.**
- Recommend to Bart the docs/LATER.md idea "show the rest of the box queue as small dots" for
  Phase 8 (a readability change UX owns; no new rule; tray par already uses the full queue).
  Not a blocker: the levels are fair without it.
- Name the habit in the top rungs: "sometimes a match should wait" (which box to finish first,
  where a plank will swing). The engine can report, per level, whether the digger's deciding
  mistake was a match or a tray tap, so we see how often it happens.

### 4. The Daily should be tier 5, not tier 6

**Fails:** "the same good puzzle for everyone": the Daily opens after level 8.

**Evidence.** Tier 6 asks for the shortest dig (one ahead wins at most 35 percent). A player on
level 10 has met only rung 1, and the streak themes (copper at 3 days, black at 7) would be out
of reach for exactly the new players a daily habit is for. Tier 5 (two deep sometimes, one ahead
wins 35 to 80 percent) is hard for a newcomer but winnable with a retry, and a breather for a
level 100 player. It also forgives 2 wrong moves (peak 1) instead of 1. With the draft's screw
ranges and the cover rule, tier 5 can draw 12 boards and tier 6 only 9 (section 10's table), so
the Daily repeats a board less often.

**Fix.** `"daily": {"tier": 5, ...}`, slack +1 and Medium par as now.

### 5. Stars and par time under harder levels

**Fails:** section 5's target (a helper every 2 to 3 levels for a good player).

**Evidence.**
- Waves put the thinking in the middle of the level, where the clock runs (S6). A dig moment is
  10 to 20 seconds of thought. Tier 6 at 24 screws today gets 10 + 24 x 3.5 = 94, so 95 s, for
  2 to 4 dig moments.
- From 101 the tray par slack is 0. On top of a tray that forgives nothing, the Clean star
  would also demand the solver's exact fewest tray uses: the second cut that 6.8 already argued
  against.
- Retry is free and Fast and Clean are judged per attempt, so a player who wins on the third try
  usually wins that try cleanly and quickly. Retries cost time, not stars. Helpers are what get
  used more: Clean falls.

**Fix.**
- Par time per screw +0.5 s for every group: Easy 3.5, Medium 4.0, Hard 4.5, Expert 5.0.
  Examples: tier 3, 18 screws: 10 + 63 = 73, so 75 s (was 65); tier 6, 24 screws: 106, so
  110 s (was 95); tier 10, 33 screws: 175 s (was 160).
- Tray par slack +1 from level 31 on, with no 0 step: `[[9, 2], [31, 1]]`.
- Prices 3, 5, 8 and the gifts at 50 and 100 stay. Estimate (mix of section 5, average price
  4.75):

| Levels | Cleared | Fast | Clean | Stars a level | Per 10 levels | Helpers per 10 | One helper every |
|-|-|-|-|-|-|-|-|
| 9 to 20 | 1.00 | 0.75 | 0.65 | 2.40 | 24 | 5.1 | 2.0 levels |
| 21 to 49 | 1.00 | 0.65 | 0.50 | 2.15 | 21.5 | 4.5 | 2.2 levels |
| 50 to 99 | 1.00 | 0.55 | 0.45 | 2.00 | 20 | 4.2 | 2.4 levels |
| 100 on | 1.00 | 0.50 | 0.40 | 1.90 | 19 | 4.0 | 2.5 levels |
| a weaker player, 21 on | 1.00 | 0.35 | 0.20 | 1.55 | 15.5 | 3.3 | 3.1 levels |

  Arithmetic, last row: 1 + 0.35 + 0.20 = 1.55, 15.5 per ten, 15.5 / 4.75 = 3.3. With slack 0
  from 101, Clean there would be about 0.25 and the row 1.75 (17.5, 3.7). The opening puzzles of
  point 1 are cheapest to undo with Retry (2 to 4 taps lost), so Undo is not forced. The Phase 5
  rule stays: if the retrying bot shows a weaker player buying fewer than one helper per 5
  levels, Undo goes to 2.

### 6. Measure the bands with enough games to mean something

**Fails:** "every number" must be checkable.

**Evidence.** The prototype plays 16 careless, 16 one ahead and 8 digger games. A level whose
digger share is really 30 percent passes "at most 13 percent" (at most 1 win in 8) with chance
0.7^8 + 8 x 0.3 x 0.7^7 = 0.06 + 0.20 = 0.26. With 8 games, the floors of point 1 are 1 and 2
wins.

**Fix.** 16 digger games (a floor of 5 percent is then 1 win, 15 percent is 3), or a sequential
check that stops once the result can't land in the band. QA re-measures accepted levels with 100
games per player and reports how many sit inside their bands widened by 10 points (target: at
least 80 percent).

### 7. Teaching: one line for each new habit, at the level where it first counts

**Fails:** nothing; checklist 5 again (a player should know a new kind of loss exists).

The ideas each line must carry (UX writes the words and places them as the shrink line, shown
once at the start of that level):

| Level | Rung | Idea the line carries | Example only |
|-|-|-|-|
| 9 | 1 | from here a level can be lost: if the tray fills and nothing fits, it is over, so look first | "From here on, a full tray can end the level." |
| 11 | 2 | when nothing fits, the faint screws show what a tray tap would free: free a match | "Nothing fits? Free a screw that does." |
| 12 | 3 | the shrink line as it is ("The tray is smaller now. Every slot counts."); no second line | |
| 21 | 5 | a match can be two screws deep: count the screws on top before you dig | "Sometimes two screws must wait first." |
| 25 | 6 | when there are several ways in, take the one with the fewest tray taps | "Take the shortest way in." |
| 35 | 7 | the shortest way is not always best: prefer the dig that frees a whole box, so the tray empties | "Shortest isn't always best." |
| 50 | 8 | park screws whose boxes come next, so the tray empties in time | "Park screws whose box comes soon." |
| 75 | 9 | sometimes a match should wait: which box you finish first decides which comes next | "Sometimes a match should wait." |

Level 16 (rung 4) and 100 (rung 10) ask for no new habit and get no line. If the queue dots of
point 3 come in, the level 50 line can say "the dots show what comes next".

### 8. Relaxed and the eleven boards with nothing covered

**Agree** that Relaxed uses waves and skips the bands: it is played on 5 slots and can't be
lost, and the waves still give it a few moments of thought, which is what keeps it from being
busywork. One catch: with tiers 1 and 2 at 15 to 18 screws, heart, kite, mug, mushroom,
signpost, flower and target fit no tier at all, so they would vanish from Relaxed too, and
rocket, sailboat, snowman and lighthouse are skipped on tiers 1 and 2. **Fix:** Relaxed easy
keeps the eleven (any screw count from 9, no skip list): they are the calmest pictures we have
and Relaxed is where calm belongs. Giving them covering later is a list for docs/LATER.md (below),
not tonight.

### 9. For the record: the draft bends Bart's wrong move schedule

The draft's least peaks give, at the tightest moment: levels 25 and 30, and four of every five
levels from 32 to 49 (tiers 6 and 7), forgive 1 wrong move where Bart's schedule says 2; levels
75, 80, ... 95 (tier 9) forgive 0 where it says 1; the breathers from 101 (tier 8) forgive 1
where it says 0. It is a sawtooth around his line, and his new words ask for harder, so I support
it, but Bart should see it said plainly.

My point 1 change goes further from his line from level 100: three levels in five (tiers 7, 8, 8)
forgive 1 wrong move and two (tiers 9, 10) forgive none, where his schedule says none on every
level. I think a game that never stops needs breathers more than it needs his October count,
which was written when the tray was the only lever. If Bart prefers to stay closer to "0 from
100", the middle way is 8, 8, 9, 9, 10 with the floors of point 1 (two levels in five forgive 1 wrong
move, one more than the draft; digger mean about (2 x 0.40 + 2 x 0.12 + 0.03) / 5 = 0.21, taking
0.12 as a guess for tier 9 once it has a floor).

## The ramp I would sign

| Levels | Draft | Mine |
|-|-|-|
| 9, 10 | 1 | 1 |
| 11 | 2 | 2 |
| 12 to 15 | 3 | 3 |
| 16 to 20 | 4 | 4 |
| 21 to 30 | 5, 5, 5, 5, 6 | the same |
| 31 to 49 | 5, 6, 6, 6, 7 | the same |
| 50 to 74 | 6, 7, 7, 7, 8 | the same |
| 75 to 99 | 7, 8, 8, 8, 9 | the same |
| 100 on | 8, 9, 9, 10, 10 | 7, 8, 8, 9, 10 |

Is level 9 kind enough? Yes. "Careless wins 45 to 90 percent" means a player who matches every
time and parks at random still wins about three times in four (prototype mean 0.73), on a 5 slot
tray where losing takes several needless tray taps. A new player who looks at the faint screws
does better, and the level 9 line tells them a loss is now possible. Levels 9 to 20 climb a rung
at a time as Bart asked in October, and random tapping stops winning most levels by 11 or 12,
which is his complaint answered.

## Numbers to change in data/tuning.json (session 2)

| Key | Draft | Proposed |
|-|-|-|
| tier 8 `digger` | [0, 50] | [15, 50] |
| tier 9 `digger` | [0, 25] | [5, 25] |
| `sawtooth.ranges` from 100 | [100, [8, 9, 9, 10, 10]] | [100, [7, 8, 8, 9, 10]] |
| `daily.tier` | 6 | 5 |
| `par_time.per_screw_s` | easy 3.0, medium 3.5, hard 4.0, expert 4.5 | 3.5, 4.0, 4.5, 5.0 |
| `tray_par_slack` | [[9, 2], [31, 1], [101, 0]] | [[9, 2], [31, 1]] |

Not tuning keys (engine, for the lead): 16 digger games; no wave before tap 3, a one wave plan at
ceil(n / 3); G11b; the deciding mistake's tap and kind in the level report; Relaxed easy keeps
the eleven small boards.

## For docs/LATER.md

- Covering for the eleven flat boards (heart, kite, mug, mushroom, signpost, flower, target,
  snowman, rocket, sailboat, lighthouse): one small front plank over two or three screws each
  (a cloud over the kite, a lid on the mug, a cap on the mushroom, a bow on the heart), enough
  to carry rungs 1 and 2. Redrawing, validator and solver checks: about one session.
- A coloring that plants a "match should wait" moment on purpose (a box finished too early
  brings the wrong next box), as a later rung if players like the top levels.
- A designer view of a level's deciding moments (the blame probe as a tools/levels report).

## What was decided (session 2, 3 December 2026)

The lead took all six number changes in the table above into data/tuning.json: digger floors
on tiers 8 (15 to 50) and 9 (5 to 25), tiers 7, 8, 8, 9, 10 from level 100, the Daily at tier 5,
par time 3.5, 4.0, 4.5 and 5.0 s a screw, and tray par slack [[9, 2], [31, 1]]. Generator version
8 is built on them. Bart has not approved Phase 8 yet.

Of the engine points:

- **Done:** 16 digger games (and 32 careless, 16 one ahead), G4 and G9a reported only, Relaxed
  with waves and no bands, and Relaxed easy drawing every board from 9 screws up with no skip
  list, so the eleven flat boards live there (point 8). Numbered levels and the Daily never deal
  them.
- **Open:** G11b, tight endings (point 2). Not built tonight; every kept level keeps its walk and
  the tap where its last wave fired, so it can be added later (docs/LATER.md, with the blame
  probe report). Until then GDD 12 item 22j reports how late the last wave fires.
- **Changed by the lead, and I agree:** my wave start rule (no wave before tap 3, a one wave plan
  at a third) holds on tiers 6 to 10 only. On tiers 1 to 5 the first wave may fire once one screw
  is taken (`"first_wave": 1`). Under my rule only 0.3 to 1.6 percent of attempts on those tiers
  landed in the bands, on 1 to 4 boards per tier; with the early first wave, 2.3 to 4.6 percent
  on 6 to 8 boards. I tested the two other levers I could think of on tiers 2 (5 slots) and 4 (4
  slots), 60 attempts per board (build/designer/t2*.csv, t4*.csv): far colors and plans of four
  waves keep 0.2 to 1.9 percent without the early first wave, and add nothing with it. On boards
  of 15 to 24 screws with 4 or 5 slots, a squeeze bites only while many screws are free, which
  is at the start. Giving back part of point 2 on levels 9 to 49 is a fair price: those levels
  are short, an opening dig can be studied before the clock starts (checklist 13), the level 9
  line says "look first", and plans of two or three waves still squeeze again later. When G11b
  is built, it should apply to tier 5 too.
- **New, the hints table:** the search runs offline and the game ships which attempt to keep,
  then makes and proves that one attempt on the phone. It keeps "every level is solvable, proven
  on the phone" and removes the 63 percent fallback problem for levels 9 to 3000. No objection.
- **Skip lists:** the lead's rule (a board that keeps 0 of 300 attempts on a tier is skipped
  there) is right, with one addition: a tier keeps at least 6 boards (G7 needs only 2, but
  variety needs more, as 12 item 22a asks for tiers 7 to 10). If a skip would take a tier below
  6, it comes back to me instead. A board with a low but nonzero rate stays: the hints table pays
  for low rates offline.

Nothing in the adopted numbers needs to change now. Still for Bart: the queue dots (point 3), and
the steady state from 100 against his October schedule (point 9).

## Session 3: bands and skip lists (3 December 2026)

The 300 attempt profile (build/lead/cap/) could not give every tier 6 boards with the bands as
they were. The lead proposed three widened bands; my answers, checked on the same files:

- **Tier 4 careless 0 to 20 to 0 to 25: yes.** Kept attempts 52 to 85 of 3000, and every board
  gets a real rate. Tier 3 (5 to 35) is still a step down.
- **Tier 5 one ahead 35 to 80 to 25 to 90: yes to 25, no to 90.** The gain is all in the floor:
  25 to 80 keeps 88 of 4200 attempts, 25 to 90 keeps 91 (one more each on balloon, crane and
  tree). A top of 90 lets in levels where looking one ahead wins 9 times in 10, which is tier 4's
  rung, on the tier the Daily uses. Proposed: `"one_ahead": [25, 80]`.
- **Tier 9 digger 5 to 25 to 5 to 32: yes.** 42 to 55 kept, 9 to 10 boards. Tiers 8 (15 to 50)
  and 10 (0 to 13) are unchanged, so the three rungs still differ, and tier 9 still forgives no
  wrong move where tier 8 forgives one.
- **Skip lists: yes,** with every tier dealing 8 to 11 boards. Dominoes leaving the game is the
  one loss; for docs/LATER.md: deepen it (its 10 covered screws are each freed by one removal,
  fun-3), so it can carry tiers 7 to 10 again.

## Session 4: what QA found (3 December 2026)

Level 11 (tier 2, careless band 15 to 50) ships with a careless share of 58.8 percent over 1000
games, against the generator's 41 on 32 games: when few attempts land in a band, the kept ones
lean toward the lucky side of its edge (levels 12 and 17 measured 3 to 4 points under their
estimates). No rebuild tonight; GDD 12 item 22g now treats levels 9 to 11 as the on-ramp and
allows a fresh measure 10 points outside a band. For Bart, low priority, next version: confirm a
kept attempt with 128 more careless games whenever its 32 game share is within 10 points of a
band edge. That changes every level, so it waits for a planned rebuild.

## Session 5: QA 7 and a correction pass (3 December 2026)

QA passed every Phase 8 item (docs/reviews/qa-7.md). Its findings showed the GDD promising more
than the game does in three places, so I corrected the words. No number in data/ changed.

**What I changed in docs/GDD.md.**
- 6.9.4: the wrong moves column is now "at most" (tray minus the tier's `peak` floor), with QA's
  measured mean and least beside it, and a short reason why the waves push the true peak above
  the floor. The paragraph on Bart's schedule now says that levels 21 to 40 measure below his
  line. 6.9.2's column says "least peak (floor)".
- 6.9.3 gains an "As built" bullet (leaks, waves not built, tight endings by tier), and 6.9.5 and
  section 0 no longer say the waves spread the squeeze through every level.
- 6.9.11 gains QA's fresh band numbers and the outliers, with why kept levels lean.
- Section 10 describes the per tier deal with QA's largest shares; 6.9.6 and section 10 now say
  the Daily is tier 5 with 9 boards (they said 12 boards, and tier 6).
- Section 12: 22b reports the wrong moves forgiven; 22d states the lean with QA's numbers; 22f
  adds the fair deal check QA already runs; 26 says tier 5; 22g's level 11 example now gives the
  final build's numbers (careless 39 to 40 percent against the generator's 44, random 52 to 53,
  one ahead 67 against 75 and up). Session 4's 58.8 percent was the level 11 of an earlier build.

**Point 1, wrong moves forgiven: my recommendation.** Levels 21 to 30 that forgive no wrong move
are fair but a little steep, and not a reason to hold Phase 8. Fair, because every loss is a tray
tap the player chose with the colors in view, the generator's digger wins about 97 percent of 21
to 30 ((9 x 16 + 11) / 160 = 0.97), Retry is free and the levels are 18 to 24 screws. Steep,
because level 21 brings three new things at once (3 slots, two deep digs, and sometimes no
slack), and the one ahead player, which plays the way levels 11 to 20 taught, wins only 36
percent there. Bart's "2 wrong moves from 21" can't come back on tier 5 without losing the rung:
a depth 2 wave already holds 2 of the 3 slots, so forgiving 2 would mean depth 1 waves only,
which is the "too simple" he wrote about. In the next planned rebuild I would add a ceiling on
the true least peak of 2 on tiers 5 and 6 (as a tuning key, for example `"peak_max": 2`), so every
level from 21 to 34 and every level up to 49 except tier 7's hard levels forgives at least one
wrong move. No ceiling from tier 7 up. Before adopting it the engine should measure the keep
rate on the 300 attempt profile; if a tier drops under 6 boards or its keep rate halves, it comes
back to me.

**Point 2, the band edges: my recommendation.** Take more games before a level is kept, not wider
bands. The cause is selection on noise: the offline search tries many attempts and keeps the
first whose 16 game sample lands inside, and a level that is really at 23 percent shows 0 of 16
with chance 0.77^16, about 1.5 percent, often enough to be kept. A second look fixes that: when
a share is within 10 points of a band edge, play 64 more one ahead games (and 128 more careless
games, my session 4 point) and judge on the total. At 80 one ahead games a level at 23 percent
shows 4 wins or fewer (the 5 percent top of tier 10) far less than once in a thousand. Widening
the one ahead tops of tiers 7 to 10 by 10 points (QA's other option) would change the rungs for
every level to admit 2 levels in 193, would blur the four top rungs that point 1 kept apart, and
would not touch level 11, which is under its floor. The phone judges each hinted level in full,
so it plays the extra games too: the engine should measure that, and keep the slowest level
near QA's 1.3 seconds. Not urgent: 97 percent of levels sit inside the widened bands, and levels
70 and 110 are easier than their band, which a player meets as an unplanned breather. Level 11
is the one I would fix first, as the first level that asks for a choice.

**Where I differ.**
- With my own earlier words: session 2 said plans of two or three waves "still squeeze again
  later". QA's wave report shows that holds on 20 to 33 percent of tier 4 and 5 levels, so I
  overstated it; the GDD now says so. G11b (point 2) matters more than I thought.
- With QA, small: F3 is rated Low, and I agree for safety, but it is a broken promise in a
  number Bart chose, so I put it first for him. QA calls the owl "one of the 5 boards of tier 5";
  tier 5 deals 9 (bridge, owl, pagoda, tree, balloon, rings, bricks, crane, weave).
- With QA's F1 fix: I prefer the second look over wider bands, for the reasons above.

## Session 6: the two rules, measured (3 December 2026)

Bart read the report and said to continue. The engine built the second look and `peak_max` and
profiled them (build/engine/p5/: 300 attempts per board and tier, then 91 kept levels of tiers 5
to 10 replayed with 200 fresh games per player). My condition (a tier under 6 boards or a keep
rate halved comes back to me) was triggered, so this is my call.

**Decision.** Build both rules, without a digger look, and take three boards off:

- `"second_look": {"margin": 10, "careless": 128, "one_ahead": 64, "digger": 0}`
- tier 5 and tier 6: `"peak_max": 2`
- tier 2 `"skip": ["house", "pagoda", "rocket", "snowman"]`
- tier 5 `"skip": ["barn", "butterfly", "crane", "lighthouse", "rocket", "train"]`
- tier 9 `"skip": ["bookshelf", "catface", "dominoes", "falling-blocks", "ferris-wheel", "skyline", "ziggurat"]`

**Why.**
- **Variety is counted by zeros, not by "boards keeping 3".** The offline search has 5000
  attempts a level, and a board at 1 of 300 gets its levels: in version 8 crane kept 1 of 300 on
  tier 5 and still had a sixth of tier 5's levels. So the count that matters is boards at 0 of
  300. With the digger look at 0 there are three, house on tier 2, crane on tier 5 and ziggurat
  on tier 9 (the lead's note says ziggurat is a zero with the digger look only, but
  cap-nodig-8-9-10.csv has it at 0 too). My session 3 rule takes them off. It would also take off
  a board at 1 of 300 where the tier still deals 8 without it; there is none (tiers 2, 4, 5, 6
  and 7 have boards at 1, but each would fall to 7). Every tier deals 8 to 11 boards.
- **The ceiling: yes on both tiers.** On tier 5 it costs 1 percent and removes the 2 zero levels.
  On tier 6 it costs 37 percent (bricks 47 to 15, castle 9 to 2) but leaves no board at 0, and it
  turns 3 of 13 levels that forgave nothing into 1. The cost is offline build time, not variety.
- **The second look on careless and one ahead: yes.** With it, levels 70 and 110 go to 0 percent
  one ahead, and the two rules together take the widened fit from 87 to 90 of 91. Its price lands
  on tiers 2 to 5 (25 to 46 percent fewer kept), which deal only levels 11 to 49 and the Daily. A
  margin of 5 does not save tier 2 or tier 5, so 10 stays.
- **No digger look.** It would add 4 levels inside the bands (68 to 72 of 91) and one in the
  widened bands (90 to 91), and cut the worst miss from 12.5 to 8.5 points. For that it costs
  tiers 7 to 10 another 10 to 24 points of keep rate, puts skyline on tier 7 at 0, and drops
  steamboat on tier 8 and jellyfish on tier 10 to 1 of 300, so my rule would take three more boards
  off the late tiers. From level 100 the game cycles tiers 7 to 10 forever, so variety there is
  worth more than four levels in ninety. The miss left (level 30, digger 47.5 percent against 60
  to 100) is a hard level that is a little harder than meant.

**What it costs a player.** Crane leaves the game: it suits only tier 5, Relaxed medium honors
the skip lists, and Relaxed easy stops at 21 screws. The Daily walks 8 boards instead of 9. House
stays on tiers 1 and 3 (levels 9, 10 and 12 to 15), ziggurat on tiers 7 and 10. Wrong moves on 21
to 49 become 1 on nearly every level instead of 0 on some, still not Bart's 2 (session 5).

**For Bart, in three sentences.** The two rules work: they bring the outlier levels back to
their rung and stop any level from 21 to 34 from forgiving no wrong move, and the price is one
board (crane) and some offline build time. I left out the digger's second look, because it would
take three more boards from the levels that repeat forever for a small gain in accuracy. If he
would rather keep crane, the alternative is to ship version 8 as committed and give crane more
covering first (docs/LATER.md).

**For docs/LATER.md.** Crane: two or three more covered screws (it has 3 of 24), so it carries
tier 5 again with the second look. A second look for the digger only
where its band is wider than the margin (tiers 5 to 9), if a later profile shows it costs no
board.

**The rebuild (build/engine/levels-p5-final/report.md).** Every level from 9 to 3000 and every
hinted Daily was kept; every tier still deals all its boards (largest share 16 percent), no
sampled level forgives 0, and the closest call is an owl Daily at 4501 of 5000 attempts, so owl
on tier 5 is the board to watch. Nothing in it changes my recommendation. Names: in the code the
ceiling is G10c and the second look G11b, so tight endings, called G11b in point 2 and sessions
2 and 5, is now G11c.

**Bart, 5 December 2026:** he kept the second pass ("Yes") and approved the queue dots of point 3
("yes"); GDD R4 and 12 item 13f now hold them. What is still open from this review (tight
endings G11c, covering for crane, owl on tier 5) is in docs/LATER.md.
