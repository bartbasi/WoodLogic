# QA report 8: the second look and the peak ceiling, measured

Reviewer: qa-tester. Date: 3 December 2026. Build: commit efe4dc4 (branch
`difficulty-ladder`; my tests and this report are the only uncommitted files), which holds the lead's rebuild: `second_look` in data/tuning.json (G11b),
`peak_max` 2 on tiers 5 and 6 (G10c), house off tier 2, crane off tier 5, ziggurat off tier 9, and a
rebuilt `src/logic/hints.json`, stored pools and golden file. My earlier work is commit 02ecbf5;
qa-7.md is the record of that build and stays as it is. I wrote only in `tests/bots/` and this file
and committed nothing. Every number is from my own bots playing through the public logic API (a
`BotSession` over `PlayState`), with the generator's own report printed beside it. The same commands
and seeds as qa-7 (section 10), so the two builds compare level for level where a level did not
change.

"Before" is the lead's version 7 measure (`build/lead/before.csv`, levels 9 to 140, his own bots).
"qa-7" is my measure of build 02ecbf5, kept in `build/qa7/02ecbf5/`. "qa-8" is this build.

## 1. Verdict

**The rebuild does what it was for. F1 and F3 are fixed, nothing got worse in a way that matters, and
I found nothing Critical or High.** Two Low findings are new (N1, N2), two Low ones carry over (F4, F6).

- **F1 (the noisy one ahead estimate): fixed in effect.** Over 500 fresh games the two levels that
  were out even when widened (level 70, one ahead 28.8 percent against 0 to 10, and level 110, 23.2
  against 0 to 5) are different levels now and sit at 0.0 percent. Fresh minus generator one ahead is
  +0.1 points on average (was +1.3), the biggest gap 16 points (was 24). Levels inside both bands:
  180 of 193 (93 percent, was 87). Inside the bands widened by 10 points: 192 of 193 (99 percent, was
  97), and with 400 and 500 game re-measures of the 20 worst levels **none is outside the widened
  bands**. Five levels are still 3 to 7 points outside their own band (section 5).
- **F3 (wrong moves forgiven): fixed.** Every level of tiers 5 and 6 sampled (26 numbered levels
  from 21 to 49 and 12 dailies, 38 in all) forgives at least 1 wrong move, measured from the player's side by a search
  with a smaller tray, not by the generator's check. The least forgiven from level 21 to 30 is now 1
  (was 0); levels 31 to 49 are at 0 only on the tier 7 levels 35, 40 and 45, as the GDD says.
- **Bart's complaint stays fixed.** Random tapping wins at most 29 percent on any level from 12 and at
  most 14 percent on any level from 21 (qa-7: 35 and 21); on average 7.3, 2.9, 1.7, 0.8 and 0.6 percent
  over the ranges 21 to 30, 31 to 49, 50 to 74, 75 to 99 and 100 to 150.
- **All 24 suites in tests/bots are green: 175 tests passed, 0 failed.** 193 numbered levels
  (9 to 150 all, 160 to 400 every 10th, 500 to 3000 every 100th) were all made from the hints table,
  none fell back, and the perfect solver won all 193 with 0 rule violations. All 30 dailies were
  made by hint and won.

## 2. Tests

`bash tools/test.sh bots/<suite>.gd`, one suite at a time (the memory was short; each suite was run
alone and the measures ran in at most 4 Godot processes at once). The record of the 175 is the last output of
each suite in `build/qa8/final/` (build/qa8/suites.txt adds up to 174, because it lists test_qa7_schedule at
13 from an earlier round; it was re-run at 14). Last run of each, this build:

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
| test_qa7_schedule | 14 | 0 |
| test_qa7_levels | 16 | 0 |
| test_qa7_final | 8 | 0 |
| test_qa7_habit | 4 | 0 |
| **Total** | **175** | **0** |

Also green: `tests/bots/acceptance.gd` with `per-tier=12, g7=9-300, peaks=9-100, random-games=1`
("Every check passed", 16 s to make and 123 s to check 120 levels, fallback 0 percent on every tier).

What changed in the tests for this build, and what each proves now:

- **22f, crane** (`QaSample.NO_NUMBERED` and test_qa7_schedule): eleven boards (heart, kite, mug,
  mushroom, signpost, flower, target, rocket, snowman, dominoes, crane) are never dealt to a
  numbered level or Daily. A new test, `crane_is_in_no_mode_at_all`, also checks that no tier and no
  Relaxed band (within its tiers) and not the Daily's pool can deal crane.
- **15a, the 6.1 table**: the columns are now found by their names. The test fails if the "Peak ceiling",
  "Skip" or "Boards dealt" column is missing, compares each tier's ceiling with `peak_max` (empty means
  none) and the boards dealt (8, 8, 11, 8, 8, 8, 8, 10, 8, 9) with a count by `suits_tier`.
- **22b, the ceiling**: test_qa7_schedule checks that `peak_max` is 2 on tiers 5 and 6 and none elsewhere
  (never below the floor or above the tray). A new test in test_qa7_levels, from the player's side:
  on every kept numbered level of tiers 5 and 6 from 21 to 49 (26 levels; 35, 40 and 45 are tier 7) and 12
  dailies (every third day from 3 December), 38 levels in all, the tray minus the true least peak (`Generator.least_peak`, searches with a
  smaller tray) is at least 1. The least found is 1. `acceptance.gd` also fails a level above its
  tier's ceiling (G10c).
- **22d, the second look**: the "measured again" check of G11 in test_qa7_levels (and the stored level
  check in test_qa7_final and `acceptance.gd`) now plays the share the way the generator does, with the
  extra games and margin of `Tuning.second_look_games` and `second_look_margin`. Before this change it
  failed on 8 of 50 shares, because a share near an edge is now judged on 160 or 80 games. A new
  schedule test reads the second look from the GDD 6.9.1 text and compares it with the data (margin 10,
  128, 64, 0).
- **22f, the fair deal** (unchanged from qa-7): from tier 5 up no board takes more than a quarter of a
  tier. Measured over levels 9 to 3000: the most used board takes 16.7 percent (bricks, tier 5), 15.8
  (butterfly, 6), 16.6 (ziggurat, 7), 12.5 (catface, 8), 16.8 (tiles, 9) and 16.7 percent
  (falling-blocks, 10), on 8, 8, 8, 10, 8 and 9 boards.

Tests that name level numbers (rules, not boards): the 22g test (levels 9 to 150), the on-ramp test (9, 10,
11) and determinism (9, 21, 25) in test_qa7_levels.

## 3. Before, qa-7 and qa-8

200 random games, 200 careless games and 100 one ahead games a level, levels 9 to 150 (100 to 150 is 51
levels; before has 100 to 140). His bots and mine follow the same rules but are separate code, so the
"before" column agrees in kind, not game for game.

| Levels | Before random | qa-7 random | qa-8 random | Before careless | qa-7 careless | qa-8 careless | Before one ahead | qa-7 one ahead | qa-8 one ahead | Before digger |
|-|-|-|-|-|-|-|-|-|-|-|
| 9 to 11 | 100% | 56% | 41% | 100% | 52% | 48% | 100% | 88% | 96% | 100% |
| 12 to 20 | 82% | 22% | 19% | 82% | 24% | 18% | 100% | 90% | 89% | 100% |
| 21 to 30 | 39% | 6% | 7% | 42% | 5% | 6% | 84% | 36% | 41% | 91% |
| 31 to 49 | 52% | 4% | 3% | 49% | 4% | 3% | 94% | 16% | 11% | 99% |
| 50 to 74 | 4% | 2% | 2% | 3% | 2% | 1% | 65% | 8% | 4% | 73% |
| 75 to 99 | 4% | 1% | 1% | 5% | 1% | 0% | 62% | 2% | 1% | 71% |
| 100 to 150 | 0% | 1% | 1% | 0% | 0% | 1% | 11% | 3% | 2% | 55% |

Levels where random tapping wins at least a quarter / at least half of its games (qa-7, then qa-8):

| Levels | qa-7 | qa-8 | Highest random win, qa-8 |
|-|-|-|-|
| 9 to 11 | 3 / 3 of 3 | 3 / 1 of 3 | 57% (level 10) |
| 12 to 20 | 5 / 0 of 9 | 2 / 0 of 9 | 29% (level 15) |
| 21 to 30 | 0 / 0 of 10 | 0 / 0 of 10 | 14% (level 24) |
| 31 to 49 | 0 / 0 of 19 | 0 / 0 of 19 | 11.5% (level 41) |
| 50 to 74 | 0 / 0 of 25 | 0 / 0 of 25 | 6.5% (level 68) |
| 75 to 99 | 0 / 0 of 25 | 0 / 0 of 25 | 6% (level 89) |
| 100 to 150 | 0 / 0 of 51 | 0 / 0 of 51 | 8% (level 121) |

Per tier medians of my fresh numbers, qa-8 (the qa-7 median in brackets), against the tier's bands. The
generator columns are its own report. Levels per tier: 2, 1, 4, 5, 12, 19, 33, 40, 15, 62.

| Tier | Random | Careless (band) | One ahead (band) | Generator careless | Generator one ahead | Generator digger (band) | Median make time |
|-|-|-|-|-|-|-|-|
| 1 | 46% (58) | 50% (59), 45 to 90 | 100% (100), 80 to 100 | 55% | 100% | none | 10 ms |
| 2 | 31% (52) | 45% (39), 15 to 50 | 87% (63), 75 to 100 | 38% | 86% | none | 18 ms |
| 3 | 16% (29) | 20% (29), 5 to 35 | 100% (92), 70 to 100 | 27% | 100% | none | 17 ms |
| 4 | 18% (20) | 15% (26), 0 to 25 | 100% (100), 65 to 100 | 12% | 100% | none | 16 ms |
| 5 | 8% (6) | 6% (5), 0 to 10 | 41% (40), 25 to 80 | 6% | 42% | 100%, 70 to 100 | 27 ms |
| 6 | 3% (3) | 3% (2), 0 to 10 | 1% (11), 0 to 35 | 2% | 0% | 100%, 60 to 100 | 72 ms |
| 7 | 0% (0) | 0% (0), 0 to 10 | 0% (1), 0 to 15 | 1% | 0% | 56%, 25 to 90 | 114 ms |
| 8 | 0% (0) | 0% (0), 0 to 10 | 0% (0), 0 to 10 | 0% | 0% | 38%, 15 to 50 | 193 ms |
| 9 | 0% (0) | 0% (0), 0 to 5 | 0% (1), 0 to 10 | 0% | 0% | 19%, 5 to 32 | 256 ms |
| 10 | 0% (0) | 0% (0), 0 to 5 | 0% (0), 0 to 5 | 0% | 0% | 0%, 0 to 13 | 230 ms |

The digger is not played fresh (too slow through the public API); its column is the generator's own.

## 4. Wrong moves forgiven, per range (F3)

Tray minus the true least peak (the fewest slots any solution needs), from `acceptance.gd` on numbered
levels 9 to 100, mean and the least of each range, with qa-7's (levels 9 to 40) beside it and the "at
most" column of GDD 6.9.4:

| Levels | Tray | At most (6.9.4) | qa-7 mean, least | qa-8 mean, least, greatest |
|-|-|-|-|-|
| 9, 10 | 5 | 5 | 4.0, 4 | 4.0, 4, 4 |
| 11 | 5 | 5 | 2.0, 2 | 3.0, 3, 3 |
| 12 to 15 | 4 | 3 | 2.5, 2 | 2.25, 2, 3 |
| 16 to 20 | 4 | 3 | 2.4, 2 | 2.0, 1, 3 |
| 21 to 30 | 3 | 2, then 1 on 25 and 30 | 0.9, **0** | 1.10, **1**, 2 |
| 31 to 49 | 3 | 2 or 1 | 0.8, **0** (31 to 40) | 0.95, 0, 1 |
| 50 to 74 | 3 | 1 | not measured | 0.64, 0, 1 |
| 75 to 99 | 3 | 1, then 0 on every fifth | not measured | 0.32, 0, 1 |
| 100 | 3 | 1 or 0 | not measured | 0.00, 0, 0 |

Never above the "at most" column. Levels 21 to 30 forgive 1 or 2 on every level, and the zeros in 31 to 49
are the three tier 7 levels (35, 40, 45), which the ceiling does not cover. The 16 to 20 least of 1 is a
level where the true least peak is 3 of a tray of 4 (it is a different level from qa-7, whose least
was 2); it is below the qa-7 least, inside the 6.9.4 "at most 3".

## 5. Bands, by my fresh measure

Inside both bands means my careless share and my one ahead share are each inside the tier's band.

| Levels | Measured | qa-7 inside | qa-8 inside | qa-7 widened by 10 | qa-8 widened by 10 |
|-|-|-|-|-|-|
| 9 to 11 | 3 | 2 | 2 | 2 | 3 |
| 12 to 20 | 9 | 4 | 7 | 9 | 9 |
| 21 to 30 | 10 | 7 | 7 | 9 | 9 |
| 31 to 49 | 19 | 14 | 17 | 19 | 19 |
| 50 to 74 | 25 | 19 | 24 | 23 | 25 |
| 75 to 99 | 25 | 23 | 25 | 25 | 25 |
| 100 to 150 | 51 | 48 | 48 | 50 | 51 |
| 160 to 3000 (sample) | 51 | 50 | 50 | 51 | 51 |
| **All numbered** | **193** | **167 (87%)** | **180 (93%)** | **188 (97%)** | **192 (99%)** |

Dailies (30, tier 5): inside both bands 22 (qa-7: 19) and inside widened by 10 points 30 of 30 (qa-7: 30).
Fresh careless mean 8.1 percent, max 18 (8.2 and 19); one ahead mean 44.8 percent, range 27 to 75 (40.7,
16 to 71); random mean 8.0, max 32 (7.8, 23). The dailies are different puzzles now, on 8 boards (balloon,
bricks, bridge, owl, pagoda, rings, tree, weave).

The one level outside the widened bands by the 100 game measure is level 25 (tier 6, butterfly, the same
level as in qa-7): one ahead 46 percent against 0 to 35; with 500 games it is 39.0, inside the widened
band, and still 4 points out of its own. Re-measured with 400 random and careless games and 500 one ahead
games, the levels outside their own band (never outside the widened bands):

| Level | Tier | Board | Player, band | 100 or 200 games | 400 or 500 games | Generator said |
|-|-|-|-|-|-|-|
| 25 | 6 | butterfly | one ahead 0 to 35 | 46% | 39.0% | 31% |
| 59 | 7 | ziggurat | one ahead 0 to 15 | 24% | 19.6% | 12% |
| 23 | 5 | pagoda | careless 0 to 10 | 18% | 17.2% | 9% |
| 390 | 10 | tiles | one ahead 0 to 5 | 11% | 6.2% | 5% |
| 22 | 5 | weave | one ahead 25 to 80 | 20% | 22.0% | 29% |

Levels 25 and 59 are the same levels as in qa-7 (same board, same numbers), so the second look did not
change them: they passed again on the longer sample (31 and 12 percent over 80 games) and a few points
below their true share. The old outliers are gone because the levels changed: level 70 is now a
ferris-wheel at 0.0 percent one ahead (was a lattice at 28.8), level 110 a jellyfish at 0.0 (was 23.2),
level 54 a steamboat at 2.8 (was 21.8), level 11 a car at 86.6 (was an owl at 67.4, below its band of 75).
Fresh minus generator over all 193 levels: careless mean -0.1 points, largest gap 15.3; one ahead mean
+0.1, largest gap 16.0 (qa-7: +0.1, 10.8; +1.3, 23.8).

Three levels sit exactly on a band edge after the 400 or 500 game measure: level 9 careless 45.2 percent
(band 45 to 90), level 17 one ahead 65.0 (band 65 to 100), level 20 careless 24.2 (band 0 to 25). That is
what a band edge with a second look produces; none is a defect.

## 6. Fallbacks

**None.** All 193 sampled numbered levels, all 30 dailies, the six Relaxed easy levels, Relaxed medium levels 1 to 4 and 6 and
Relaxed hard levels 1 to 5 were kept attempts; the generator reported one attempt made on every hinted level. Falling back to a stored level: Relaxed
hard level 6 (ferris-wheel, 2.75 s, was 4.8 s under load) and, new, Relaxed medium level 5 (steamboat,
1.1 s). Relaxed is not held to the bands, so this is allowed (F6). The stored pools are version 8, on
no banned board, in their tiers and inside their bands with the second look (test_qa7_final).

Without the hints table (my `nohints` switch, levels 21 to 150 every 10th, 13 levels): 7 of 13 fall back to
a stored level (qa-7: 7 of 13), in 40 attempts and 139 to 807 ms. This is F2, which the lead's docs/release.md
now covers (a stale table is caught by `bash tools/test.sh`).

## 7. Timing

Generation (`get_level`) from the hints table, 193 numbered levels, serial, on a PC shared with other
runs:

| Tier | Levels | qa-7 median, max | qa-8 median, max |
|-|-|-|-|
| 1 to 4 | 12 | 11 to 64 ms, 64 ms | 15 to 25 ms, 40 ms |
| 5 | 12 | 29, 132 ms | 31, 47 ms |
| 6 | 19 | 73, 258 ms | 90, 404 ms |
| 7 | 33 | 135, 662 ms | 97, 439 ms |
| 8 | 40 | 251, 660 ms | 174, 481 ms |
| 9 | 15 | 344, 754 ms | 194, 902 ms |
| 10 | 62 | 420, 1315 ms | 238, 682 ms |
| All | 193 | median 211 ms, p95 799, max 1315 | median 130 ms, p95 566, max 902 |

Dailies: median 29 ms, max 117 ms (qa-7: 34 and 190). Relaxed: easy 6 to 17 ms, medium up to 1.1 s,
hard up to 2.75 s (the fallback level). The second look and the ceiling cost little at play time: a hinted
level is still a single attempt, but that attempt plays the extra games and may run the ceiling search on the
phone. The numbers above include that cost (median 130 ms, p95 566, max 902 for numbered levels; tiers 5 and 6
median 31 and 90 ms, max 47 and 404 ms); the search for the attempt itself (the hints table) was done offline. The machine was
less busy this time, so the drop in make time is mostly the PC, not the rules; no rule made it worse.

## 8. Waves (22e, 22j)

Last wave report (`tests/bots/qa7_waves.gd`, numbered 9 to 150, 142 kept levels): median tap where the last
built wave fired as a share of the level's screws, and the share of levels where it fired after half the
screws were taken.

| Tier | Levels | Median last wave | Last wave after half |
|-|-|-|-|
| 1 | 2 | 27% | 0% |
| 2 | 1 | 27% | 0% |
| 3 | 4 | 22% | 0% |
| 4 | 5 | 38% | 20% |
| 5 | 12 | 22% | 25% |
| 6 | 19 | 59% | 53% |
| 7 | 33 | 63% | 61% |
| 8 | 40 | 56% | 57% |
| 9 | 15 | 42% | 40% |
| 10 | 11 | 48% | 45% |

96 of 142 report leaks above 0 (qa-7: 91), and many build fewer waves than planned. The habit lines
(test_qa7_habit, test_qa5_flow) pass unchanged.

## 9. What became of each qa-7 finding

| qa-7 | Then | Now |
|-|-|-|
| F1 (Medium) the G11 one ahead estimate is noisy, kept levels lean to the lucky side | Levels 70 and 110 far outside | **Fixed in effect.** Fresh minus generator one ahead +0.1 (was +1.3); no level outside the widened bands by a better measure (two before); 5 levels remain 3 to 7 points outside their own band (section 5), two of them (25, 59) unchanged from qa-7. The residual is the sample size: 80 to 160 games still has a spread of 4 to 5 points. |
| F2 (Medium) the hints table is load bearing | 7 of 13 sampled levels fall back without it | **Covered by the lead** (docs/release.md, the timing build fix). Measured again: still 7 of 13 without the table; 193 of 193 made by hint with it. |
| F3 (Low) wrong moves forgiven fewer than 6.9.4 said | 21 to 30 least 0, mean 0.9 | **Fixed.** Least 1 on 21 to 30 and on every level of tiers 5 and 6 (26 numbered levels and 12 dailies, 38 in all, checked from the player's side). |
| F4 (Low) the wave plan is often not fully built | 91 of 142 with leaks | **Open, unchanged.** 96 of 142 (section 8). The bands still hold; the plan is not what is built. |
| F5 (Low) levels on a band edge, level 11 and 46 | Level 11 owl one ahead 67 against 75; level 46 careless 19.8 against 10 | **Moved.** Level 11 is a car at 86.6, inside; level 46 a rings at 4.8 careless. The edge levels are now 9, 17 and 20 (section 5), at the edge and inside. |
| F6 (Low) Relaxed hard 6 fell back after 4.8 s | 4.8 s under load | **Open.** Still a fallback, 2.75 s; and now Relaxed medium 5 (steamboat, 1.1 s) falls back too. |

## 10. New findings

| # | Severity | Finding |
|-|-|-|
| N1 | Low | A Daily can have random tapping win about 30 percent. |
| N2 | Low | The on-ramp is a little harder and level 9 sits at the careless floor. |
| N3 | Note | The GDD said G10b in three places; the code's G10c is right. Fixed after this report. |
| N4 | Note | Levels 25 and 59 are unchanged outliers of the first look. |

**N1 (Low). One daily is won by random tapping 30.7 percent of the time.** 20261214 (tier 5, rings, 21
screws): random 30.7 percent over 1000 games, careless 13.2 (band 0 to 10; generator 6.9), one ahead 70.0.
The rule of 22g (under 25 percent from level 21) is for numbered levels, and the Daily is "an ordinary tier
5 level", so it is not a failure, but it is the weakest daily of the 30 (the next is 22 percent, 20261229).
Of the other 29 dailies, one is at 22 percent and the rest at 13 percent or less. Steps: `LevelCatalog.get_level(LevelData.DAILY,
20261214)`, then play 1000 `RandomBot` games. Not changed by the rebuild's rules; the Daily is a different
set of puzzles now (qa-7's worst was 23 percent).

**N2 (Low). The on-ramp changed with the deal.** Levels 9, 10 and 11 are now an owl, a tree and a car (before: a
fish, a bridge and an owl). Random tapping wins 34, 56 and 34 percent over 400 games (qa-7: 62, 54, 52), careless
45.2, 53.5 and 43.8 (59.5, 58, 39), one ahead 100, 100 and 86.6 (100, 100, 67). Level 9 sits
at the floor of the tier 1 band for a careless player (45.2 against 45), level 11 is at 43.8 careless in a band
of 15 to 50, and level 11 now clears its one ahead band (86.6 against 75). By GDD 22g these hold (careless within 10 points of the band). It is a
slightly harder first level than in qa-7, not a defect; it changes as the deal changes.

**N3 (Note, fixed after this report).** The GDD named the ceiling G10b in three places; the code calls it G10c (G10b
is the existing floor check). The game designer has since renamed it G10c in the GDD (and tight endings G11c;
the second look stays G11b).

**N4 (Note).** Levels 25 (tier 6, butterfly) and 59 (tier 7, ziggurat) are the same levels as in qa-7 and still
4 to 5 points outside their one ahead bands over 500 games. The second look judged them on 80 games and
passed them (31 and 12 percent). Nothing broke; the sample is still small near a band edge.

## 11. What I cut

Numbered levels 160 to 400 every 10th and 500 to 3000 every 100th, as before (not every level). 12 levels a
tier in `acceptance.gd` (not 100). One ahead games: 100 a level (200 for random and careless), 400 or 500 on
the 20 re-measured levels. Tiers 1 to 4 have 12 levels between them because only levels 9 to 20 reach them.
The wrong moves forgiven per range is measured on numbered levels 9 to 100 (acceptance.gd), and on 12 dailies
for the ceiling only. The digger is not played fresh. The QA 6 edge-case hunt was not repeated; its suites
(test_qa6_edges, fuzz, update, test_qa4_saves) pass on this build.

## 12. Commands

```
bash tools/test.sh bots/<suite>.gd
bash build/qa8/measure.sh 3                     # numbered 9 to 150, 160 to 400 step 10, 500 to 3000 step 100, 30 dailies, Relaxed (resumable)
bash build/qa8/measure3.sh 3                    # re-measure of the outliers, 400 and 500 games
python build/qa8/analyze8.py                    # before, qa-7 and qa-8 tables, bands, outliers, dailies, Relaxed
bash build/qa8/measure_timing.sh                # make time only, serial
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=numbered --levels=9-150 --games=200 --one-games=100 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=daily --levels=0-29 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=relaxed --band=easy --levels=1-6 --out=<csv>
godot --headless --path . -s res://tests/bots/qa7_waves.gd -- --levels=9-150
godot --headless --path . -s res://tests/bots/acceptance.gd -- --per-tier=12 --g7=9-300 --peaks=9-100 --random-games=1
```

Seeds are fixed (random 20261203 plus game and level, careless 7000, one ahead 8000), so the same command
gives the same numbers. The qa-8 CSVs are in `build/qa8/m/`, `build/qa8/m3/` (re-measures) and
`build/qa8/m-timing-*.csv`; qa-7's are kept in `build/qa7/02ecbf5/`; the lead's version 7 numbers are in
`build/lead/before.csv`.

## 13. Queue marks, item 13f (5 December 2026)

The build under test is d8dfc59, the commit with the queue marks work (R4 "The rest of the queue",
UX 3.2.2 and checklist 24). The new suite is `tests/bots/test_qa8_queue_marks.gd` (14 tests, a
`QaFlowCase`). It does not repeat `test_r4_*` or `tests/level/test_queue_marks.gd`, and it does not
call `PlayState.queue_rest()` or the HUD's rule to build what it expects.

**How the expected marks are worked out.** The test keeps a count of the boxes it has seen close:
every `BOX_CLOSED` in the result of a tap or a Screwdriver (a cascade counts each box), less the
boxes of an action when an Undo takes that action back (a stack, one entry per undoable action;
Extra slot is not on it, R27). The next box is entry `min(2 + closed, size)`, the two previews are
the two after it, and the expected rest is `level.queue.slice(next + 2)`. The scene is read through
its `debug_snapshot()` ("queue_rest", "queue_slide", "preview", "fixes") and the public `LevelHud`
getters (`queue_marks_drawn`, `queue_mark_rect`). A second copy of the rules (a `PlayState` I
drive in step with the scene) gives the events, and its snapshot must equal the scene's after every
action, so the scene is checked against the rule and not against itself.

**What is checked at every moment** (the scene is not in instant mode, so the slide really runs;
each moment is read twice, right after the action and again after 2 s of scene time):

- the marks in the HUD equal the expected rest, in order, as box colors (palette indices);
- the number drawn is `min(rest, 8)`, never more than 8, and none for an empty rest;
- each mark is 13 x 7 at box scale, on the line 46 units under the first preview, 16 apart, with
  the slide added, and (settled) inside the second preview's right edge;
- settled: the slide is 0, the two previews are the two entries before the rest, and previews then
  marks are exactly the boxes still to come;
- the scene's repair counter (`fixes`) stays 0, so the marks never needed the safety net;
- right after a close, mark k sits where mark k + n was (nothing jumps) and the slide starts at
  16 units per box closed.

**The moments walked** on each level: the start; after every tap and every close; after a close,
a plank that fell and a swing, each followed by an Undo and the same tap again; Extra slot;
Screwdriver (on a covered screw on level 100, asserted; on the other levels on whichever screw fits a box); five Undos in a row (asserted on every level); the win (asserted: the scene and the mirror both say WON, no mark left); Retry after the game
and Retry in the middle; a loss, then Undo after the loss (R29) and Undo on to the start (R28);
and, in a second run, Extra slot to clear the loss (asserted: the slot is taken and the state
leaves LOST). A cascade is replayed in the scene on two levels that still have marks to slide
(found on a copy of the rules, since the solver's order never makes one on these levels), then Undo
after the cascade. The two replayed are Relaxed hard (4 marks, 2 boxes closed, one slide of 32
units) and Relaxed medium (1 mark, 2 boxes closed, one slide of 16).

| Level | Boxes | Marks at the start | Result |
|---|---|---|---|
| tutorial 7 | 4 | 0, and none at any moment | pass |
| numbered 100 | 11 | 7 | pass |
| Daily 20261205 | 6 | 2 | pass |
| Relaxed easy, medium, hard (stream 1) | 6, 7, 9 | 2, 3, 5 | pass |

The model alone (no scene) was also swept: 23 levels (the 8 tutorials, numbered 9, 12, 20, 40,
100, 150, three Dailies, Relaxed 1 and 2 in each band), 4 games each (two follow the solver 85
percent of the time, two are random), with random Undo, Extra slot and Screwdriver, comparing the
rest and the previews with the rule after every action. 92 games, 615 boxes closed, 86 wins, 38
cascades, 147 Undos of an action that closed a box, losses and Undos after them: all equal.
Command: `bash tools/test.sh bots/test_qa8_queue_marks.gd`.

**Tray par, par time and the level itself.** After each walk the test checks that `level.queue`,
`tray_par` and `par_time_s` are the same as before, so playing the scene never touches them. That
the level the generator makes is the same as without the marks is the job of the golden levels test
in the full run (`tests/logic/test_golden_levels.gd`); I did not rebuild it.

**The edges.**

- Undo before the slide starts, in the middle of the slide, and a run of Undos from the middle:
  the marks go to rest at once, show the rest of the queue again, and the old slide never comes
  back (30 steps checked).
- A tap during the slide: a tap on the first and on the last mark changes no rule, shows no toast
  and does not move the slide. A tap on a screw that closes nothing leaves the slide going left.
  The slide only ever goes left and never goes below 0 (no bounce), sampled every 25 ms.
- A close during a slide adds one place (16 units) per mark that leaves the line to the slide in
  progress, and it then runs out. Found in a real solution (asserted that one exists), so it is the
  real scene and not a made up case. A tap on a screw that closes nothing adds nothing.
- Pause in the middle of the slide: the marks wait, and finish after Resume.
- A new level in the same scene after a win: tutorial 7 after level 100 (no mark, none of 100's
  colors), level 100 after a tutorial, the Daily started in the middle of level 100's slide (the
  marks start at rest and the old slide does not move them), Retry in the middle of a slide, and a
  Relaxed level after the Daily. The same through the app flow: win level 100, then play level 7
  and level 100 again.
- Screens: 320 x 568, 360 x 800, 412 x 915, 600 x 960 and the folded 840 x 720. The marks are on
  the screen, 7 of them, and follow the rule after a close.

**The slide's time.** Measured with the scene's own clock in 10 ms steps: the marks start to move
0.85 s after the tap (the screw flies, the lid closes and the box leaves first; the previews wait
for the same moment) and reach rest 0.27 s later with the ease out, to within 0.02 units, which is
the 300 ms in UX checklist 24. The test allows 0.26 to 0.34 s.

**Findings.** No bug found. Nothing Critical, High or Medium.

| No | Rating | Finding |
|---|---|---|
| Q1 | Low, not a defect | The solver's order never makes a cascade on level 100, the Daily or the Relaxed levels used here, so the cascade cases search for a sequence that does. The tests now fail if none turns up (they printed and passed before). |
| Q2 | Low, a limit of this test | Headless runs draw nothing. The test checks the colors as palette indices held by the HUD and the rectangles it would draw, not the pixels. The look (the outline against each wood theme, the 3 to 1 contrast, the wood themes) is for the developers' tests and the playtest or a screenshot run. |
| Q4 | Low, wording | docs/UX.md 3.2.2 Motion says a cascade slides "16 x the number of boxes that closed". The code slides 16 per mark that left the line, which is the same while marks remain, but when fewer marks are left than boxes closed it is less (Relaxed medium: 1 mark, 2 boxes closed, slide 16, and no mark is left to jump). The player sees no jump, so the code is right and the sentence should say "per mark that moves up" or add "at most the marks there were". My first expectation followed the UX sentence and failed on that case; the test now follows what the player sees. |
| Q3 | Low, a limit of this test | The marks were not read while the app was killed and restarted: the game keeps no mid-level state (a paused level starts over next time, 13e), so the first moment of a new run is the start, which is checked. |

Not tested, as asked: the top bar clipping "Level 100" to "Level 10", which d8dfc59 fixes.

Proof: `bash tools/test.sh bots/test_qa8_queue_marks.gd` ends `14 passed, 0 failed` (log in
`build/qa8/qm9.txt`, after the review fixes). I also ran `bash tools/test.sh bots/test_qa4_acceptance.gd` because the GDD
changed (before the review fixes): `10 passed, 0 failed`. The other suites were not rerun, as asked.
