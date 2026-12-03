# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name QaSample
extends RefCounted
## Levels for the Phase 8 suites (test_qa7_*), made once per run. Making a level takes 0.5 to
## 5 s, and every test of a suite wants the same few, so the generator output is kept here
## (a static dictionary, plain data only). Only the public LevelCatalog API is used.

## The eleven boards with nothing (or almost nothing) covered (GDD 6.9.6). They carry no wave, so
## no numbered level or Daily deals them, and Relaxed easy may.
const FLAT_BOARDS: Array[String] = ["heart", "kite", "mug", "mushroom", "signpost", "flower", "target", "snowman", "rocket", "sailboat", "lighthouse"]

## The eleven boards no numbered level and no Daily may use (GDD 12 item 22f; crane since fun-4
## session 6).
const NO_NUMBERED: Array[String] = ["heart", "kite", "mug", "mushroom", "signpost", "flower", "target", "rocket", "snowman", "dominoes", "crane"]

## Two boards numbered levels may deal only on tier 2, which is level 11 (22f).
const TIER_2_ONLY: Array[String] = ["lighthouse", "sailboat"]

static var _made: Dictionary = {}


## Whether a level's board is one 22f allows for a numbered level or a Daily of its tier.
static func board_allowed(level: LevelData) -> bool:
	if NO_NUMBERED.has(level.blueprint_id):
		return false
	if TIER_2_ONLY.has(level.blueprint_id):
		return level.tier == 2
	return true


## The numbered levels the random and careless measures of 22g are taken on: every level of the
## on-ramp and the 12 to 20 climb, then a few from each range of GDD 6.9.4.
static func ladder_numbers() -> Array[int]:
	return [9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 25, 26, 30, 31, 35, 36, 49, 50, 55, 60, 74, 75, 80, 90, 99, 100, 105, 125, 150]


## The level (made at most once per run).
static func level(kind: int, number: int, band: String = "") -> GeneratedLevel:
	var key := LevelPrefetcher.key_for(kind, number, band)
	if not _made.has(key):
		_made[key] = LevelCatalog.get_level(kind, number, band)
	return _made[key]


## A spread of numbered levels, two for every tier the schedule deals before level 400: the first
## level of the tier, and the first of it from level 40 on (or its second level if it has none
## that late). Read from Tuning, so it follows the schedule wherever it goes.
static func numbered_numbers() -> Array[int]:
	var out: Array[int] = []
	for t: int in range(1, Tuning.tiers.size() + 1):
		var matching: Array[int] = []
		for n: int in range(Tuning.tutorial_levels + 1, 400):
			if Tuning.tier_for_level(n) == t:
				matching.append(n)
		if matching.is_empty():
			continue
		var later := -1
		for n: int in matching:
			if n >= 40:
				later = n
				break
		if later < 0 and matching.size() > 1:
			later = matching[1]
		for n: int in [matching[0], later]:
			if n >= 0 and not out.has(n):
				out.append(n)
	return out


## A few dates for the Daily (yyyymmdd), the same on every run.
static func daily_dates() -> Array[int]:
	return [20261203, 20270115, 20270630]


## Whether a level is a kept attempt: a level, not stopped, not a stored fallback.
static func kept(g: GeneratedLevel) -> bool:
	return g != null and g.level != null and not g.fell_back and not g.stopped


## "numbered:21" and so on, for messages.
static func where(kind: int, number: int, band: String = "") -> String:
	return LevelPrefetcher.key_for(kind, number, band)


## The share of games a test player won, from a solve (the careless one is one minus the trap), or
## -1.0 when it was not measured.
static func reported_share(solve: SolveResult, player: int) -> float:
	match player:
		Solver.CARELESS:
			return 1.0 - solve.trap
		Solver.ONE_AHEAD:
			return solve.one_ahead
		Solver.DIGGER:
			return solve.digger
	return -1.0
