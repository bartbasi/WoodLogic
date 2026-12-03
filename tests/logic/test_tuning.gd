# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## data/tuning.json (GDD 9.4, 12 item 15a; docs/ARCHITECTURE.md 3.3 and 4.4).


const FIXTURE := "res://tests/logic/fixtures/tuning-v6.json"

## Set while a test has loaded other tuning; cleanup() loads data/tuning.json again.
var _changed := false


func _load_real() -> void:
	var errors := PackedStringArray()
	check(Tuning.load_text(FileAccess.get_file_as_string(Tuning.PATH), errors), "data/tuning.json loads: %s" % "; ".join(errors))


func test_15a_tuning_file_loads_and_matches_the_gdd() -> void:
	_load_real()
	# Section 3.
	check_eq([Tuning.tray_size, Tuning.open_boxes, Tuning.box_slots, Tuning.preview, Tuning.tutorial_levels], [5, 2, 3, 2, 8], "tray, open boxes, slots, preview, tutorial levels")
	# Section 6.1, row by row: tier, group, screws, colors, layers, fewest tray uses, novice
	# (the skill ladder of 3 December 2026: the test players' bands replace the novice rule).
	var rows := [
		[1, "easy", 15, 18, 3, 4, 1, 5, 0, 2, "either"],
		[2, "easy", 15, 18, 4, 4, 1, 5, 0, 3, "either"],
		[3, "easy", 15, 21, 4, 5, 1, 5, 1, 3, "either"],
		[4, "medium", 18, 21, 4, 5, 1, 5, 1, 4, "either"],
		[5, "medium", 18, 24, 5, 5, 1, 5, 1, 4, "either"],
		[6, "medium", 21, 27, 5, 6, 1, 5, 2, 5, "either"],
		[7, "hard", 24, 30, 6, 7, 1, 5, 2, 6, "either"],
		[8, "hard", 27, 33, 6, 7, 1, 5, 2, 6, "either"],
		[9, "expert", 27, 36, 7, 8, 1, 5, 3, 7, "either"],
		[10, "expert", 30, 36, 7, 8, 1, 5, 3, 7, "either"],
	]
	check_eq(Tuning.tiers.size(), 10, "ten tiers")
	for r: Array in rows:
		var t := Tuning.tier(r[0])
		var got := [t.tier, t.group, t.screws.x, t.screws.y, t.colors.x, t.colors.y, t.layers.x, t.layers.y, t.tray_uses.x, t.tray_uses.y, Tuning.NOVICE_NAMES[t.novice]]
		check_eq(got, r, "tier %d" % r[0])
	# Sections 6.3 and 6.8: the schedule, in the ranges form (see test_6_8_sawtooth_...).
	var starts := []
	for entry: Array in Tuning.sawtooth_ranges:
		starts.append(entry[0])
	check_eq(starts, [9, 11, 12, 16, 21, 31, 50, 75, 100], "the schedule's ranges")
	# Section 6.8: tray, least peak and skipped boards per tier, the Relaxed tray, the gifts.
	var trays := []
	var peaks := []
	var skips := []
	for t: Tuning.TierSpec in Tuning.tiers:
		trays.append(t.tray)
		peaks.append(t.peak.x)
		skips.append(",".join(t.skip))
	check_eq(trays, [5, 5, 4, 4, 3, 3, 3, 3, 3, 3], "trays")
	check_eq(peaks, [0, 0, 1, 1, 1, 2, 2, 2, 3, 3], "least peaks")
	check_eq(skips, ["lighthouse,rocket,sailboat,snowman", "house,pagoda,rocket,snowman", "lighthouse,rocket,snowman", "lighthouse,rocket", "barn,butterfly,crane,lighthouse,rocket,train", "barn,rings,train", "butterfly,crane,dominoes", "dominoes,falling-blocks,jellyfish,skyline,ziggurat", "bookshelf,catface,dominoes,falling-blocks,ferris-wheel,skyline,ziggurat", "catface,dominoes"], "boards each tier skips (the lead's 300 attempt profile of every board, and the boards that kept none of 300 under G10c and G11b)")
	check(LevelCatalog.load_all(), "the catalog loads")
	var dealt := []
	for t: Tuning.TierSpec in Tuning.tiers:
		var n := 0
		for bp: LevelData in LevelCatalog.blueprints:
			n += 1 if LevelCatalog.suits_tier(bp, t) else 0
		dealt.append(n)
	check_eq(dealt, [8, 8, 11, 8, 8, 8, 8, 10, 8, 9], "boards each tier suits, so deals")
	# Section 6.9 (G11): each tier's bands for the test players, its wave plans and far share.
	var bands := []
	var waves := []
	var far := []
	for t: Tuning.TierSpec in Tuning.tiers:
		bands.append([t.careless, t.one_ahead, t.digger])
		var plans := []
		for plan: PackedInt32Array in t.waves:
			plans.append(Array(plan))
		waves.append(plans)
		far.append(t.far)
	var none := Vector2i(-1, -1)
	check_eq(bands, [
		[Vector2i(45, 90), Vector2i(80, 100), none],
		[Vector2i(15, 50), Vector2i(75, 100), none],
		[Vector2i(5, 35), Vector2i(70, 100), none],
		[Vector2i(0, 25), Vector2i(65, 100), none],
		[Vector2i(0, 10), Vector2i(25, 80), Vector2i(70, 100)],
		[Vector2i(0, 10), Vector2i(0, 35), Vector2i(60, 100)],
		[Vector2i(0, 10), Vector2i(0, 15), Vector2i(25, 90)],
		[Vector2i(0, 10), Vector2i(0, 10), Vector2i(15, 50)],
		[Vector2i(0, 5), Vector2i(0, 10), Vector2i(5, 32)],
		[Vector2i(0, 5), Vector2i(0, 5), Vector2i(0, 13)],
	], "the bands: careless, one ahead, digger")
	check_eq(waves, [
		[[1], [1, 1]],
		[[1, 1], [1, 1, 1], [2]],
		[[1, 1], [1, 1, 1], [2], [2, 1]],
		[[1, 1, 1], [2, 1], [2]],
		[[2], [2, 1], [1, 1, 1], [2, 2]],
		[[2, 2], [3], [3, 1], [2, 1, 1]],
		[[3], [3, 2], [2, 2, 2], [3, 1]],
		[[3, 2], [3, 3], [3, 2, 1]],
		[[3, 3], [3, 3, 3], [3, 3, 2]],
		[[3, 3], [3, 3, 3], [3, 3, 2]],
	], "the wave plans")
	check_eq(far, [0, 0, 0, 0, 0, 0, 0, 50, 50, 50], "far tray colors, percent")
	# G11b and G10c (the designer, 3 December 2026): the second look without the digger, and a
	# ceiling of 2 on the least peak on tiers 5 and 6.
	check_eq([Tuning.second_look_margin, Tuning.second_look_games], [10, PackedInt32Array([128, 64, 0])], "the second look: margin, then careless, one ahead and digger games")
	var ceilings := []
	for t: Tuning.TierSpec in Tuning.tiers:
		ceilings.append(t.peak_max)
	check_eq(ceilings, [-1, -1, -1, -1, 2, 2, -1, -1, -1, -1], "peak_max per tier")
	var first := []
	for t: Tuning.TierSpec in Tuning.tiers:
		first.append(t.first_wave)
	check_eq(first, [1, 1, 1, 1, 1, 0, 0, 0, 0, 0], "first wave once one screw is taken on tiers 1 to 5; the designer's rule above")
	check_eq(Tuning.relaxed_tray, 5, "the Relaxed tray")
	check_eq(Tuning.gifts, [{"level": 50, "undo": 2, "extra_slot": 1, "screwdriver": 0}, {"level": 100, "undo": 2, "extra_slot": 1, "screwdriver": 0}], "gifts")
	# Sections 3 and 4 (S7, S8).
	check_eq(Tuning.tray_par_slack, [Vector2i(9, 2), Vector2i(31, 1)], "tray par slack")
	check_eq(Tuning.par_base_s, 10, "par base")
	check_eq(Tuning.par_tenths, {"easy": 35, "medium": 40, "hard": 45, "expert": 50}, "par seconds per screw, in tenths")
	check_eq(Tuning.par_round_s, 5, "par rounding")
	# Section 6.6.
	check_eq([Tuning.daily_tier, Tuning.daily_slack, Tuning.daily_group], [5, 1, "medium"], "daily")
	check_eq(Tuning.relaxed, {"easy": Vector2i(1, 3), "medium": Vector2i(4, 6), "hard": Vector2i(7, 8)}, "relaxed bands")
	# Section 5.
	check_eq(Tuning.helpers, {
		"undo": {"price": 3, "first_level": 8, "free": 2},
		"extra_slot": {"price": 5, "first_level": 15, "free": 2},
		"screwdriver": {"price": 8, "first_level": 25, "free": 2},
	}, "helpers")
	# Section 7.
	var unlocks := PackedStringArray()
	for u: Dictionary in Tuning.unlocks:
		unlocks.append("%s %s %s" % [u["what"], u["id"], ("level %d" % u["level"]) if u.has("level") else ("streak %d" % u["best_streak"])])
	check_eq(unlocks, PackedStringArray(["wood oak level 0", "metal steel level 0", "wood walnut level 10", "metal brass level 25", "wood maple level 50", "wood cherry level 100", "wood ebony level 150", "metal copper streak 3", "metal black streak 7"]), "unlocks")
	check_eq(Tuning.modes_open_after_level, 8, "modes open after level 8")
	check_eq(Tuning.recent_blueprints_excluded, 5, "G7 looks back 5 levels")


func test_6_8_sawtooth_tiers_follow_barts_schedule() -> void:
	_load_real()
	# GDD 6.8 (the skill ladder): levels 9 to 20 one by one, then (n - 1) mod 5 inside each range.
	var expected := [1, 1, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4]
	for i: int in expected.size():
		check_eq(Tuning.tier_for_level(9 + i), expected[i], "tier of level %d" % (9 + i))
	var cycles := {21: [5, 5, 5, 5, 6], 31: [5, 6, 6, 6, 7], 50: [6, 7, 7, 7, 8], 75: [7, 8, 8, 8, 9], 100: [7, 8, 8, 9, 10]}
	var ends := {21: 30, 31: 49, 50: 74, 75: 99, 100: 400}
	for first: int in cycles:
		for n: int in range(first, int(ends[first]) + 1):
			check_eq(Tuning.tier_for_level(n), cycles[first][(n - 1) % 5], "tier of level %d" % n)
	check_eq(Tuning.tier_for_level(10000), Tuning.tier_for_level(10000 - 5), "the cycle holds far out")


func test_s7_s8_slack_and_par_time_by_level_and_group() -> void:
	_load_real()
	check_eq([Tuning.slack_for_level(9), Tuning.slack_for_level(30), Tuning.slack_for_level(31), Tuning.slack_for_level(100), Tuning.slack_for_level(101), Tuning.slack_for_level(5000)], [2, 2, 1, 1, 1, 1], "slack")
	check_eq(Tuning.par_time_for(18, "medium"), 85, "18 screws medium: 82, so 85")
	check_eq(Tuning.par_time_for(30, "hard"), 145, "30 screws hard")
	check_eq(Tuning.par_time_for(36, "expert"), 190, "36 screws expert")
	check_eq(Tuning.par_time_for(12, "easy"), 55, "12 screws easy: 52, so 55")


func test_15a_a_bad_tuning_file_is_caught_and_changes_nothing() -> void:
	_load_real()
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	var before := _state()
	var edits := {
		"format 2": func(d: Dictionary) -> void: d["format"] = 2,
		"missing tray_size": func(d: Dictionary) -> void: d.erase("tray_size"),
		"unknown key": func(d: Dictionary) -> void: d["extra"] = 1,
		"tray_size 0": func(d: Dictionary) -> void: d["tray_size"] = 0,
		"nine tiers": func(d: Dictionary) -> void: (d["tiers"] as Array).pop_back(),
		"tier out of order": func(d: Dictionary) -> void: d["tiers"][3]["tier"] = 5,
		"novice maybe": func(d: Dictionary) -> void: d["tiers"][0]["novice"] = "maybe",
		"low above high": func(d: Dictionary) -> void: d["tiers"][2]["screws"] = [18, 15],
		"fractional screws": func(d: Dictionary) -> void: d["tiers"][2]["screws"] = [15.5, 18],
		"more colors than screws allow": func(d: Dictionary) -> void: d["tiers"][0]["colors"] = [7, 7],
		"a range of six": func(d: Dictionary) -> void: (d["sawtooth"]["ranges"][4][1] as Array).append(6),
		"ranges not rising": func(d: Dictionary) -> void: d["sawtooth"]["ranges"][3][0] = 11,
		"slack starts at 10": func(d: Dictionary) -> void: d["tray_par_slack"][0] = [10, 2],
		"per screw 3.33": func(d: Dictionary) -> void: d["par_time"]["per_screw_s"]["easy"] = 3.33,
		"no expert par": func(d: Dictionary) -> void: (d["par_time"]["per_screw_s"] as Dictionary).erase("expert"),
		"daily group": func(d: Dictionary) -> void: d["daily"]["group"] = "tough",
		"relaxed band missing": func(d: Dictionary) -> void: (d["relaxed"] as Dictionary).erase("hard"),
		"helper missing": func(d: Dictionary) -> void: (d["helpers"] as Dictionary).erase("screwdriver"),
		"negative price": func(d: Dictionary) -> void: d["helpers"]["undo"]["price"] = -1,
		"unlock with both": func(d: Dictionary) -> void: d["unlocks"][2]["best_streak"] = 3,
		"unlock bad id": func(d: Dictionary) -> void: d["unlocks"][2]["id"] = "Walnut",
		"recent 11": func(d: Dictionary) -> void: d["recent_blueprints_excluded"] = 11,
		"careless low above high": func(d: Dictionary) -> void: d["tiers"][0]["careless"] = [90, 45],
		"careless above 100": func(d: Dictionary) -> void: d["tiers"][0]["careless"] = [0, 101],
		"careless below 0": func(d: Dictionary) -> void: d["tiers"][0]["careless"] = [-5, 10],
		"one ahead fraction": func(d: Dictionary) -> void: d["tiers"][4]["one_ahead"] = [35.5, 80],
		"digger not a range": func(d: Dictionary) -> void: d["tiers"][4]["digger"] = 70,
		"waves not a list": func(d: Dictionary) -> void: d["tiers"][0]["waves"] = 1,
		"an empty wave plan": func(d: Dictionary) -> void: d["tiers"][0]["waves"] = [[]],
		"a wave plan not a list": func(d: Dictionary) -> void: d["tiers"][0]["waves"] = [1],
		"a wave of depth 0": func(d: Dictionary) -> void: d["tiers"][0]["waves"] = [[0]],
		"a wave deeper than the tray": func(d: Dictionary) -> void: d["tiers"][4]["waves"] = [[4]],
		"a fractional depth": func(d: Dictionary) -> void: d["tiers"][4]["waves"] = [[1.5]],
		"seven waves": func(d: Dictionary) -> void: d["tiers"][0]["waves"] = [[1, 1, 1, 1, 1, 1, 1]],
		"far 101": func(d: Dictionary) -> void: d["tiers"][7]["far"] = 101,
		"far fraction": func(d: Dictionary) -> void: d["tiers"][7]["far"] = 50.5,
		"first wave 0": func(d: Dictionary) -> void: d["tiers"][0]["first_wave"] = 0,
		"first wave negative": func(d: Dictionary) -> void: d["tiers"][0]["first_wave"] = -1,
		"first wave too late": func(d: Dictionary) -> void: d["tiers"][0]["first_wave"] = Tuning.MAX_FIRST_WAVE + 1,
		"first wave fraction": func(d: Dictionary) -> void: d["tiers"][0]["first_wave"] = 1.5,
		"first wave text": func(d: Dictionary) -> void: d["tiers"][0]["first_wave"] = "1",
		"second look not an object": func(d: Dictionary) -> void: d["second_look"] = 10,
		"second look missing digger": func(d: Dictionary) -> void: d["second_look"] = {"margin": 10, "careless": 128, "one_ahead": 64},
		"second look extra key": func(d: Dictionary) -> void: d["second_look"] = {"margin": 10, "careless": 128, "one_ahead": 64, "digger": 48, "random": 1},
		"second look margin 0": func(d: Dictionary) -> void: d["second_look"] = {"margin": 0, "careless": 128, "one_ahead": 64, "digger": 48},
		"second look margin too wide": func(d: Dictionary) -> void: d["second_look"] = {"margin": Tuning.MAX_SECOND_LOOK_MARGIN + 1, "careless": 128, "one_ahead": 64, "digger": 48},
		"second look negative games": func(d: Dictionary) -> void: d["second_look"] = {"margin": 10, "careless": -1, "one_ahead": 64, "digger": 48},
		"second look too many games": func(d: Dictionary) -> void: d["second_look"] = {"margin": 10, "careless": Tuning.MAX_SECOND_LOOK_GAMES + 1, "one_ahead": 64, "digger": 48},
		"second look fraction": func(d: Dictionary) -> void: d["second_look"] = {"margin": 10, "careless": 128, "one_ahead": 64.5, "digger": 48},
		"peak max 0": func(d: Dictionary) -> void: d["tiers"][4]["peak_max"] = 0,
		"peak max above the tray": func(d: Dictionary) -> void: d["tiers"][4]["peak_max"] = 4,
		"peak max below the floor": func(d: Dictionary) -> void: d["tiers"][8]["peak_max"] = 2,
		"peak max fraction": func(d: Dictionary) -> void: d["tiers"][4]["peak_max"] = 2.5,
		"peak max without waves": _ceiling_without_waves,
	}
	for label: String in edits:
		var d: Dictionary = good.duplicate(true)
		(edits[label] as Callable).call(d)
		var errors := PackedStringArray()
		check(not Tuning.load_text(JSON.stringify(d), errors) and not errors.is_empty(), "rejected: " + label)
		check_eq(_state(), before, "nothing changed after: " + label)
	var errors := PackedStringArray()
	check(not Tuning.load_text("{", errors), "not JSON")
	check(not Tuning.load_text("[]", errors), "not an object")
	check_eq(_state(), before, "nothing changed")


## A bad edit: a ceiling on a tier with no wave plans (the version 7 path has no G10c).
func _ceiling_without_waves(d: Dictionary) -> void:
	d["tiers"][4]["waves"] = []
	d["tiers"][4]["peak_max"] = 2


func _state() -> String:
	var tiers := PackedStringArray()
	for t: Tuning.TierSpec in Tuning.tiers:
		tiers.append("%d %s %s %s %s %s %d %d %s %s %s %s %s %s %d %d %d" % [t.tier, t.group, t.screws, t.colors, t.layers, t.tray_uses, t.novice, t.tray, t.peak, t.skip, t.careless, t.one_ahead, t.digger, t.waves, t.far, t.first_wave, t.peak_max])
	return var_to_str([Tuning.second_look_margin, Tuning.second_look_games, Tuning.gifts, Tuning.tray_size, Tuning.relaxed_tray, Tuning.open_boxes, Tuning.box_slots, Tuning.preview, Tuning.tutorial_levels, tiers, Tuning.sawtooth_steps, Tuning.sawtooth_bases, Tuning.sawtooth_ranges, Tuning.tray_par_slack, Tuning.par_base_s, Tuning.par_tenths, Tuning.par_round_s, Tuning.daily_tier, Tuning.daily_slack, Tuning.daily_group, Tuning.relaxed, Tuning.helpers, Tuning.unlocks, Tuning.modes_open_after_level, Tuning.recent_blueprints_excluded])


func test_6_8_a_tier_without_tray_peak_or_skip_keeps_the_old_meaning() -> void:
	# A tier row written before Phase 5: the tuning's tray, no peak, no board skipped; and a file
	# without gifts or relaxed_tray gives none.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	for row: Dictionary in d["tiers"]:
		for key: String in ["tray", "peak", "skip"]:
			row.erase(key)
	d.erase("gifts")
	d.erase("relaxed_tray")
	var errors := PackedStringArray()
	check(Tuning.load_text(JSON.stringify(d), errors), "loads: %s" % "; ".join(errors))
	_changed = true
	for t: Tuning.TierSpec in Tuning.tiers:
		check_eq([t.tray, t.peak, t.skip.size()], [Tuning.tray_size, Vector2i(0, -1), 0], "tier %d" % t.tier)
	check_eq([Tuning.gifts.size(), Tuning.relaxed_tray], [0, 0], "no gifts, no Relaxed tray of its own")


func test_g11_a_tier_without_bands_or_waves_asks_for_none() -> void:
	# A tier row written before version 8: no band for any test player, no wave plan (the
	# generator colors it as version 7 did), no far tray colors.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	for row: Dictionary in d["tiers"]:
		for key: String in ["careless", "one_ahead", "digger", "waves", "far", "peak_max"]:
			row.erase(key)
	var errors := PackedStringArray()
	check(Tuning.load_text(JSON.stringify(d), errors), "loads: %s" % "; ".join(errors))
	_changed = true
	for t: Tuning.TierSpec in Tuning.tiers:
		check_eq([t.careless, t.one_ahead, t.digger, t.waves.size(), t.far, t.has_bands()], [Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1), 0, 0, false], "tier %d" % t.tier)
		check(not Generator.uses_waves(t.tier), "tier %d is made as version 7 made it" % t.tier)
	# An empty list of plans is allowed and means the same.
	var empty: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	empty["tiers"][2]["waves"] = []
	check(Tuning.load_text(JSON.stringify(empty), errors), "an empty plan list loads: %s" % "; ".join(errors))
	check(not Generator.uses_waves(3) and Generator.uses_waves(4), "tier 3 has no waves, tier 4 has")
	# The old fixture (version 6 numbers) loads too, with no bands or waves.
	check(Tuning.load_text(FileAccess.get_file_as_string(FIXTURE), errors), "the fixture loads: %s" % "; ".join(errors))
	for t: Tuning.TierSpec in Tuning.tiers:
		check(not t.has_bands() and t.waves.is_empty(), "fixture tier %d: no bands, no waves" % t.tier)
	# band() and copy().
	_load_real()
	var five := Tuning.tier(5)
	check_eq([five.band(Solver.CARELESS), five.band(Solver.ONE_AHEAD), five.band(Solver.DIGGER)], [five.careless, five.one_ahead, five.digger], "band() by player")
	var c := five.copy()
	check_eq([c.careless, c.one_ahead, c.digger, c.waves, c.far, c.first_wave], [five.careless, five.one_ahead, five.digger, five.waves, five.far, five.first_wave], "copy() keeps the new fields")


func test_g11_first_wave_is_optional_and_strict() -> void:
	# The lead's "first_wave" (from the attempt profile): the screws taken before a tier's first
	# wave may fire. Absent is 0, the designer's rule; present is a whole number from 1.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	for row: Dictionary in d["tiers"]:
		row.erase("first_wave")
	var errors := PackedStringArray()
	check(Tuning.load_text(JSON.stringify(d), errors), "loads without it: %s" % "; ".join(errors))
	_changed = true
	for t: Tuning.TierSpec in Tuning.tiers:
		check_eq(t.first_wave, 0, "tier %d: the designer's rule" % t.tier)
	for i: int in 5:
		d["tiers"][i]["first_wave"] = 1
	d["tiers"][7]["first_wave"] = Tuning.MAX_FIRST_WAVE
	check(Tuning.load_text(JSON.stringify(d), errors), "loads with it: %s" % "; ".join(errors))
	var got := []
	for t: Tuning.TierSpec in Tuning.tiers:
		got.append(t.first_wave)
	check_eq(got, [1, 1, 1, 1, 1, 0, 0, Tuning.MAX_FIRST_WAVE, 0, 0], "first_wave per tier")
	check_eq(Tuning.tier(3).copy().first_wave, 1, "copy() keeps it")


func test_g11b_g10c_second_look_and_peak_max_are_optional_and_strict() -> void:
	# The designer's two rules of 3 December 2026 (qa-7 F1 and F3). Without the keys: no second
	# look and no ceiling, so the levels are those of before.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Tuning.PATH))
	d.erase("second_look")
	for row: Dictionary in d["tiers"]:
		row.erase("peak_max")
	var errors := PackedStringArray()
	check(Tuning.load_text(JSON.stringify(d), errors), "loads without them: %s" % "; ".join(errors))
	_changed = true
	check_eq([Tuning.second_look_margin, Tuning.second_look_games], [0, PackedInt32Array([0, 0, 0])], "no second look")
	for t: Tuning.TierSpec in Tuning.tiers:
		check_eq(t.peak_max, -1, "tier %d: no ceiling" % t.tier)
	var without := Tuning.data_hash
	d["second_look"] = {"margin": 10, "careless": 128, "one_ahead": 64, "digger": 48}
	d["tiers"][4]["peak_max"] = 2
	d["tiers"][5]["peak_max"] = 2
	check(Tuning.load_text(JSON.stringify(d), errors), "loads with them: %s" % "; ".join(errors))
	check_eq([Tuning.second_look_margin, Tuning.second_look_games], [10, PackedInt32Array([128, 64, 48])], "the second look by player")
	var ceilings := []
	for t: Tuning.TierSpec in Tuning.tiers:
		ceilings.append(t.peak_max)
	check_eq(ceilings, [-1, -1, -1, -1, 2, 2, -1, -1, -1, -1], "peak_max per tier")
	check_eq(Tuning.tier(5).copy().peak_max, 2, "copy() keeps it")
	check(Tuning.data_hash != without, "both change what an attempt does, so the hints table's fingerprint")
	# A count of 0 leaves that player out of the second look.
	d["second_look"]["digger"] = 0
	check(Tuning.load_text(JSON.stringify(d), errors), "a count of 0 loads: %s" % "; ".join(errors))
	check_eq(Tuning.second_look_games, PackedInt32Array([128, 64, 0]), "no second look for the digger")


func test_6_8_fixture_trays_peaks_and_ranges() -> void:
	# The Phase 5 schedule as a fixture (Bart, 22 October 2026), until data/tuning.json has it.
	var errors := PackedStringArray()
	check(Tuning.load_text(FileAccess.get_file_as_string(FIXTURE), errors), "the fixture loads: %s" % "; ".join(errors))
	_changed = true
	var trays := []
	var peaks := []
	for t: Tuning.TierSpec in Tuning.tiers:
		trays.append(t.tray)
		peaks.append(t.peak.x)
	check_eq(trays, [5, 5, 4, 4, 3, 3, 3, 3, 3, 3], "trays by tier")
	check_eq(peaks, [0, 0, 0, 1, 1, 1, 2, 2, 3, 3], "least peaks by tier")
	check_eq(Tuning.tier(4).peak.y, -1, "a single number gives no most")
	check_eq(Tuning.tray_size, 5, "the tutorial's tray")
	# GDD 6.8: 9 to 20 level by level, then (n - 1) mod 5 inside each range.
	var expected := {9: 1, 10: 1, 11: 2, 12: 3, 15: 3, 16: 4, 20: 4, 21: 5, 22: 5, 23: 5, 24: 6, 25: 6, 26: 5, 49: 6, 50: 8, 51: 7, 54: 8, 99: 8, 100: 10, 101: 9, 104: 10, 1001: 9}
	for n: int in expected:
		check_eq(Tuning.tier_for_level(n), expected[n], "tier of level %d" % n)
	# The range a level is in has the tray and peak of Bart's schedule.
	var schedule := [[9, 11, 5, 0], [12, 15, 4, 0], [16, 20, 4, 1], [21, 49, 3, 1], [50, 99, 3, 2], [100, 400, 3, 3]]
	for row: Array in schedule:
		for n: int in range(row[0], int(row[1]) + 1):
			var spec := Tuning.tier(Tuning.tier_for_level(n))
			if spec.tray != row[2] or spec.peak.x != row[3]:
				check(false, "level %d: tray %d and peak %d, expected %d and %d" % [n, spec.tray, spec.peak.x, row[2], row[3]])
	check_eq([Tuning.tier(Tuning.daily_tier).tray, Tuning.tier(Tuning.daily_tier).peak.x], [3, 1], "the daily's tier: 3 slots, peak 1")


func test_6_8_bad_trays_peaks_and_ranges_are_caught() -> void:
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	_load_real()
	var before := _state()
	var edits := {
		"tray 0": func(d: Dictionary) -> void: d["tiers"][4]["tray"] = 0,
		"tray 8": func(d: Dictionary) -> void: d["tiers"][4]["tray"] = 8,
		"peak above tray": func(d: Dictionary) -> void: d["tiers"][4]["peak"] = 4,
		"peak range low above high": func(d: Dictionary) -> void: d["tiers"][4]["peak"] = [2, 1],
		"peak range above tray": func(d: Dictionary) -> void: d["tiers"][4]["peak"] = [1, 4],
		"peak fraction": func(d: Dictionary) -> void: d["tiers"][4]["peak"] = 1.5,
		"relaxed_tray 0": func(d: Dictionary) -> void: d["relaxed_tray"] = 0,
		"ranges and steps": func(d: Dictionary) -> void: d["sawtooth"]["steps"] = [-2, -1, 0, 1, 2],
		"ranges start late": func(d: Dictionary) -> void: d["sawtooth"]["ranges"][0][0] = 10,
		"ranges not rising": func(d: Dictionary) -> void: d["sawtooth"]["ranges"][2][0] = 20,
		"one by one too short": func(d: Dictionary) -> void: (d["sawtooth"]["ranges"][0][1] as Array).pop_back(),
		"last entry not five": func(d: Dictionary) -> void: (d["sawtooth"]["ranges"][3][1] as Array).append(10),
		"tier 11": func(d: Dictionary) -> void: d["sawtooth"]["ranges"][1][1][0] = 11,
		"skip not a list": func(d: Dictionary) -> void: d["tiers"][6]["skip"] = "skyline",
		"skip bad id": func(d: Dictionary) -> void: d["tiers"][6]["skip"] = ["Skyline"],
		"skip twice": func(d: Dictionary) -> void: d["tiers"][6]["skip"] = ["skyline", "skyline"],
		"gifts not a list": func(d: Dictionary) -> void: d["gifts"] = {"level": 50},
		"gift without level": func(d: Dictionary) -> void: d["gifts"] = [{"undo": 2}],
		"gift of nothing": func(d: Dictionary) -> void: d["gifts"] = [{"level": 50}],
		"gift of a coin": func(d: Dictionary) -> void: d["gifts"] = [{"level": 50, "coin": 1}],
		"gifts not rising": func(d: Dictionary) -> void: d["gifts"] = [{"level": 100, "undo": 1}, {"level": 50, "undo": 1}],
		"gift too big": func(d: Dictionary) -> void: d["gifts"] = [{"level": 50, "undo": 101}],
	}
	for label: String in edits:
		var d: Dictionary = good.duplicate(true)
		(edits[label] as Callable).call(d)
		var errors := PackedStringArray()
		check(not Tuning.load_text(JSON.stringify(d), errors) and not errors.is_empty(), "rejected: " + label)
		check_eq(_state(), before, "nothing changed after: " + label)
	var with_relaxed: Dictionary = good.duplicate(true)
	with_relaxed["relaxed_tray"] = 5
	var errors := PackedStringArray()
	check(Tuning.load_text(JSON.stringify(with_relaxed), errors), "a relaxed_tray loads: %s" % "; ".join(errors))
	_changed = true
	check_eq(Tuning.relaxed_tray, 5, "relaxed_tray")
	var ranged: Dictionary = good.duplicate(true)
	ranged["tiers"][6]["peak"] = [2, 3]
	check(Tuning.load_text(JSON.stringify(ranged), errors), "a peak range loads: %s" % "; ".join(errors))
	check_eq(Tuning.tier(7).peak, Vector2i(2, 3), "least and most")


func cleanup() -> void:
	if _changed:
		_load_real()
		_changed = false
	await super()
