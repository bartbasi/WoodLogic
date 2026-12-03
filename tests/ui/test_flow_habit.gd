# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends FlowCase
## The habit lines (docs/UX.md 3.2.2a): which one shows at a level start, once each, and how
## it meets the shrink line and the helper sheets.

const SHRINK := "The tray is smaller now. Every slot counts."


## A bare numbered level of the given tier, handed straight to the flow.
func _level(number: int, tier: int, kind: int = LevelData.NUMBERED) -> LevelData:
	var level := LevelData.new()
	level.kind = kind
	level.number = number
	level.tier = tier
	level.tray_size = Tuning.tray_size
	return level


func _begin(level: LevelData, replay: bool = false) -> void:
	flow.call("_begin", level, replay)


func _all_helpers_met() -> void:
	for h: String in ["undo", "extra_slot", "screwdriver"]:
		save_node().mark_helper_met(h, 0)


func _texts() -> Array[String]:
	if fake() == null:
		return []
	return fake().tray_notes


func test_the_table_has_the_seven_lines_and_each_is_short_and_plain() -> void:
	check_eq(HabitLines.LINES.size(), 7, "seven lines")
	for tier: int in HabitLines.LINES:
		var text := HabitLines.text_for(tier)
		check(text.length() > 0 and text.length() <= 56, "tier %d fits in 56 characters" % tier)
		check(text.length() <= HabitLines.MAX_CHARS, "tier %d within the table's own limit" % tier)
		check(not text.contains("—") and not text.contains("--"), "tier %d has no dash" % tier)
	for tier: int in [3, 4, 10]:
		check_eq(HabitLines.text_for(tier), "", "tier %d has no line" % tier)
	check_eq(HabitLines.text_for(5), "A match can be two screws deep. Count before you dig.", "word for word")


func test_the_pick_follows_the_rule() -> void:
	check_eq(HabitLines.pick(1, 0), 1, "tier 1 from a fresh save")
	check_eq(HabitLines.pick(3, 0), 2, "tier 3 has no line, so the highest below it")
	check_eq(HabitLines.pick(4, 2), 0, "nothing new at tier 4")
	check_eq(HabitLines.pick(6, 0), 6, "a skip picks the highest only")
	check_eq(HabitLines.pick(5, 6), 0, "a lower tier shows nothing")
	check_eq(HabitLines.pick(10, 9), 0, "tier 10 has no line")
	check_eq(HabitLines.pick(10, 0), 9, "the highest line up to tier 10")


func test_a_fresh_save_meets_each_tier_in_turn_and_gets_each_line_once() -> void:
	start()
	_all_helpers_met()
	var n := 20
	for tier: int in range(1, 11):
		var before := _texts().size()
		_begin(_level(n, tier))
		n += 1
		if HabitLines.LINES.has(tier):
			check_eq(_texts().size(), before + 1, "tier %d shows a line" % tier)
			check_eq(_texts()[-1], HabitLines.text_for(tier), "the line of tier %d" % tier)
			check_eq(save_node().habit_seen(), tier, "habit_seen is %d" % tier)
			var call: Array = fake().tray_note_calls[-1]
			check_eq(call[1], 3.5, "3.5 seconds")
			check_eq(call[2], false, "no outline")
		else:
			check_eq(_texts().size(), before, "tier %d shows nothing" % tier)
	check_eq(_texts().size(), 7, "seven lines in all")
	# Meeting every tier again shows nothing.
	for tier: int in range(1, 11):
		_begin(_level(n, tier))
		n += 1
	check_eq(_texts().size(), 7, "each once")


func test_first_meeting_tier_6_at_level_30_gives_only_the_tier_6_line() -> void:
	start()
	_all_helpers_met()
	_begin(_level(30, 6))
	check_eq(_texts(), [HabitLines.text_for(6)], "only the tier 6 line")
	check_eq(save_node().habit_seen(), 6, "habit_seen 6")
	_begin(_level(31, 5))
	_begin(_level(32, 6))
	check_eq(_texts().size(), 1, "never the lower ones, never again")


func test_no_line_on_retry_a_replay_the_daily_relaxed_or_the_tutorial() -> void:
	start()
	_all_helpers_met()
	_begin(_level(12, 6), true)
	_begin(_level(20210101, 5, LevelData.DAILY))
	_begin(_level(1, 3, LevelData.RELAXED))
	_begin(_level(3, 1, LevelData.TUTORIAL))
	check(_texts().is_empty(), "none of them shows a line")
	check_eq(save_node().habit_seen(), 0, "and none uses one up")
	# Retry stays on the same scene and never comes back through the start.
	_begin(_level(9, 1))
	check_eq(_texts().size(), 1, "the real start shows it")
	fake().lose()
	tap("Retry")
	check_eq(_texts().size(), 1, "not again on Retry")


func test_the_shrink_line_wins_and_the_habit_line_waits() -> void:
	start()
	_all_helpers_met()
	var small := _level(21, 5)
	small.tray_size = Tuning.tray_size - 1
	_begin(small)
	check_eq(_texts(), [SHRINK], "only the shrink line")
	check_eq(save_node().habit_seen(), 0, "the habit line is not used up")
	var next := _level(22, 5)
	next.tray_size = Tuning.tray_size - 1
	_begin(next)
	check_eq(_texts(), [SHRINK, HabitLines.text_for(5)], "the habit line on the next level")
	check_eq(fake().tray_note_calls[0][1], 2.5, "the shrink line keeps 2.5 seconds")
	check_eq(fake().tray_note_calls[0][2], true, "and its outline")


func test_a_helper_sheet_comes_first_and_the_line_after_got_it() -> void:
	start()
	var first: int = int(Tuning.helpers["undo"]["first_level"])
	_begin(_level(first, 1))
	check(flow.overlay != null, "the helper sheet is open")
	check(_texts().is_empty(), "no line behind the sheet")
	check_eq(save_node().habit_seen(), 0, "and nothing used up yet")
	tap("Got it", true)
	check_eq(_texts(), [HabitLines.text_for(1)], "the line shows after Got it")
	check_eq(save_node().habit_seen(), 1, "marked then")


func test_a_progress_reset_brings_the_lines_back() -> void:
	start()
	_all_helpers_met()
	_begin(_level(30, 6))
	check_eq(save_node().habit_seen(), 6, "seen")
	save_node().reset_progress()
	check_eq(save_node().habit_seen(), 0, "back to 0")
	_all_helpers_met()
	_begin(_level(30, 6))
	check_eq(_texts().size(), 2, "the line shows again")


func test_info_has_the_habit_entry() -> void:
	var texts := PackedStringArray()
	for group: Array in InfoScreen.groups():
		for entry: Array in group[1]:
			texts.append(entry[1])
	check(texts.has("Before you send a screw to the tray, look under the planks. A covered screw may be the match you need."), "entry 8")
