# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The Phase 4 parts of Save: helpers, stars spent, unlocks, the daily, Relaxed and reset.

const SaveScript := preload("res://src/save/save.gd")


func _new_save(test_name: String) -> Node:
	var s: Node = SaveScript.new()
	s.dir = "%s%s/" % [tree.root.get_node("Save").get("dir"), test_name]
	add_node(s)
	DirAccess.make_dir_recursive_absolute(s.dir)
	s.load_all()
	return s


func test_helpers_are_given_once_taken_and_never_below_zero() -> void:
	var s := _new_save("helpers")
	check_eq(s.helper_count("undo"), 0, "none at first")
	check(s.mark_helper_met("undo", 2), "the first explanation gives the free ones")
	check(not s.mark_helper_met("undo", 2), "and only once")
	check_eq(s.helper_count("undo"), 2, "two free")
	check(s.is_helper_met("undo"), "met")
	check(s.take_helper("undo"), "one used")
	check(s.take_helper("undo"), "two used")
	check(not s.take_helper("undo"), "none left")
	check_eq(s.helper_count("undo"), 0, "zero")
	s.add_helper("screwdriver", 1)
	check_eq(s.helper_counts()["screwdriver"], 1, "bought one")
	s.add_helper("hammer", 3)
	check(not s.helper_counts().has("hammer"), "an unknown helper is ignored")
	var again := _new_save("helpers")
	check_eq(again.helper_count("screwdriver"), 1, "saved")
	check(again.is_helper_met("undo"), "met is saved")


func test_stars_are_spent_from_the_bank_only() -> void:
	var s := _new_save("spend")
	s.record_win(LevelCatalog.get_level(LevelData.NUMBERED, 9, "").level, 9000, Vector3i(1, 1, 1))
	check_eq(s.star_bank(), 3, "bank")
	check(not s.spend_stars(4), "cannot overspend")
	check(s.spend_stars(2), "spend 2")
	check_eq(s.star_bank(), 1, "bank after")
	check_eq(s.stars_earned(), 3, "earned never drops")


func test_unlocks() -> void:
	var s := _new_save("unlocks")
	check(s.add_unlock("wood", "walnut"), "added")
	check(not s.add_unlock("wood", "walnut"), "not twice")
	check(not s.add_unlock("paint", "red"), "unknown kind")
	check(not s.add_unlock("wood", "../x"), "bad id")
	check_eq(Array(s.unlocked_ids("wood")), ["oak", "walnut"], "wood")
	check_eq(Array(s.unlocked_ids("metal")), ["steel"], "metal")
	s.set_look("walnut", "steel")
	check_eq(s.wood(), "walnut", "an unlocked wood is used")


func test_the_daily_streak() -> void:
	var s := _new_save("daily")
	var r: Dictionary = s.record_daily("2026-10-19", 50000, Vector3i(1, 1, 0))
	check_eq(r["streak"], 1, "first day")
	check_eq(r["gain"], 2, "stars")
	check(r["counted"], "counted")
	check(s.daily_done("2026-10-19"), "done")
	r = s.record_daily("2026-10-19", 40000, Vector3i(1, 1, 1))
	check(not r["counted"], "a replay does not move the streak")
	check_eq(r["gain"], 1, "only the stars above best")
	r = s.record_daily("2026-10-20", 60000, Vector3i(1, 0, 0))
	check_eq(r["streak"], 2, "the next day adds one")
	r = s.record_daily("2026-10-22", 60000, Vector3i(1, 0, 0))
	check_eq(r["streak"], 1, "a gap starts again")
	r = s.record_daily("2026-10-21", 60000, Vector3i(1, 0, 0))
	check(not r["counted"], "an earlier date does not count (the clock moved back)")
	var d: Dictionary = s.daily_record()
	check_eq(d["best_streak"], 2, "best streak")
	check_eq(d["solved"], 3, "solved counts counted days")
	check_eq(d["last_date"], "2026-10-22", "last date")
	var stats: Dictionary = s.progress_copy()["stats"]
	check_eq((stats["time"] as Dictionary)["medium"]["n"], 5, "the daily counts in Medium")


func test_a_streak_crosses_a_month_end() -> void:
	var s := _new_save("month")
	s.record_daily("2026-10-31", 1000, Vector3i(1, 0, 0))
	var r: Dictionary = s.record_daily("2026-11-01", 1000, Vector3i(1, 0, 0))
	check_eq(r["streak"], 2, "31 October then 1 November")


func test_relaxed_positions() -> void:
	var s := _new_save("relaxed")
	check_eq(s.relaxed_next("easy"), 0, "starts at 0")
	check_eq(s.relaxed_last_band(), "", "no last band")
	s.record_relaxed("hard")
	s.record_relaxed("hard")
	s.record_relaxed("easy")
	check_eq(s.relaxed_next("hard"), 2, "hard moved on")
	check_eq(s.relaxed_next("easy"), 1, "easy moved on")
	check_eq(s.relaxed_next("medium"), 0, "medium did not")
	check_eq(s.relaxed_last_band(), "easy", "last band")
	check_eq(s.highest_cleared(), 0, "the level count is untouched")
	s.record_relaxed("insane")
	var again := _new_save("relaxed")
	check_eq(again.relaxed_next("hard"), 2, "saved")


func test_reset_progress_keeps_settings() -> void:
	var s := _new_save("reset")
	s.record_win(LevelCatalog.get_level(LevelData.NUMBERED, 9, "").level, 9000, Vector3i(1, 1, 1))
	s.add_helper("undo", 3)
	s.set_sound(false)
	s.reset_progress()
	check_eq(s.next_level(), 1, "back to level 1")
	check_eq(s.star_bank(), 0, "no stars")
	check_eq(s.helper_count("undo"), 0, "no helpers")
	check(not s.sound, "settings stay")
	var again := _new_save("reset")
	check_eq(again.next_level(), 1, "saved reset")
	check(not again.sound, "settings stay on disk")


func test_note_helper_used_counts_in_stats() -> void:
	var s := _new_save("used")
	s.note_helper_used()
	s.note_helper_used()
	check_eq(s.progress_copy()["stats"]["helpers_used"], 2, "helpers used")


func test_the_tray_note_flag_round_trips_and_defaults_to_not_shown() -> void:
	var s := _new_save("tray_note")
	check(not s.tray_note_shown(), "not shown at first")
	s.mark_tray_note_shown()
	var again := _new_save("tray_note")
	check(again.tray_note_shown(), "saved")
	again.reset_progress()
	check(not again.tray_note_shown(), "a reset shows it again")


func test_habit_seen_round_trips_only_rises_and_resets() -> void:
	var s := _new_save("habit")
	check_eq(s.habit_seen(), 0, "0 at first")
	s.mark_habit_seen(5)
	s.mark_habit_seen(2)
	check_eq(s.habit_seen(), 5, "never lowered")
	s.mark_habit_seen(99)
	check_eq(s.habit_seen(), 10, "clamped to 10")
	var again := _new_save("habit")
	check_eq(again.habit_seen(), 10, "saved")
	check(again.problems.is_empty(), "no problems")
	again.reset_progress()
	check_eq(again.habit_seen(), 0, "a reset sets it back to 0")


func test_an_older_save_without_habit_seen_loads_clean() -> void:
	var s := _new_save("habit_old")
	var f := FileAccess.open(s.dir + "progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": 1, "next_level": 30, "highest_cleared": 29, "shrink_line_shown": true}))
	f.close()
	s.load_all()
	check_eq(s.habit_seen(), 0, "0")
	check(s.tray_note_shown(), "the rest is kept")
	check(s.problems.is_empty(), "no problem reported")


func test_a_bad_habit_seen_falls_back_to_0() -> void:
	var s := _new_save("habit_bad")
	for bad: Variant in ["6", 11, -1, 2.5, null, [3], true]:
		var f := FileAccess.open(s.dir + "progress.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"habit_seen": bad}))
		f.close()
		s.load_all()
		check_eq(s.habit_seen(), 0, "bad value %s gives 0" % str(bad))
		check(not s.problems.is_empty(), "and is reported: %s" % str(bad))


func test_a_gift_is_granted_once_in_one_write() -> void:
	var s := _new_save("gift")
	check(s.grant_gift(50, {"undo": 2, "extra_slot": 1}), "granted")
	check(not s.grant_gift(50, {"undo": 2, "extra_slot": 1}), "never twice")
	check_eq(s.helper_count("undo"), 2, "two Undos")
	check_eq(s.helper_count("extra_slot"), 1, "one Extra slot")
	check_eq(Array(s.gifts_given()), [50], "recorded")
	var again := _new_save("gift")
	check_eq(again.helper_count("undo"), 2, "the helpers and the record were saved together")
	check(again.is_gift_given(50), "record saved")
	check(again.grant_gift(100, {"undo": 2, "extra_slot": 1}), "a second gift")
	check_eq(Array(again.gifts_given()), [50, 100], "a list, so a third needs no new format")
	again.reset_progress()
	check_eq(again.gifts_given().size(), 0, "reset clears the gifts")
	check_eq(again.helper_count("undo"), 0, "and the helpers")


func test_an_older_save_has_nothing_shown_and_nothing_given() -> void:
	var s := _new_save("older_gifts")
	var f := FileAccess.open(s.dir + "progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"next_level": 30, "highest_cleared": 29, "star_bank": 7}))
	f.close()
	s.load_all()
	check(not s.tray_note_shown(), "nothing shown")
	check_eq(s.gifts_given().size(), 0, "nothing given")
	check(s.problems.is_empty(), "an older save is not a bad one")


func test_hostile_gift_fields_fall_back() -> void:
	var s := _new_save("bad_gifts")
	var f := FileAccess.open(s.dir + "progress.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"shrink_line_shown": "yes", "gifts_given": [50, 50, "x", -5, 1e30, 2.5, 100]}))
	f.close()
	s.load_all()
	check(not s.tray_note_shown(), "a bad flag is not shown")
	check_eq(Array(s.gifts_given()), [50, 100], "only whole levels in range, once each")
	var g := FileAccess.open(s.dir + "progress.json", FileAccess.WRITE)
	g.store_string(JSON.stringify({"gifts_given": {"a": 1}}))
	g.close()
	s.load_all()
	check_eq(s.gifts_given().size(), 0, "not a list: nothing given")


func test_a_full_gift_list_grants_nothing() -> void:
	var s := _new_save("gift_full")
	for level: int in range(1, 33):
		check(s.grant_gift(level, {"undo": 1}), "gift %d" % level)
	check_eq(s.helper_count("undo"), 32, "32 given")
	check(not s.grant_gift(40, {"undo": 1}), "the 33rd is refused")
	check_eq(s.helper_count("undo"), 32, "and gives no helpers")
	check(not s.is_gift_given(40), "and records nothing")


func test_buy_helper_spends_and_adds_in_one_step() -> void:
	var s := _new_save("buy")
	s.record_win(LevelCatalog.get_level(LevelData.NUMBERED, 2, "").level, 1000, Vector3i(1, 1, 1))
	s.record_win(LevelCatalog.get_level(LevelData.NUMBERED, 3, "").level, 1000, Vector3i(1, 1, 1))
	var bank: int = s.star_bank()
	check(s.buy_helper("undo", 4), "bought")
	check_eq(s.star_bank(), bank - 4, "the stars left")
	check_eq(s.helper_count("undo"), 1, "the helper came")
	var again := _new_save("buy")
	check_eq(again.star_bank(), bank - 4, "saved together: stars")
	check_eq(again.helper_count("undo"), 1, "saved together: helper")
	check(not again.buy_helper("undo", 1000), "a short bank buys nothing")
	check(not again.buy_helper("hammer", 1), "an unknown helper buys nothing")
	check(not again.buy_helper("undo", -1), "a negative price buys nothing")
	check_eq(again.star_bank(), bank - 4, "nothing changed")
	check_eq(again.helper_count("undo"), 1, "nothing changed")


func test_helper_used_is_one_step() -> void:
	var s := _new_save("used_one")
	s.add_helper("undo", 2)
	s.helper_used("undo", true)
	check_eq(s.helper_count("undo"), 1, "one taken")
	s.helper_used("undo", false)
	check_eq(s.helper_count("undo"), 1, "a free use (Relaxed) takes none")
	s.helper_used("screwdriver", true)
	check_eq(s.helper_count("screwdriver"), 0, "never below zero")
	check_eq(s.progress_copy()["stats"]["helpers_used"], 3, "all three counted")
	var again := _new_save("used_one")
	check_eq(again.helper_count("undo"), 1, "saved")
	check_eq(again.progress_copy()["stats"]["helpers_used"], 3, "saved with the stat")


func test_buy_helper_refuses_at_the_most_a_player_can_hold() -> void:
	var s := _new_save("buy_max")
	s.record_win(LevelCatalog.get_level(LevelData.NUMBERED, 2, "").level, 1000, Vector3i(1, 1, 1))
	s.add_helper("undo", SaveScript.MAX_HELPERS)
	var bank: int = s.star_bank()
	check(not s.buy_helper("undo", 1), "refused at the most")
	check_eq(s.star_bank(), bank, "no stars spent")
	check_eq(s.helper_count("undo"), SaveScript.MAX_HELPERS, "nothing added")
