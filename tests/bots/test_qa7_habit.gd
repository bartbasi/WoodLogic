# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends QaFlowCase
## The one time habit lines (GDD 6.9.8, docs/UX.md 3.2.2a) on the app flow over the REAL level
## scene and the real schedule: the first numbered level of each tier with a line shows it once,
## and nowhere else (tiers 3, 4 and 10, a replay, the Daily and Relaxed show none). The levels are
## read from Tuning.tier_for_level, never written in here, so the test follows the schedule.
## tests/ui/test_flow_habit.gd covers the pick rule over the fake scene; this is the end to end walk.


## The first numbered level of a tier (from level 9), or -1.
func _first_level_of(tier: int) -> int:
	for n: int in range(Tuning.tutorial_levels + 1, 3000):
		if Tuning.tier_for_level(n) == tier:
			return n
	return -1


## Waits for the level scene to show a level (without instant mode, so notes play), then watches
## `frames_to_watch` frames and returns the last non empty note the scene held ("" if none).
func _arrive_note(frames_to_watch: int = 90) -> Dictionary:
	var ok := await until(func() -> bool: return flow.state == AppFlow.State.LEVEL and scene() != null, 12000)
	var seen := {"ok": ok, "note": ""}
	if not ok:
		return seen
	for i: int in frames_to_watch:
		var snap := scene().debug_snapshot()
		if str(snap["note"]) != "":
			seen["note"] = snap["note"]
		await tree.process_frame
	return seen


## A fresh flow over the real scene with the player at `highest` cleared levels, every helper met
## (so no sheet comes first), the shrink line already shown, and habit_seen set.
func _fresh(highest: int, habit_seen: int) -> void:
	if flow != null:
		flow.queue_free()
		await frames(2)
	start_real_at(highest)
	save_node().mark_tray_note_shown()
	save_node().mark_habit_seen(habit_seen)


func test_each_tier_with_a_line_shows_it_on_its_first_numbered_level_and_never_again_there() -> void:
	var with_line: Array[int] = []
	for tier: int in HabitLines.LINES:
		with_line.append(tier)
	with_line.sort()
	check_eq(with_line, [1, 2, 5, 6, 7, 8, 9], "the tiers with a line (UX 3.2.2a)")
	var previous := 0
	for tier: int in with_line:
		var n := _first_level_of(tier)
		check(n >= 9, "tier %d has a first level (%d)" % [tier, n])
		if n < 0:
			continue
		await _fresh(n - 1, previous)
		flow.play_number(n)
		# Long enough for the line (at least 3.5 s) to have been up and gone before Retry.
		var seen := await _arrive_note(300)
		check(bool(seen["ok"]), "level %d (the first of tier %d) starts" % [n, tier])
		if not bool(seen["ok"]):
			continue
		check_eq(scene().get_level().number, n, "it is level %d" % n)
		check_eq(scene().get_level().tier, tier, "level %d is tier %d" % [n, tier])
		check_eq(str(seen["note"]), HabitLines.text_for(tier), "level %d: the tier %d habit line" % [n, tier])
		check_eq(save_node().habit_seen(), tier, "level %d: habit_seen is %d" % [n, tier])
		# Retry of the same level: the line does not come again.
		scene().retry()
		var again := await _arrive_note(60)
		check_eq(str(again["note"]), "", "level %d, after Retry: no second line" % n)
		previous = tier


func test_tiers_without_a_line_show_none_on_their_first_level() -> void:
	for tier: int in [3, 4, 10]:
		var n := _first_level_of(tier)
		check(n >= 9, "tier %d has a first level (%d)" % [tier, n])
		if n < 0:
			continue
		# The player has seen every line below the tier, and the shrink line.
		var below := 0
		for t: int in HabitLines.LINES:
			if t < tier and t > below:
				below = t
		await _fresh(n - 1, below)
		flow.play_number(n)
		var seen := await _arrive_note()
		check(bool(seen["ok"]), "level %d (the first of tier %d) starts" % [n, tier])
		check_eq(str(seen["note"]), "", "level %d, tier %d: no habit line (and no shrink line: it was shown)" % [n, tier])
		check_eq(save_node().habit_seen(), below, "level %d: habit_seen stays %d" % [n, below])


func test_no_line_on_a_replay_the_daily_or_relaxed_and_none_is_used_up_by_them() -> void:
	var n := _first_level_of(5)
	await _fresh(n, 0)
	# A replay of a cleared level of tier 5 (level n is cleared): nothing, and habit_seen stays 0.
	flow.play_number(n)
	var replay := await _arrive_note(60)
	check(bool(replay["ok"]), "the replay starts")
	check_eq(str(replay["note"]), "", "a replay shows no habit line")
	check_eq(save_node().habit_seen(), 0, "a replay does not use a line up")
	flow.quit_to_title()
	flow.play_daily()
	var daily := await _arrive_note(60)
	check_eq(str(daily["note"]), "", "the Daily shows no habit line")
	flow.quit_to_title()
	flow.play_relaxed("easy")
	var relaxed := await _arrive_note(60)
	check_eq(str(relaxed["note"]), "", "Relaxed shows no habit line")
	check_eq(save_node().habit_seen(), 0, "the Daily and Relaxed do not use a line up")
	# The next new level of tier 5 does show its line once (the first one this player meets).
	flow.quit_to_title()
	flow.play_number(n + 1)
	var next := await _arrive_note(90)
	var line_tier := HabitLines.pick(Tuning.tier_for_level(n + 1), 0)
	check(line_tier > 0, "the next level (tier %d) has a line to show a fresh player" % Tuning.tier_for_level(n + 1))
	check_eq(str(next["note"]), HabitLines.text_for(line_tier), "the first new level shows the highest line up to its tier")
	check(save_node().habit_seen() > 0, "and the line is marked seen")


func test_a_progress_reset_gives_the_lines_their_turn_again() -> void:
	await _fresh(20, 0)
	save_node().mark_habit_seen(9)
	check_eq(save_node().habit_seen(), 9, "marked")
	save_node().reset_progress()
	check_eq(save_node().habit_seen(), 0, "a progress reset clears habit_seen")
	# An older save with no habit_seen reads as 0 and the game starts.
	var p: Dictionary = save_node().default_progress()
	p.erase("habit_seen")
	p["highest_cleared"] = 10
	p["next_level"] = 11
	DirAccess.make_dir_recursive_absolute(str(save_node().dir))
	var f := FileAccess.open(str(save_node().dir) + "progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(p))
	f.close()
	save_node().load_all()
	check_eq(save_node().habit_seen(), 0, "a save from an older build, without habit_seen, reads as 0")
	# And a damaged value (a string, a negative, a huge number) is cleaned to the range.
	for bad: Variant in ["nine", -4, 99, 2.5, null]:
		p["habit_seen"] = bad
		f = FileAccess.open(str(save_node().dir) + "progress.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(p))
		f.close()
		save_node().load_all()
		var got: int = save_node().habit_seen()
		check_eq(got, 0, "habit_seen %s is cleaned to 0 (every line shows again)" % str(bad))
