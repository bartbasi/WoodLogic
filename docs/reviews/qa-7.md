# QA report 7: the Phase 8 skill ladder, measured

Reviewer: qa-tester. Date: 3 December 2026. Build: the working tree on branch `difficulty-ladder`
(measured on the working tree on top of HEAD 8ec3f0b; it is now commit 8b473bf, with my tests
uncommitted), generator version 8, with the rebuilt `src/logic/hints.json`,
the rebuilt stored levels and the per tier board count deal of the engine developer's last change.
I read GDD sections 6.1, 6.3, 6.9, 10 and 12 (the designer's new wording of 22f, 22g, 22h, 30 and
section 10) and the lead's `build/lead/FINDINGS.md`. I wrote only in `tests/bots/` and this file and
committed nothing. Every number comes from my own bots playing through the public logic API (a
`BotSession` over `PlayState`), not from the generator's own report, which I print beside them.

## 1. Verdict

**The ladder works. Phase 8 passes every item of the GDD section 12 list that Phase 8 touched, with
two Medium findings and nothing Critical or High.**

- **Bart's complaint is fixed as measured.** Random tapping used to win more than half the levels
  from 9 to 49 (version 7: 96 to 100 percent on levels 9 to 15, and 52 percent on average over 31
  to 49). Now it wins 52 to 62 percent on the on-ramp (levels 9 to 11), at most 35 percent on any
  level from 12 (level 13), at most 21 percent on any level from 21, and 0.5 to 5.8 percent on
  average over each range of 6.9.4 from 21 on. The careless player follows the same line.
- **The skill players separate.** On levels 31 to 49 the one ahead player now wins 16 percent on
  average (it won 94 percent before), on 50 to 74 it wins 8 percent (65 before), and from 75 on it
  wins 2 to 3 percent (62 and 11 before).
- **193 numbered levels measured (levels 9 to 150 all, 160 to 400 every 10th, 500 to 3000 every
  100th): all 193 were made from the hints table, none fell back, the perfect solver won all 193 with
  0 rule violations.** 167 (87 percent) sit inside both fresh bands (careless and one ahead),
  and 188 (97 percent) inside the bands widened by 10 points, above the 80 percent GDD 22d asks
  for. Re-measured with more games the worst two stay out even widened: level 70 and level 110 (finding F1).
- **All 24 suites in tests/bots are green: 172 tests passed, 0 failed** (section 2). The suites that
  were waiting for the final build pass as written.
- **Findings: 0 Critical, 0 High, 2 Medium, 4 Low, 2 notes.** F1 (the generator's 16 game one ahead
  estimate lets a few levels through that are outside their band) and F2 (the hints table is load bearing:
  without it half of the levels from 21 on become stored levels) are the ones to read.

## 2. Tests

`bash tools/test.sh bots/<suite>.gd`, one suite at a time (the folder as a whole is over the 900 second
limit of the runner). Last run, this build:

| Suite | Passed | Failed |
|-|-|-|
| test_bot_levels | 8 | 0 |
| test_bots_rules | 9 | 0 |
| test_bots_tutorials | 5 | 0 |
| test_qa4_acceptance | 10 | 0 |
| test_qa4_chaos | 3 | 0 |
| test_qa4_findings | 8 | 0 |
| test_qa4_flow | 12 | 0 |
| test_qa4_menus | 13 | 0 |
| test_qa4_modes | 10 | 0 |
| test_qa4_saves | 5 | 0 |
| test_qa5_acceptance | 4 | 0 |
| test_qa5_findings | 4 | 0 |
| test_qa5_flow | 13 | 0 |
| test_qa5_retry | 5 | 0 |
| test_qa6_defs | 7 | 0 |
| test_qa6_edges | 4 | 0 |
| test_qa6_findings | 3 | 0 |
| test_qa6_fixes | 4 | 0 |
| test_qa6_fuzz | 3 | 0 |
| test_qa6_update | 3 | 0 |
| test_qa7_schedule (new) | 12 | 0 |
| test_qa7_levels (new) | 15 | 0 |
| test_qa7_final (new) | 8 | 0 |
| test_qa7_habit (new) | 4 | 0 |
| **Total** | **172** | **0** |

Also green: `tests/bots/acceptance.gd` with `per-tier=12, g7=9-300, peaks=9-40, random-games=1` ("Every check
passed", 22 s to make and 135 s to check 120 levels, fallback rate 0 percent on every tier).

New in this round, on top of the step 1 suites:

- A fair deal check from the player's side (test_qa7_schedule): over numbered levels 9 to 3000, no
  board takes more than a quarter of any tier from 5 up. Measured: tier 5 crane 16.7 percent,
  tier 6 butterfly 15.8, tier 7 ziggurat 16.6, tier 8 ferris-wheel 12.5, tier 9 castle 16.6, tier 10
  falling-blocks 16.7 (8 to 10 boards on each tier). Levels 9 to 60 use 24 boards, 61 to 150 use 18.
- 22f is now the designer's wording: the ten boards (heart, kite, mug, mushroom, signpost, flower, target,
  rocket, snowman, dominoes) are never dealt to a numbered level or Daily (pools, schedule, levels 9 to
  1000 and 800 dailies), every board suits its tier and is off its skip list, and lighthouse and
  sailboat appear only on tier 2.
- 22g: 200 random games a level on 33 levels (9 to 150) and 200 careless games on levels 9 to 11.
- Item 30: exact breather drops (1 after 25 and 30, 2 from 35 to 99, 3 from 100).
- Tests that name level numbers (they test rules, not boards): the 22g test (levels 9 to 150), the on-ramp
  test (9, 10, 11) and determinism (9, 21, 25) in test_qa7_levels.

## 3. GDD section 12 items that Phase 8 touched

| Item | Result | Evidence |
|-|-|-|
| 15a tuning.json matches the 6.1 table | **Pass** | test_qa4_acceptance 15a reads the table (including "Boards dealt" against `suits_tier`). |
| 20 bot data per band vs section 5 | Not walked | Needs a human model; unchanged by Phase 8. |
| 21 tier by level | **Pass** | test_qa7_schedule: levels 9 to 400 and a few larger follow the `ranges` table, and the data matches the 6.3 table. |
| 22 G1 to G7 on generated levels | **Pass, smaller sample** | acceptance.gd 12 levels per tier (not 100: I cut the sample), 0 percent fallback, "Every check passed". G9a is no longer required on any tier. |
| 22a `suits_tier` and section 10 | **Pass** | test_qa4_acceptance 22a reads the updated column, "none" as an empty list. |
| 22b tray and G10 | **Pass** | test_qa5_acceptance 4/0 and test_qa7_schedule: 5,5,4,4,3,3,3,3,3,3 and least peaks. test_qa5_acceptance checks G10 on the sampled levels and on the stored levels that stand in for them (it passes now, it failed on three stored levels before the rebuild). |
| 22c gifts | **Pass** | unchanged (test_qa4/qa5/qa6 suites green). |
| 22d G11 fresh run inside bands widened by 10 points on at least 80 percent | **Pass** | 188 of 193 (97 percent) with 100 one ahead games, 200 careless games a level (section 5). By tier: 2 of 2, 0 of 1 (level 11, 63 percent one ahead against 75), 4 of 4, 5 of 5, 12 of 12, 18 of 19, 32 of 33, 39 of 40, 15 of 15, 61 of 62 for tiers 1 to 10. Tiers 1 to 4 have 12 sampled levels only (numbered levels reach them from 9 to 20). The generator's own shares are inside the bands on every kept level (test_qa7_levels). |
| 22e waves, planned and built, leaks | **Pass** | test_qa7_levels: every kept level was colored by waves, the stored walk replays in `PlayState` and wins. Report in section 8. |
| 22f schedule and boards | **Pass** | test_qa7_schedule (12/0): the tier of every level 9 to 400 follows the table; the ten banned boards are never dealt (levels 9 to 1000, 800 dailies); lighthouse and sailboat only on tier 2. test_qa7_final: no level from 9 to 400 falls back, and each is inside its tier's screws, colors, layers, fewest tray uses (G3) and tray (G1, G3 and the tray; G10 is not checked there, it is checked on the sampled levels of test_qa7_levels and in test_qa5_acceptance 22b). |
| 22g random tapping | **Pass** | Section 4. 200 games a level. |
| 22h Daily and Relaxed | **Pass** | 30 dailies are tier 5, 30 of 30 inside the widened bands; Relaxed easy deals the small boards (rocket, snowman, sailboat seen), Relaxed medium and hard do not. |
| 22i hints table | **Pass (sampled)** | test_qa7_levels and test_qa7_final: the table is loaded and has a hint for every level 9 to 3000 and a year of dailies; a hinted level is identical to the searched one on a sample (14 to 16 levels in test_qa7_levels, 5 in test_qa7_final, not every level); a stale table is ignored. See F2. |
| 22j waves, `first_wave`, report | **Pass** | `first_wave` is 1 on tiers 1 to 5 and unset on 6 to 10 (test_qa7_final). Report in section 8. |
| 26 the Daily | **Pass** | test_qa4_acceptance 26 and test_qa7_levels: tier 5, slack 1, tray 3, the same twice, three dates are three puzzles. |
| 30 breather | **Pass** | test_qa7_schedule, exact drops. 9 to 20 climb without a breather. |
| 31 fun checklist | Not mine | Part person; the playtest gate. |

## 4. Before and after

**Before** is the lead's measure of version 7 (`build/lead/before.csv`, levels 9 to 140, 100 games a
level, his own bots). **After** is mine on this build, levels 9 to 150 (100 to 150 is 51 levels;
before has 100 to 140): 200 random games, 200 careless games and 100 one ahead games a level. His
bots and mine are written separately and follow the same rules (GDD 6.9.1), so the columns agree in
kind, not game for game. The before digger column is his; I did not build a digger (too slow
through the public API), so after digger is only the generator's own number (see section 5).

| Levels | Before random | After random | Before careless | After careless | Before one ahead | After one ahead | Before digger |
|-|-|-|-|-|-|-|-|
| 9 to 11 | 100% | 56% | 100% | 52% | 100% | 88% | 100% |
| 12 to 20 | 82% | 22% | 82% | 24% | 100% | 90% | 100% |
| 21 to 30 | 39% | 6% | 42% | 5% | 84% | 36% | 91% |
| 31 to 49 | 52% | 4% | 49% | 4% | 94% | 16% | 99% |
| 50 to 74 | 4% | 2% | 3% | 2% | 65% | 8% | 73% |
| 75 to 99 | 4% | 1% | 5% | 1% | 62% | 2% | 71% |
| 100 to 150 (before 100 to 140) | 0% | 1% | 0% | 0% | 11% | 3% | 55% |

Levels where random tapping wins at least half of its 200 games:

| Levels | Before | After |
|-|-|-|
| 9 to 11 | 3 of 3 | 3 of 3 (the on-ramp, by design) |
| 12 to 20 | 8 of 9 | 0 of 9 (5 are at 25 percent or more; the highest, level 13, is 35) |
| 21 to 30 | 4 of 10 | 0 of 10 |
| 31 to 49 | 10 of 19 | 0 of 19 |
| 50 to 150 | 0 | 0 |

After, random tapping from level 21: highest 21 percent (no level at 25 percent or more); mean 5.8
percent over 21 to 30, 4.0 over 31 to 49, 2.1 over 50 to 74, 0.8 over 75 to 99, 0.5 over 100 to 150 and
0.2 over the 51 levels of the sample beyond 150. Level 11 (the first level that needs a choice,
and the same level as in the earlier build) is at 52 to 53 percent random and 39 to 40 percent careless
over 400 to 1000 games.

Per tier medians of my fresh numbers (193 levels), against the tier's bands. The generator
columns are its own report (32 careless, 16 one ahead and 16 digger games):

| Tier | Levels | Random | Careless (band) | One ahead (band) | Generator careless | Generator one ahead | Generator digger (band) | Median make time |
|-|-|-|-|-|-|-|-|-|
| 1 | 2 | 58% | 59% (45 to 90) | 100% (80 to 100) | 59% | 100% | none | 26 ms |
| 2 | 1 | 52% | 39% (15 to 50) | 63% (75 to 100) | 44% | 75% | none | 95 ms |
| 3 | 4 | 29% | 29% (5 to 35) | 92% (70 to 100) | 34% | 88% | none | 16 ms |
| 4 | 5 | 20% | 26% (0 to 25) | 100% (65 to 100) | 25% | 100% | none | 20 ms |
| 5 | 12 | 6% | 5% (0 to 10) | 40% (25 to 80) | 3% | 38% | 100% (70 to 100) | 32 ms |
| 6 | 19 | 3% | 2% (0 to 10) | 11% (0 to 35) | 0% | 0% | 100% (60 to 100) | 84 ms |
| 7 | 33 | 0% | 0% (0 to 10) | 1% (0 to 15) | 0% | 0% | 56% (25 to 90) | 198 ms |
| 8 | 40 | 0% | 0% (0 to 10) | 0% (0 to 10) | 0% | 0% | 31% (15 to 50) | 340 ms |
| 9 | 15 | 0% | 0% (0 to 5) | 1% (0 to 10) | 0% | 0% | 19% (5 to 32) | 419 ms |
| 10 | 62 | 0% | 0% (0 to 5) | 0% (0 to 5) | 0% | 0% | 0% (0 to 13) | 529 ms |

(Make times here are from the parallel run on a busy PC; the quiet serial run is in section 7.)

## 5. Bands, by my fresh measure

Inside both bands means my careless share and my one ahead share are each inside the tier's band; the
digger band is not checked (no fresh digger bot).

| Levels | Measured | Inside | Inside widened by 10 points |
|-|-|-|-|
| 9 to 11 | 3 | 2 | 2 |
| 12 to 20 | 9 | 4 | 9 |
| 21 to 30 | 10 | 7 | 9 |
| 31 to 49 | 19 | 14 | 19 |
| 50 to 74 | 25 | 19 | 23 |
| 75 to 99 | 25 | 23 | 25 |
| 100 to 150 | 51 | 48 | 50 |
| 160 to 3000 (sample) | 51 | 50 | 51 |
| **All numbered** | **193** | **167 (87%)** | **188 (97%)** |

Dailies (30, tier 5): inside both bands 19, inside widened by 10 points 30. Fresh careless mean 8.2
percent (max 19); fresh one ahead mean 40.7 percent (16 to 71); 7 are above the careless band and 4
below the one ahead band, all within 10 points.

The outliers by one ahead (100 games, then re-measured with 500 games where I list it):

| Level | Tier | Board | Band | 100 games | 500 games | Generator said |
|-|-|-|-|-|-|-|
| 70 | 8 | lattice | 0 to 10 | 30% | 28.8% | 6% |
| 110 | 10 | jellyfish | 0 to 5 | 19% | 23.2% | 0% |
| 54 | 7 | crates | 0 to 15 | 28% | 21.8% | 12% |
| 11 | 2 | owl | 75 to 100 | 63% | 67.4% | 75% |
| 25 | 6 | butterfly | 0 to 35 | 46% | 39.0% | 25% |
| 59 | 7 | ziggurat | 0 to 15 | 24% | 19.6% | 12% |
| 64 | 7 | castle | 0 to 15 | 22% | 18.8% | 12% |
| 132 | 8 | bookshelf | 0 to 10 | 14% | 16.0% | 6% |

Careless outliers: level 18 (tier 4, band 0 to 25): 35 percent over 400 games, generator 25. Level 46
(tier 5, band 0 to 10): 19.8 percent over 400 games, generator 6, and random wins 23 percent there,
the highest of any level from 21 (the limit is 25). Level 46 is an owl, one of the 9 boards of tier 5.

By my better (500 and 400 game) numbers, two levels stay outside even the widened bands: 70 and 110
(F1). Generator against fresh over all 193 levels: careless, mean difference 1.2 points
(max 10.8); one ahead, mean difference 2.9 points, fresh higher by 1.3 on average (max 23.8).

## 6. Fallbacks

**None.** All 193 sampled numbered levels (9 to 150 in full, then the 160 to 3000 sample), all 30 dailies
and the Relaxed easy and medium levels were kept attempts. The generator reported attempt 1 on every
hinted level. Relaxed hard level 6 (ferris-wheel) fell back to a stored level (allowed: Relaxed is
not held to the bands), after 4.8 s under load (F6). The stored levels themselves are version 8, in
their tiers and inside their bands (tier, version, tray, screws, colors, G3 and the G11 shares), and none is on a banned board (test_qa7_final; that test does not check G10 on them).

**Without the hints table** (my script with the `nohints` switch, levels 21 to 150 every 10th, 13
levels): 7 of 13 fall back to a stored level (levels 31, 71, 91, 101, 111, 121 and 141); the other six were found in 1, 4, 16, 27, 32 and 40
attempts. See F2.

## 7. Timing

Generation (`get_level`), numbered, from the hints table, 193 levels, serial, one process, on a PC
that was shared with other agents' Godot runs:

| Tier | Levels | Median | Max |
|-|-|-|-|
| 1 to 4 | 12 | 11 to 64 ms | 64 ms |
| 5 | 12 | 29 ms | 132 ms |
| 6 | 19 | 73 ms | 258 ms |
| 7 | 33 | 135 ms | 662 ms |
| 8 | 40 | 251 ms | 660 ms |
| 9 | 15 | 344 ms | 754 ms |
| 10 | 62 | 420 ms | 1315 ms (level 330) |

All 193: median 211 ms, 95th percentile 799 ms, max 1.3 s. Dailies: median 34 ms, max 190 ms. Relaxed
easy 8 to 29 ms, medium up to 1.3 s (tier 6 levels), hard up to 1.2 s except the 4.8 s fallback level.
Without the table: 81 ms to 1.1 s for a level (up to 40 attempts, then the stored level). `acceptance.gd`:
120 levels made in 22 s. Nothing here comes near the 4 s of the old H4 finding.

## 8. Waves (22e, 22j) and the habit lines

Last wave report (`tests/bots/qa7_waves.gd`, numbered 9 to 150, 142 kept levels): the median tap where the
last built wave fired as a share of the level's screws, and the share of levels where it fired after half
the screws were taken.

| Tier | Levels | Median last wave | Last wave after half |
|-|-|-|-|
| 1 | 2 | 27% | 0% |
| 2 | 1 | 22% | 0% |
| 3 | 4 | 67% | 50% |
| 4 | 5 | 22% | 20% |
| 5 | 12 | 22% | 33% |
| 6 | 19 | 70% | 63% |
| 7 | 33 | 63% | 61% |
| 8 | 40 | 48% | 45% |
| 9 | 15 | 48% | 47% |
| 10 | 11 | 23% | 36% |

Of the 142, 91 report leaks above 0 (a wave looser than planned) and many built fewer waves than planned
(for example "plan 3-3, built 3-0" on a tier 10 level, "plan 1-1-1, built 1-0-0" on level 11). The bands
still hold, because the solver judges the finished level, not the plan (F4).

Habit lines (GDD 6.9.8, UX 3.2.2a): test_qa7_habit (4 tests, real level scene) passes. The tiers 1, 2, 5,
6, 7, 8 and 9 show their line on their first numbered level and not again after Retry; tiers 3, 4 and 10
show none; a replay, the Daily and Relaxed show none and do not use a line up; a progress reset clears
`habit_seen`; a save from an older build without the field, and damaged values, load. test_qa5_flow
(13/0) covers the interaction with the shrink line: level 11 gets the tier 2 line, level 12 the shrink line
(once; level 13 none), level 21 the tier 5 line after the closing from 20 to 21, and level 31 the tier 5 line after the shrink line
(level 20 is only played in that closing test; its own line is not asserted).

## 9. Findings

| # | Severity | Finding |
|-|-|-|
| F1 | Medium | The G11 estimate is noisy, and the kept levels lean to the lucky side. |
| F2 | Medium | The hints table is load bearing. |
| F3 | Low | The wrong moves forgiven are fewer than the 6.9.4 table says. |
| F4 | Low | Many levels build fewer waves than planned. |
| F5 | Low | Level 11 and level 46 sit at the edge. |
| F6 | Low | Relaxed hard 6 fell back after 4.8 s. |
| N1 | Note | My bots are not the solver's players. |
| N2 | Note | Samples I cut. |

**F1 (Medium). The generator's one ahead estimate uses 16 games, and a level is kept when that sample is
low enough, so kept levels lean toward the lucky side.** A single win is 6 points at 16 games. Level
70 (tier 8, band 0 to 10 percent) was kept at 6 percent (1 win in 16) and over 500 fresh games the
one ahead player wins 28.8 percent. Level 110 (tier 10, band 0 to 5) was kept at 0 percent and is 23.2
percent over 500 games. Over the 193 levels the generator's one ahead number is below mine by 1.3
points on average. Nine of the 73 levels of tiers 7 and 8 are above their one ahead band by my 100 game
measure; of the six I re-measured with 500 games (54, 59, 64, 70, 96 and 132) all six stay above it, only 70 by more than 10 points.
The rule of 22d (80 percent inside the widened bands) holds with room (97 percent), and
the GDD already says a kept level leans to the lucky side of the band edge, so this is the known effect, bigger at
the low edge of a rung. Steps: `LevelCatalog.get_level(LevelData.NUMBERED, 110)`, then play 500 `OneAheadBot`
games through `BotRunner.play`. Expected: about the generator's 0 percent. Got: 23 percent. Cheap
fix if Bart wants it exact: a second look at a kept level with 64 or 100 games before it is accepted (the offline hints
build can afford it), or widen the top of the tier 7 to 10 one ahead bands by 10 points.

**F2 (Medium). The table is what makes most levels from 21 on exist.** The phone's own search tries 40
attempts, and without the table 7 of 13 sampled levels from 21 to 150 end as stored levels (section 6).
In test_qa7_levels 6 of 16 sampled hints are past attempt 40 (the last run prints the exact figure). The table is ignored when its generator
version or data fingerprint differs (22i, tested), so any edit of tuning.json or a blueprint without
rebuilding `src/logic/hints.json` silently turns about half the levels from 21 on into stored levels, which
are version 8 and inside their bands but few and the same for everyone. Nothing breaks (the stored
levels are solved and checked), but the difficulty and variety would drop. test_qa7_final fails if the table
is not "loaded", so a stale commit is caught by `bash tools/test.sh`; worth saying in release.md that the
table is rebuilt after any data change.

**F3 (Low). Wrong moves forgiven are fewer than the table in 6.9.4 says.** The table promises 2 wrong moves from
21 to 30 (1 on 25 and 30) and 3 from 12 to 20. `acceptance.gd` measures tray minus the true least peak:
12 to 15 mean 2.5 (min 2), 16 to 20 mean 2.4 (min 2), 21 to 30 mean 0.9 (min 0), 31 to 40 mean 0.8 (min 0).
So a level from 21 to 30 can leave no room at all for a wrong move. The 6.9.4 column is a floor of the
least peak, not the true peak, which is higher on many levels. This makes the game harder than the
table says; whether that is wanted is for Bart (his 22 October line was 2 wrong moves from 21).

**F4 (Low). The wave plan is often not fully built.** 91 of 142 kept levels report leaks, and a tier 10
level planned 3-3 built 3-0. The bands judge the finished level, so the levels are still on their rung;
the hardest endings are less common than the plans say. Tight endings (last wave after half the screws)
are 36 percent of tier 10 levels, 47 percent of tier 9, 45 percent of tier 8 and 61 to 63 percent of tiers
6 and 7, but only 20 to 33 percent on tiers 4 and 5.

**F5 (Low). Edges.** Level 11, the first choice (tier 2), has one ahead at 67 percent against a band of 75 or
more, and random at 53: a third of the games of a player who looks one tap ahead lose here. Level 46 (tier 5,
an owl) is at 19.8 percent careless against 0 to 10 and 23 percent random, the closest to the 25 percent limit of 22g.
Level 18 is 35 percent careless against 0 to 25. All three are inside the widened bands.

**F6 (Low). Relaxed hard level 6 (ferris-wheel, tier 8) fell back after 4.8 s** while the PC was loaded;
without load it should be about 1 s. Relaxed hard 5 (bookshelf, 33 screws) is won 38 percent by random
tapping and 100 percent by one ahead (Relaxed is not held to the bands).

**N1 (Note).** My careless and one ahead bots follow GDD 6.9.1 but break ties their own way, so their
numbers differ from the solver's. That is intended: it is an independent check. Digger is not played
fresh; its numbers are the generator's.

**N2 (Note). What I cut.** Numbered levels 160 to 400 every 10th and 500 to 3000 every 100th, as asked (not
every level). 12 levels a tier in `acceptance.gd` (not 100). One ahead games: 100 a level (200 for random
and careless), 500 on the outliers. Tiers 1 to 4 have 12 levels between them because only levels 9 to 20 reach
them. The hint identity check of 22i is a sample (levels from test_qa7_levels and five in test_qa7_final), not every level from 9 to 3000. The edge case hunt of QA 6 (killed app, clock changes, old saves) was not repeated; its suites
(test_qa6_edges, fuzz, update, test_qa4_saves) pass on this build.

## 10. Commands

```
bash tools/test.sh bots/<suite>.gd
bash build/qa7/measure_numbered.sh          # 9 to 150, 160 to 400 step 10, 500 to 3000 step 100
python build/qa7/analyze.py                  # before and after, bands, outliers
python build/qa7/analyze2.py                 # per tier medians and the outlier re-measures
bash build/qa7/measure_timing.sh             # make time only, serial
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=numbered --levels=9-150 --games=200 --one-games=100 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=daily --levels=0-29 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=relaxed --band=easy --levels=1-6 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_waves.gd -- --levels=9-150
godot --headless --path . -s res://tests/bots/acceptance.gd -- --per-tier=12 --g7=9-300 --peaks=9-40 --random-games=1
```

Seeds are fixed (random 20261203 plus game and level, careless 7000, one ahead 8000), so the same command
gives the same numbers. The CSVs are in `build/qa7/m/`, `build/qa7/m3/` (outlier re-measures) and
`build/qa7/m-timing-*.csv`; the lead's version 7 numbers are in `build/lead/before.csv`.

## After this report

The game designer then corrected the GDD (6.9.3, 6.9.4 "Wrong moves, at most", 6.9.11, section 10 and
items 22b, 22d, 22f and 26) after my F1, F3 and F4, so read those findings against the corrected text. Tier 5 deals 9 boards,
not 5 (my line about the owl in section 5 and F5 said 5). The lead's timing build fix and
docs/release.md now cover F2. The build is commit 8b473bf on branch difficulty-ladder; my tests are
the only uncommitted change. I did not rewrite the findings above.
