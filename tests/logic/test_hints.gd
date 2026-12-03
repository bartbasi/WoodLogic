# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The hints table (LevelHints, LevelCatalog.hint_for, Generator.make and first_kept): a hinted
## level is the level the search finds, a table made for other data or another version is never
## used, a wrong hint recovers by searching, NOT_FOUND goes to the stored level without a search,
## and levels past the table are made as before.

const TEMP := "user://test-hints.json"

var _saved: LevelHints = null
var _saved_status := ""
## Set once _ready_catalog has saved the table, so cleanup only puts back what it saved.
var _has_saved := false
var _tuning_changed := false


func _ready_catalog() -> void:
	check(LevelCatalog.load_all(), "the catalog loads")
	_saved = LevelCatalog.hints
	_saved_status = LevelCatalog.hints_status
	_has_saved = true


func cleanup() -> void:
	if _has_saved:
		LevelCatalog.hints = _saved
		LevelCatalog.hints_status = _saved_status
	if _tuning_changed:
		Tuning.load_file()
		LevelCatalog._sort_blueprints()
		_tuning_changed = false
	if FileAccess.file_exists(TEMP):
		DirAccess.remove_absolute(TEMP)
	await super()


## A table for this generator and the data loaded now.
func _table(numbered_from: int, numbered: Array[int], daily_from: int = 0, daily: Array[int] = []) -> LevelHints:
	var t := LevelHints.new()
	t.generator_version = Generator.GENERATOR_VERSION
	t.fingerprint = LevelCatalog.data_fingerprint()
	t.attempts = 1500
	t.numbered_from = numbered_from
	t.numbered = PackedInt32Array(numbered)
	t.daily_from = daily_from
	t.daily = PackedInt32Array(daily)
	return t


## Up to `count` numbered levels the phone's search finds without falling back (made with no
## table), with the level made: [number, GeneratedLevel].
func _found(count: int, at_least: int = 0) -> Array[Array]:
	LevelCatalog.hints = null
	var out: Array[Array] = []
	for n: int in [12, 13, 14, 15, 22, 24, 33, 35, 41, 58, 63, 77]:
		if out.size() >= count:
			break
		var g := Generator.make(LevelData.NUMBERED, n, "")
		if not g.fell_back and g.attempt >= at_least:
			out.append([n, g])
	return out


func test_hints_a_hinted_level_is_the_level_the_search_finds() -> void:
	_ready_catalog()
	var found := _found(3)
	check(found.size() >= 2, "levels the search finds (%d)" % found.size())
	for pair: Array in found:
		var n: int = pair[0]
		var searched: GeneratedLevel = pair[1]
		# The offline search agrees with the phone's.
		check_eq(Generator.first_kept(Generator.plan_for(LevelData.NUMBERED, n, ""), Generator.WAVE_ATTEMPTS[searched.level.tier - 1]), searched.attempt, "level %d: first_kept is the attempt the search keeps" % n)
		LevelCatalog.hints = _table(n, [searched.attempt])
		var hinted := Generator.make(LevelData.NUMBERED, n, "")
		check(hinted.by_hint and hinted.hint == searched.attempt and hinted.attempts == 1, "level %d: made by hint %d in one attempt (%d)" % [n, searched.attempt, hinted.attempts])
		check_eq(hinted.level.fingerprint(), searched.level.fingerprint(), "level %d: the same level" % n)
		check_eq(hinted.solve.solution, searched.solve.solution, "level %d: the same solution" % n)
		check_eq([hinted.solve.trap, hinted.solve.one_ahead, hinted.solve.digger, hinted.attempt], [searched.solve.trap, searched.solve.one_ahead, searched.solve.digger, searched.attempt], "level %d: the same measures" % n)
		# Through the catalog, as the prefetcher and replays ask for it.
		check_eq(LevelCatalog.get_level(LevelData.NUMBERED, n, "").level.fingerprint(), searched.level.fingerprint(), "level %d through get_level" % n)
		LevelCatalog.hints = null


func test_hints_a_table_for_other_data_or_another_version_is_never_used() -> void:
	_ready_catalog()
	var found := _found(1)
	check(found.size() == 1, "a level the search finds")
	if found.is_empty():
		return
	var n: int = found[0][0]
	var searched: GeneratedLevel = found[0][1]
	var hint := searched.attempt
	var good := _table(n, [hint])
	var old := _table(n, [hint])
	old.generator_version = Generator.GENERATOR_VERSION - 1
	var other := _table(n, [hint])
	other.fingerprint = "0123456789abcdef0123456789abcdef"
	for t: LevelHints in [old, other]:
		LevelCatalog.hints = t
		check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, n), LevelHints.NONE, "a stale table gives no hint")
		var g := Generator.make(LevelData.NUMBERED, n, "")
		check(not g.by_hint and g.hint == LevelHints.NONE, "searched for, not hinted")
		check_eq(g.level.fingerprint(), searched.level.fingerprint(), "the same level as with no table")
	# The check is made on every call: another tuning file loaded later (as tests do) turns a
	# good table off, and the real one turns it on again.
	LevelCatalog.hints = good
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, n), hint, "the good table gives its hint")
	var errors := PackedStringArray()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	d["tiers"][9]["far"] = 49 if int(d["tiers"][9].get("far", 0)) != 49 else 48
	_tuning_changed = true
	check(Tuning.load_text(JSON.stringify(d), errors), "another tuning loads: %s" % "; ".join(errors))
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, n), LevelHints.NONE, "no hint with other tuning, even one number apart")
	check(Tuning.load_text(FileAccess.get_file_as_string(Tuning.PATH), errors), "the real tuning loads again")
	LevelCatalog._sort_blueprints()
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, n), hint, "and the hint is back")
	# Numbers no attempt depends on (a helper's price, the par time, the slack) keep the table.
	var priced: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	priced["helpers"]["undo"]["price"] = int(priced["helpers"]["undo"]["price"]) + 1
	priced["tray_par_slack"] = [[9, 3]]
	check(Tuning.load_text(JSON.stringify(priced, "  "), errors), "a price and slack change loads: %s" % "; ".join(errors))
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, n), hint, "the table holds after a price, slack or layout change")
	check(Tuning.load_text(FileAccess.get_file_as_string(Tuning.PATH), errors), "the real tuning loads again")
	# A file's status says why.
	for pair: Array in [[good, "loaded"], [old, "stale"], [other, "stale"]]:
		var f := FileAccess.open(TEMP, FileAccess.WRITE)
		f.store_string((pair[0] as LevelHints).to_json())
		f.close()
		check(LevelCatalog.load_hints(TEMP).begins_with(pair[1]), "status %s: %s" % [pair[1], LevelCatalog.hints_status])
	check_eq(LevelCatalog.load_hints("user://no-such-hints.json"), "none", "no file, no table")
	check(LevelCatalog.hints == null, "and nothing loaded")
	var f := FileAccess.open(TEMP, FileAccess.WRITE)
	f.store_string("{\"generator_version\": 8}")
	f.close()
	check(LevelCatalog.load_hints(TEMP).begins_with("broken"), "a broken file is not used: %s" % LevelCatalog.hints_status)
	check(LevelCatalog.hints == null, "and nothing loaded")


func test_hints_a_wrong_hint_recovers_by_searching() -> void:
	_ready_catalog()
	# A level whose first kept attempt is not attempt 0, so the attempts before it are turned
	# down: pointing the hint at one of them must still give the searched level.
	var found := _found(1, 1)
	check(found.size() == 1, "a level the search keeps after attempt 0")
	if found.is_empty():
		return
	var n: int = found[0][0]
	var searched: GeneratedLevel = found[0][1]
	var wrong := searched.attempt - 1
	LevelCatalog.hints = _table(n, [wrong])
	var g := Generator.make(LevelData.NUMBERED, n, "")
	check(not g.by_hint and g.hint == wrong, "hint %d was not kept, so the level was searched for" % wrong)
	check_eq(g.level.fingerprint(), searched.level.fingerprint(), "the same level as with no table")
	check_eq([g.attempt, g.attempts, g.fell_back], [searched.attempt, searched.attempts, searched.fell_back], "the search as with no table")


func test_hints_not_found_goes_to_the_stored_level_without_a_search() -> void:
	_ready_catalog()
	for req: Array in [[LevelData.NUMBERED, 40], [LevelData.DAILY, 20261205]]:
		var kind: int = req[0]
		var number: int = req[1]
		LevelCatalog.hints = _table(40, [LevelHints.NOT_FOUND], 20261205, [LevelHints.NOT_FOUND])
		var g := Generator.make(kind, number, "")
		check(g.fell_back and g.attempts == 0 and g.total_states == 0, "%s: stored, no attempt made" % str(req))
		var plan := Generator.plan_for(kind, number, "")
		var direct := GeneratedLevel.new()
		Generator._fall_back(plan, direct)
		check_eq(g.level.fingerprint(), direct.level.fingerprint(), "%s: the stored pick" % str(req))


func test_hints_levels_past_the_table_and_relaxed_are_made_as_before() -> void:
	_ready_catalog()
	LevelCatalog.hints = null
	var before := Generator.make(LevelData.NUMBERED, 23, "")
	var relaxed := Generator.make(LevelData.RELAXED, 2, "hard")
	LevelCatalog.hints = _table(21, [0, 0])
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 23), LevelHints.NONE, "no hint past the table")
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 20), LevelHints.NONE, "nor before it")
	check_eq(LevelCatalog.hint_for(LevelData.RELAXED, 0), LevelHints.NONE, "nor for Relaxed")
	var after := Generator.make(LevelData.NUMBERED, 23, "")
	check(not after.by_hint and after.hint == LevelHints.NONE, "level 23 searched for")
	check_eq([after.level.fingerprint(), after.attempts, after.fell_back], [before.level.fingerprint(), before.attempts, before.fell_back], "level 23 as before")
	var relaxed_after := Generator.make(LevelData.RELAXED, 2, "hard")
	check_eq(relaxed_after.level.fingerprint(), relaxed.level.fingerprint(), "Relaxed as before")
	check_eq(Generator.first_kept(Generator.plan_for(LevelData.RELAXED, 2, "hard"), 10), LevelHints.NONE, "Relaxed needs no hint")


func test_hints_the_file_reads_back_and_rejects_bad_values() -> void:
	var t := LevelHints.new()
	t.generator_version = 8
	t.fingerprint = "abc"
	t.attempts = 1500
	t.numbered_from = 9
	t.numbered = PackedInt32Array([3, -1, 0, 1499, -2])
	t.daily_from = 20261230
	t.daily = PackedInt32Array([5, 6, 7, 8])
	var errors := PackedStringArray()
	var back := LevelHints.parse(t.to_json(), errors)
	check(back != null, "reads back: %s" % "; ".join(errors))
	if back != null:
		check_eq(back.to_json(), t.to_json(), "the same table")
	check(not t.to_json().contains(" "), "compact")
	# Lookups, by level number and by date across a month and a year.
	check_eq([t.hint(LevelData.NUMBERED, 8), t.hint(LevelData.NUMBERED, 9), t.hint(LevelData.NUMBERED, 13), t.hint(LevelData.NUMBERED, 14)], [LevelHints.NONE, 3, LevelHints.NONE, LevelHints.NONE], "numbered")
	check_eq([t.hint(LevelData.DAILY, 20261229), t.hint(LevelData.DAILY, 20261230), t.hint(LevelData.DAILY, 20270102), t.hint(LevelData.DAILY, 20270103)], [LevelHints.NONE, 5, 8, LevelHints.NONE], "daily")
	for bad: String in ["", "[]", "{}", t.to_json().replace("\"attempts\":1500", "\"attempts\":-1"), t.to_json().replace("[3,", "[-3,"), t.to_json().replace("[3,", "[3.5,"), t.to_json().replace("\"fingerprint\":\"abc\"", "\"fingerprint\":7"), t.to_json().replace("}", ",\"extra\":1}"), t.to_json().replace("\"daily_from\":20261230", "\"daily_from\":20261340")]:
		var e := PackedStringArray()
		check(LevelHints.parse(bad, e) == null and not e.is_empty(), "rejected: %s" % bad.left(60))


func test_hints_the_shipped_table_matches_and_its_hints_are_kept() -> void:
	_ready_catalog()
	# A missing or stale table is a failure: the game would then search every level on the phone.
	check(FileAccess.file_exists(LevelCatalog.HINTS_PATH) or ResourceLoader.exists(LevelCatalog.HINTS_PATH), "a hints table ships (%s)" % LevelCatalog.HINTS_PATH)
	check_eq(_saved_status, "loaded", "the shipped table matches this version and data")
	var t := _saved
	check(t != null and t.generator_version == Generator.GENERATOR_VERSION and t.fingerprint == LevelCatalog.data_fingerprint(), "version and fingerprint")
	if t == null:
		return
	check_eq(t.numbered_from, Tuning.tutorial_levels + 1, "from the first level after the tutorial")
	# A sample of hints, each made alone: kept, and judged as by make.
	var sampled := 0
	var step := maxi(1, t.numbered.size() / 6)
	for i: int in range(0, t.numbered.size(), step):
		var hint := t.numbered[i]
		if hint < 0:
			continue
		var n := t.numbered_from + i
		var out := GeneratedLevel.new()
		check(Generator.attempt(Generator.plan_for(LevelData.NUMBERED, n, ""), hint, out), "level %d: attempt %d is kept" % [n, hint])
		sampled += 1
	check(sampled >= 3, "hints sampled (%d)" % sampled)
	# And a few dailies, by date.
	var days := 0
	for i: int in range(0, t.daily.size(), maxi(1, t.daily.size() / 3)):
		var hint := t.daily[i]
		@warning_ignore("integer_division")
		var date := Seeds.date_of_day(Seeds.day_number(t.daily_from / 10000, (t.daily_from / 100) % 100, t.daily_from % 100) + i)
		check_eq(t.hint(LevelData.DAILY, date), hint, "daily %d: looked up by date" % date)
		if hint < 0:
			continue
		var out := GeneratedLevel.new()
		check(Generator.attempt(Generator.plan_for(LevelData.DAILY, date, ""), hint, out), "daily %d: attempt %d is kept" % [date, hint])
		days += 1
	check(days >= 2, "daily hints sampled (%d)" % days)
