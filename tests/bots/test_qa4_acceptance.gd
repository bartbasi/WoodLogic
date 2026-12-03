# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## Items of the GDD 12 acceptance list that no other suite pins down, checked against the GDD's
## own text where it has numbers (docs/GDD.md is read, never written). The generated-level
## items run in the script tests/bots/acceptance.gd (100 levels per tier takes minutes). Phase 5
## numbers: the sawtooth of 6.3, the tray by tier of 6.8, prices 3, 5 and 8 and the gifts.

var _gdd := ""


func _text() -> String:
	if _gdd == "":
		_gdd = FileAccess.get_file_as_string("res://docs/GDD.md")
	return _gdd


## The GDD text with every run of white space made one space (its JSON snippets wrap).
func _flat() -> String:
	var out := _text().replace("\n", " ").replace("\r", " ")
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out


## GDD 6.3 (Phase 8) as numbers: its table of ranges, read from the GDD text as [first level,
## tiers] rows. A cell with one tier is that tier for every level of the range; a cell with five
## cycles by (N - 1) mod 5. Read from the GDD, not from Tuning, so a change to the data or the
## reader shows up. (tests/bots/test_qa7_schedule.gd also pins the schedule written out by hand.)
func _gdd_ranges() -> Array[Array]:
	var out: Array[Array] = []
	var lines := _text().split("\n")
	for i: int in lines.size() - 2:
		if not (lines[i].begins_with("| Levels | 9, 10 |") and lines[i + 2].begins_with("| tiers |")):
			continue
		var header := lines[i].split("|")
		var row := lines[i + 2].split("|")
		for c: int in range(2, header.size() - 1):
			var tiers: Array[int] = []
			for part: String in row[c].split(","):
				tiers.append(part.strip_edges().to_int())
			out.append([header[c].strip_edges().get_slice(" ", 0).get_slice(",", 0).to_int(), tiers])
		break
	return out


func _gdd_tier(n: int) -> int:
	var tiers: Array = []
	for r: Array in _gdd_ranges():
		if n >= int(r[0]):
			tiers = r[1]
	if tiers.size() == 1:
		return int(tiers[0])
	return int(tiers[(n - 1) % 5]) if tiers.size() == 5 else -1


func test_acc_21_tier_of_level_matches_gdd_6_3_for_9_to_30_45_to_55_70_to_80_and_95_to_110() -> void:
	# GDD 12 item 21, Phase 8 form: levels 9 to 30, 45 to 55, 70 to 80 and 95 to 105 (and 100 to 110).
	var ranges := _gdd_ranges()
	check_eq(ranges.size(), 9, "nine ranges in the GDD's table 6.3")
	check_eq(Tuning.sawtooth_ranges.size(), 9, "nine ranges in the data (the `ranges` form)")
	var windows: Array[Vector2i] = [Vector2i(9, 30), Vector2i(45, 55), Vector2i(70, 80), Vector2i(95, 110)]
	for w: Vector2i in windows:
		for n: int in range(w.x, w.y + 1):
			check(_gdd_tier(n) >= 1, "the GDD gives level %d a tier" % n)
			check_eq(Tuning.tier_for_level(n), _gdd_tier(n), "tier of level %d (the GDD's table)" % n)
	# 9 to 20 climb one tier after another: 9 and 10 tier 1, 11 tier 2, 12 to 15 tier 3, 16 to 20 tier 4.
	var climb: Array[int] = [1, 1, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4]
	for i: int in climb.size():
		check_eq(Tuning.tier_for_level(9 + i), climb[i], "level %d climbs" % (9 + i))
	for n: int in [200, 501, 1000, 99999]:
		check_eq(Tuning.tier_for_level(n), _gdd_tier(n), "tier of level %d (the cycle goes on)" % n)


func test_acc_30_hard_levels_from_21_are_followed_by_a_breather_and_9_to_20_climb_without_one() -> void:
	# Phase 8: the level after each hard level (every fifth from 25) is a lower tier, the breather of
	# its range, with a tray no smaller and a least peak no higher (smaller, never looser, GDD 6.3).
	# The exact drop and the breather being the cycle's lowest tier are checked in
	# test_qa7_schedule.gd; before level 100 the drop is 1 or 2 (item 30).
	for n: int in range(25, 400, 5):
		var hard := Tuning.tier(Tuning.tier_for_level(n))
		var after := Tuning.tier(Tuning.tier_for_level(n + 1))
		check(after.tier < hard.tier, "level %d (tier %d) is followed by level %d (tier %d)" % [n, hard.tier, n + 1, after.tier])
		if n < 100:
			check(hard.tier - after.tier <= 2, "level %d to %d: the breather is 1 or 2 tiers lower" % [n, n + 1])
		check(after.tray >= hard.tray, "level %d to %d: the tray is not smaller" % [n, n + 1])
		check(after.peak.x <= hard.peak.x, "level %d to %d: the least peak is not higher" % [n, n + 1])
	# 9 to 20: no breather, no step down.
	for n: int in range(9, 21):
		check(Tuning.tier_for_level(n + 1) >= Tuning.tier_for_level(n), "level %d to %d does not step down" % [n, n + 1])
	check_eq(Tuning.tier_for_level(21), 5, "level 21 starts the 21 to 30 range")


func test_acc_15a_the_tiers_in_tuning_json_match_the_gdd_6_1_table() -> void:
	# The Phase 8 table of 6.1: tier, group, screws, colors, fewest tray uses, tray, least peak, the
	# skip list and the boards dealt. Layers (1 to 5), the novice ("either") and covered at start (0 to 100) are
	# the same on every tier, and said in the text above the table.
	var lines := _text().split("\n")
	var start := -1
	for i: int in lines.size():
		if lines[i].begins_with("| Tier | Group | Screws | Colors | Fewest tray uses (solver) | Tray | Least peak |"):
			start = i
			break
	check(start >= 0, "the GDD has the Phase 8 table of tiers in 6.1")
	if start < 0:
		return
	# The columns after "Least peak" are found by their names: the peak ceiling (G10c, from fun-4
	# session 6), the skip list and the boards dealt. A missing column fails the test.
	var heads := lines[start].split("|")
	var col_ceiling := -1
	var col_skip := -1
	var col_dealt := -1
	for c: int in heads.size():
		match heads[c].strip_edges():
			"Peak ceiling":
				col_ceiling = c
			"Skip":
				col_skip = c
			"Boards dealt":
				col_dealt = c
	check(col_ceiling > 0 and col_skip > 0 and col_dealt > 0, "the 6.1 table has the columns Peak ceiling, Skip and Boards dealt")
	if col_ceiling < 0 or col_skip < 0 or col_dealt < 0:
		return
	var rows := 0
	var dealt_rows := 0
	var ceiling_rows := 0
	var last_skip := ""
	for i: int in range(start + 2, lines.size()):
		if not lines[i].begins_with("|"):
			break
		var cells := lines[i].split("|")
		if cells.size() <= col_dealt or not cells[1].strip_edges().is_valid_int():
			continue
		var t := cells[1].strip_edges().to_int()
		if t < 1 or t > 10:
			continue
		rows += 1
		var spec := Tuning.tier(t)
		var ceiling_text := cells[col_ceiling].strip_edges()
		check_eq(int(ceiling_text) if ceiling_text.is_valid_int() else -1, spec.peak_max, "tier %d peak ceiling (G10c; empty means none)" % t)
		ceiling_rows += 1
		if cells[col_dealt].strip_edges().is_valid_int():
			# "Boards dealt": how many blueprints the tier suits after its skip list.
			dealt_rows += 1
			var dealt := 0
			for bp: LevelData in LevelCatalog.blueprints:
				if LevelCatalog.suits_tier(bp, spec):
					dealt += 1
			check_eq(cells[col_dealt].strip_edges().to_int(), dealt, "tier %d boards dealt (GDD 6.1, counted with suits_tier)" % t)
		check_eq(cells[2].strip_edges().to_lower(), spec.group, "tier %d group" % t)
		check_eq(_range(cells[3]), spec.screws, "tier %d screws" % t)
		check_eq(_range(cells[4]), spec.colors, "tier %d colors" % t)
		check_eq(_range(cells[5]), spec.tray_uses, "tier %d fewest tray uses" % t)
		check_eq(cells[6].strip_edges().to_int(), spec.tray, "tier %d tray" % t)
		check_eq(cells[7].strip_edges().to_int(), spec.peak.x, "tier %d least peak" % t)
		var skip := cells[col_skip].strip_edges()
		if skip == "the same":
			skip = last_skip
		var listed := PackedStringArray()
		for id: String in skip.split(","):
			if id.strip_edges() != "":
				listed.append(id.strip_edges())
		check_eq(Array(listed), Array(spec.skip), "tier %d skip list" % t)
		last_skip = skip
		check_eq(spec.layers, Vector2i(1, 5), "tier %d layers" % t)
		check_eq(spec.novice, Tuning.NOVICE_EITHER, "tier %d novice (not checked)" % t)
		check_eq(spec.covered_pct, Vector2i(0, 100), "tier %d covered at start (reported only)" % t)
	check_eq(rows, 10, "ten tier rows were found in the GDD")
	check_eq(ceiling_rows, 10, "ten tier rows have a Peak ceiling cell")
	check_eq(dealt_rows, 10, "ten tier rows have a \"Boards dealt\" cell in the GDD 6.1 table (the column is part of the check)")


## "9 to 12" or "3" as a Vector2i.
func _range(text: String) -> Vector2i:
	var parts := text.strip_edges().split(" to ")
	var low := parts[0].strip_edges().to_int()
	return Vector2i(low, parts[parts.size() - 1].strip_edges().to_int())


## A copy of a tier row with an empty skip list (the tier as section 10 describes the boards).
func _without_skips(spec: Tuning.TierSpec) -> Tuning.TierSpec:
	var copy := Tuning.TierSpec.new()
	copy.tier = spec.tier
	copy.group = spec.group
	copy.screws = spec.screws
	copy.colors = spec.colors
	copy.layers = spec.layers
	copy.tray_uses = spec.tray_uses
	copy.novice = spec.novice
	copy.covered_pct = spec.covered_pct
	copy.tray = spec.tray
	copy.peak = spec.peak
	return copy


func test_acc_22a_suits_tier_gives_the_gdd_10_column_before_the_skips_and_8_boards_then_6_after() -> void:
	var listed := {}
	var in_table := false
	for l: String in _text().split("\n"):
		if l.begins_with("| Blueprint | Picture | Kind |"):
			in_table = true
			continue
		if in_table:
			if not l.begins_with("|"):
				break
			var cells := l.split("|")
			if cells.size() < 11 or cells[1].strip_edges() == "-" or cells[1].strip_edges().begins_with("-"):
				continue
			var tiers: Array[int] = []
			for t: String in cells[9].split(","):
				if t.strip_edges() != "none":
					tiers.append(t.strip_edges().to_int())
			listed[cells[1].strip_edges()] = tiers
	check_eq(listed.size(), LevelCatalog.blueprints.size(), "the GDD lists every blueprint")
	var before := PackedInt32Array()
	var after := PackedInt32Array()
	before.resize(11)
	after.resize(11)
	for bp: LevelData in LevelCatalog.blueprints:
		check(listed.has(bp.id), "%s is in the GDD table" % bp.id)
		var got: Array[int] = []
		for t: int in range(1, 11):
			var spec := Tuning.tier(t)
			var fits_without := LevelCatalog.suits_tier(bp, _without_skips(spec))
			if fits_without:
				got.append(t)
				before[t] += 1
			var fits := LevelCatalog.suits_tier(bp, spec)
			if fits:
				after[t] += 1
			check_eq(fits, fits_without and not spec.skip.has(bp.id), "%s tier %d: the skip list is the only difference" % [bp.id, t])
		check_eq(got, listed.get(bp.id, []), "%s suits tiers (section 10, before the skips)" % bp.id)
	for t: int in range(7, 11):
		check(before[t] >= 8, "tier %d has %d suitable blueprints before the skips (at least 8)" % [t, before[t]])
		check(after[t] >= 6, "tier %d has %d suitable blueprints after the skips (at least 6)" % [t, after[t]])
	# The skip lists are the GDD's 6.1 table (test_acc_15a reads them); here they must name real boards
	# and never empty a tier. Which of the eleven flat boards (GDD 6.9.6) a numbered level may deal is
	# checked in test_qa7_schedule.gd.
	for t: int in range(1, 11):
		for id: String in Tuning.tier(t).skip:
			check(LevelCatalog.blueprint_index(id) >= 0, "tier %d skips %s, which is not a blueprint" % [t, id])
	# The deal needs more boards than the G7 window (GDD 6.4, G7: not among the previous
	# recent_blueprints_excluded numbered levels), so every range of tiers has at least one more.
	var need := Tuning.recent_blueprints_excluded + 1
	var ranges: Array = [[1, 2], [3], [4], [5, 6], [7, 8], [9, 10]]
	for r: Array in ranges:
		var seen := {}
		for bp: LevelData in LevelCatalog.blueprints:
			for t: int in r:
				if LevelCatalog.suits_tier(bp, Tuning.tier(t)):
					seen[bp.id] = true
		check(seen.size() >= need, "tiers %s have %d boards after the skips, G7 needs at least %d" % [str(r), seen.size(), need])
		print("        boards for tiers %s after the skips: %d" % [str(r), seen.size()])


func test_acc_14_every_blueprint_id_is_its_file_name_and_there_are_43() -> void:
	var names := LevelCatalog.json_files("res://data/blueprints")
	check_eq(names.size(), 43, "43 blueprint files")
	for file: String in names:
		var level := LevelData.from_json(LevelCatalog.read_text(file))
		check(level != null, "%s parses" % file.get_file())
		if level != null:
			check_eq(level.id, file.get_file().get_basename(), "%s: the id is the file name" % file)
			check_eq(level.kind, LevelData.BLUEPRINT, "%s is a blueprint" % file)
	var tutorials := LevelCatalog.json_files("res://data/tutorial")
	check_eq(tutorials.size(), 8, "8 tutorial files")
	for n: int in range(1, 9):
		check_eq(tutorials[n - 1].get_file(), "tutorial-%d.json" % n, "tutorial file %d" % n)


func test_acc_19_prices_arrive_levels_free_counts_and_gifts() -> void:
	check_eq(int(Tuning.helpers["undo"]["price"]), 3, "Undo costs 3")
	check_eq(int(Tuning.helpers["extra_slot"]["price"]), 5, "Extra slot costs 5")
	check_eq(int(Tuning.helpers["screwdriver"]["price"]), 8, "Screwdriver costs 8")
	check_eq([int(Tuning.helpers["undo"]["first_level"]), int(Tuning.helpers["extra_slot"]["first_level"]), int(Tuning.helpers["screwdriver"]["first_level"])], [8, 15, 25], "arrival levels")
	for h: String in ["undo", "extra_slot", "screwdriver"]:
		check_eq(int(Tuning.helpers[h]["free"]), 2, "%s arrives with 2 free" % h)
	# 22c: the gifts at levels 50 and 100 are 2 Undos and 1 Extra slot, nothing else.
	check_eq(Tuning.gifts.size(), 2, "two gifts")
	for i: int in mini(2, Tuning.gifts.size()):
		var g: Dictionary = Tuning.gifts[i]
		check_eq(int(g["level"]), [50, 100][i], "gift %d level" % i)
		check_eq(int(g.get("undo", 0)), 2, "gift %d Undos" % i)
		check_eq(int(g.get("extra_slot", 0)), 1, "gift %d Extra slots" % i)
		check_eq(int(g.get("screwdriver", 0)), 0, "gift %d Screwdrivers" % i)
	var gdd := _flat()
	check(gdd.contains("Undo 3 stars, Extra slot 5, Screwdriver 8"), "the GDD names the prices")
	check(gdd.contains("\"gifts\": [{\"level\": 50, \"undo\": 2, \"extra_slot\": 1}, {\"level\": 100, \"undo\": 2, \"extra_slot\": 1}]"), "the GDD prints the gifts as the data has them")


func test_acc_26_the_daily_is_its_tier_the_same_twice_and_slack_1() -> void:
	for date: int in [20261021, 20261231, 20270101, 20280229, 20260101]:
		var a := LevelCatalog.get_level(LevelData.DAILY, date, "")
		var b := LevelCatalog.get_level(LevelData.DAILY, date, "")
		check_eq(var_to_str(a.level.to_dict()), var_to_str(b.level.to_dict()), "%d: the same level both times" % date)
		check_eq(a.level.tier, Tuning.daily_tier, "%d: the Daily's tier" % date)
		check_eq(a.level.group, Tuning.daily_group, "%d: the Daily's group" % date)
		check_eq(a.level.number, date, "%d: numbered by the date" % date)
		check_eq(a.level.tray_par, a.solve.fewest_tray_uses + Tuning.daily_slack, "%d: slack +%d" % [date, Tuning.daily_slack])
		check_eq(a.level.generator_version, Generator.GENERATOR_VERSION, "%d: version" % date)
		check_eq(a.level.tray_size, Tuning.tier(Tuning.daily_tier).tray, "%d: the Daily has its tier's tray" % date)
	var one := LevelCatalog.get_level(LevelData.DAILY, 20261021, "")
	var two := LevelCatalog.get_level(LevelData.DAILY, 20261022, "")
	check(var_to_str(one.level.to_dict()) != var_to_str(two.level.to_dict()), "another date is another puzzle")


func test_acc_27_relaxed_tiers_follow_the_band_has_5_slots_and_has_no_stars() -> void:
	for band: String in Tuning.BANDS:
		var span: Vector2i = Tuning.relaxed[band]
		for i: int in range(1, 16):
			var g := LevelCatalog.get_level(LevelData.RELAXED, i, band)
			check(g.level.tier >= span.x and g.level.tier <= span.y, "%s %d: tier %d in %s" % [band, i, g.level.tier, span])
			check_eq(g.level.kind, LevelData.RELAXED, "%s %d: kind" % [band, i])
			check_eq(g.level.tray_size, 5, "%s %d: Relaxed keeps 5 slots" % [band, i])
			check_eq(Stars.award(g.level, true, 1, 0, PackedStringArray()), Vector3i.ZERO, "%s %d: no stars" % [band, i])


func test_acc_18_a_replay_adds_only_the_difference() -> void:
	var save: Node = (load("res://src/save/save.gd") as GDScript).new()
	save.dir = "%sqa4_s5/" % tree.root.get_node("Save").get("dir")
	DirAccess.make_dir_recursive_absolute(save.dir)
	add_node(save)
	save.load_all()
	var level := LevelCatalog.get_level(LevelData.NUMBERED, 9, "").level
	check_eq(save.record_win(level, 40000, Vector3i(1, 0, 0)), 1, "first clear: 1 star")
	check_eq(save.record_win(level, 40000, Vector3i(1, 1, 1)), 2, "a better replay adds 2")
	check_eq(save.record_win(level, 40000, Vector3i(1, 0, 0)), 0, "a worse replay adds nothing")
	check_eq(save.record_win(level, 40000, Vector3i(1, 1, 0)), 0, "an equal total adds nothing")
	check_eq(save.star_bank(), 3, "the bank is 3")
	check_eq(int(save.level_record(9)["stars"]), 3, "the record keeps the best")
	check_eq(save.stars_earned(), 3, "stars earned counts the same")
	check(save.spend_stars(2), "spend 2")
	check_eq(save.star_bank(), 1, "bank 1")
	check_eq(save.stars_earned(), 3, "spending never lowers stars earned")
	check_eq(save.record_win(level, 1000, Vector3i(1, 1, 1)), 0, "after spending, a replay does not refund")
	check(not save.spend_stars(5), "cannot overspend")
	check_eq(save.star_bank(), 1, "and nothing was taken")


func test_acc_16_17_fast_at_exactly_par_and_clean_at_par_with_no_helpers() -> void:
	var level := LevelCatalog.get_level(LevelData.NUMBERED, 14, "").level
	var par := level.par_time_s * 1000
	check_eq(Stars.award(level, true, par, level.tray_par, PackedStringArray()), Vector3i(1, 1, 1), "exactly par and exactly tray par")
	check_eq(Stars.award(level, true, par + 1000, level.tray_par, PackedStringArray()), Vector3i(1, 0, 1), "par plus one second misses Fast")
	check_eq(Stars.award(level, true, par, level.tray_par + 1, PackedStringArray()), Vector3i(1, 1, 0), "one tray use over par misses Clean")
	for helper: String in ["undo", "extra_slot", "screwdriver"]:
		check_eq(Stars.award(level, true, par, 0, PackedStringArray([helper])), Vector3i(1, 1, 0), "%s costs Clean, not Fast" % helper)
