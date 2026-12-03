# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name GeneratedLevel
extends RefCounted
## What LevelCatalog.get_level and Generator.make hand back (docs/ARCHITECTURE.md 4.4).
## Read-only once built, like LevelData.

var level: LevelData
## The accepted level's solve: fewest tray uses (before slack), solution, novice, trap, and the
## test players' shares its tier names.
var solve: SolveResult
## How many tries it took: varied boards rejected by the blueprint rules plus colorings solved
## (version 7's path), or attempts made (version 8's, see Generator.attempt).
var attempts: int = 0
## Version 8: the index of the attempt that was kept (Generator.attempt(plan, attempt) makes it
## again), or -1 (version 7's path, a fallback, or a stopped make).
var attempt: int = -1
## True if no try was accepted and a stored fallback level was used (G7 does not apply then).
var fell_back: bool = false
## Version 8: the hints table's hint for the level (LevelHints; NONE if it had none), and whether
## the level is the hinted attempt, made alone. A level with a hint that was not kept was
## searched for instead (by_hint false); one with NOT_FOUND is the stored level, unsearched.
var hint: int = LevelHints.NONE
var by_hint: bool = false
## True if the make was stopped (GenerationStop): level and solve are then null, and nothing
## may be shown.
var stopped: bool = false
## Wall-clock milliseconds, for reports only.
var gen_ms: int = 0
## For reports: how the board was varied ("mirror shift 2,-1 swap 1-2 drop 4" and so on).
var variation: String = ""
## For reports: the coloring pressure of the accepted try (see Generator._color), or -1.
var pressure: int = -1
## For reports (version 8): the wave plan and what the walk built (see Generator._wave_text).
var waves: String = ""
## Version 8, kept for a later check of how a level ends: the coloring's walk (WaveColoring.order,
## screw indices of the level in tap order, a solution) and how many screws it had taken when its
## last built wave fired (-1 if none was built). Empty and -1 for a fallback or version 7's path.
var walk := PackedInt32Array()
var last_wave_at: int = -1
## For reports: the sum of states over every search this level took.
var total_states: int = 0
## For reports: why tries were turned down. Boards: the blueprint rules or the tier's screws
## and layers (G1, G2). Colorings: no screw free at the start fits an open box (G5), or no
## queue. Stuck: the waves coloring's walk got stuck (version 8). Before the search: the novice
## result is wrong for the tier (G4) or the novice is out too soon (G9a). Searches: stopped at
## max_states, no solution within the tray use cap (or none at all), too few tray uses (G3), a
## peak tray load below the tier's (G10, or not proven within the budget), or the solution's
## tray uses all come in the first third (G9b). The G9 counts are only where the tier requires
## the rule (Generator.SURVIVAL_TIERS and LATE_TRAY_TIERS). G11 (version 8): per test player
## (index Solver.CARELESS, ONE_AHEAD, DIGGER), attempts it won too often for its band (band_high)
## or too rarely (band_low).
var rejected_boards: int = 0
var rejected_colorings: int = 0
var stuck: int = 0
var over_budget: int = 0
var over_cap: int = 0
var too_easy: int = 0
var novice_wrong: int = 0
var short_survival: int = 0
var early_tray: int = 0
var low_peak: int = 0
var peak_unknown: int = 0
## G10c: no solution keeps the tray within the tier's peak_max (or that search stopped).
var high_peak: int = 0
var band_high := PackedInt32Array([0, 0, 0])
var band_low := PackedInt32Array([0, 0, 0])


## The names of the reasons reason_counts counts, in its order.
const REASONS: Array[String] = ["boards", "colorings", "stuck", "budget", "cap", "easy", "novice", "survival", "peak", "peak not proven", "peak over ceiling", "early tray", "careless high", "careless low", "one ahead high", "one ahead low", "digger high", "digger low"]


## How many tries each reason turned down, in the order of REASONS.
func reason_counts() -> PackedInt32Array:
	return PackedInt32Array([rejected_boards, rejected_colorings, stuck, over_budget, over_cap, too_easy, novice_wrong, short_survival, low_peak, peak_unknown, high_peak, early_tray, band_high[0], band_low[0], band_high[1], band_low[1], band_high[2], band_low[2]])


## The reasons that turned down at least one try, with their counts ("none" if there are none).
func rejections() -> String:
	var counts := reason_counts()
	var parts := PackedStringArray()
	for i: int in counts.size():
		if counts[i] > 0:
			parts.append("%s %d" % [REASONS[i], counts[i]])
	return ", ".join(parts) if not parts.is_empty() else "none"


## For the fallback: the solved try that came nearest the tier, its solve and its variation, and
## (version 8) 0 once an attempt is kept there, else -1 (see Generator._keep_closest).
var closest: LevelData
var closest_solve: SolveResult
var closest_variation: String = ""
var closest_rank: int = -1
