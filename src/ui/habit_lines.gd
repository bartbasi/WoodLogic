# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name HabitLines
extends RefCounted
## The one time habit lines (docs/UX.md 3.2.2a), one table from a level's tier to its line.
## Tiers 3, 4 and 10 have none (tier 3 has the shrink line, tiers 4 and 10 no new habit).

const MAX_CHARS := 56
## Seconds the line stays at least (the shrink line keeps the scene's own 2.5).
const MIN_SECONDS := 3.5

const LINES := {
	1: "A full tray ends the level. Look before you tap.",
	2: "Nothing fits? Check the covered screws for a match.",
	5: "A match can be two screws deep. Count before you dig.",
	6: "Look for the dig that uses the tray least.",
	7: "The shortest dig isn't always best. Try to fill a box.",
	8: "Let the tray hold screws whose box comes next.",
	9: "Sometimes a match should wait. Check the next box.",
}


## The tier of the line to show on a numbered level of tier `level_tier` for a player whose
## habit_seen is `seen`: the highest tier with a line that is at most the level's tier and
## above `seen`. 0 if there is none.
static func pick(level_tier: int, seen: int) -> int:
	var best := 0
	for tier: int in LINES:
		if tier <= level_tier and tier > seen and tier > best:
			best = tier
	return best


static func text_for(tier: int) -> String:
	return String(LINES.get(tier, ""))
