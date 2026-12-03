# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## Phase 8 checks that can only pass on the FINAL build of the engine's data: the hints table
## loaded and matching, no numbered level from 9 to 400 falling back, the stored fallback levels
## rebuilt for generator version 8 and inside their tiers' bands, and random tapping losing on
## every sampled level, stored ones included. Until that build exists these fail on purpose, each
## saying what is missing; nothing here is bent to pass. Run them alone with
##   bash tools/test.sh test_qa7_final
## Without the hints table (LevelCatalog.hints_status "loaded") the long ones stop at once instead
## of searching 390 levels for minutes.

const NUMBERED_TO := 400
const PLAYERS: Array[int] = [Solver.CARELESS, Solver.ONE_AHEAD, Solver.DIGGER]


func _hints_ready() -> bool:
	check_eq(LevelCatalog.hints_status, "loaded", "waiting for the final build: the hints table (src/logic/hints.json) must be loaded and match generator version %d and the data" % Generator.GENERATOR_VERSION)
	return LevelCatalog.hints_status == "loaded" and LevelCatalog.hints != null


func test_final_build_the_hints_table_covers_every_numbered_level_and_a_year_of_dailies() -> void:
	if not _hints_ready():
		return
	var t := LevelCatalog.hints
	check_eq(t.generator_version, Generator.GENERATOR_VERSION, "the table's generator version")
	check(t.numbered_from <= Tuning.tutorial_levels + 1, "the table starts at level %d, not after level %d" % [t.numbered_from, Tuning.tutorial_levels + 1])
	check(t.numbered_from + t.numbered.size() > NUMBERED_TO, "the table reaches level %d (it holds %d levels from %d)" % [NUMBERED_TO, t.numbered.size(), t.numbered_from])
	var none := 0
	var not_found := 0
	for n: int in range(Tuning.tutorial_levels + 1, NUMBERED_TO + 1):
		var h := LevelCatalog.hint_for(LevelData.NUMBERED, n)
		if h == LevelHints.NONE:
			none += 1
		elif h == LevelHints.NOT_FOUND:
			not_found += 1
	check_eq(none, 0, "numbered levels with no hint")
	check_eq(not_found, 0, "numbered levels whose hint says no attempt was kept (they would be stored levels)")
	check(t.daily_from > 0 and t.daily.size() >= 365, "the table holds a year of dailies (%d from %d)" % [t.daily.size(), t.daily_from])


## 22f: a numbered level is inside its tier's ranges (G1: screws, colors, layers; G3: fewest tray
## uses; the tray), and its tier is the schedule's.
func _check_rules(g: GeneratedLevel, n: int) -> void:
	var level := g.level
	var where := "numbered %d" % n
	var spec := Tuning.tier(Tuning.tier_for_level(n))
	check_eq(level.tier, spec.tier, "%s: tier" % where)
	check(level.screw_count() >= spec.screws.x and level.screw_count() <= spec.screws.y, "%s: G1, %d screws, wanted %s" % [where, level.screw_count(), str(spec.screws)])
	check(level.color_count() >= spec.colors.x and level.color_count() <= spec.colors.y, "%s: G1, %d colors, wanted %s" % [where, level.color_count(), str(spec.colors)])
	check(level.layer_count() >= spec.layers.x and level.layer_count() <= spec.layers.y, "%s: G1, %d layers, wanted %s" % [where, level.layer_count(), str(spec.layers)])
	var wanted := Generator.acceptance_range(spec.tier)
	check(g.solve.solved and g.solve.complete and g.solve.fewest_tray_uses >= wanted.x and g.solve.fewest_tray_uses <= wanted.y, "%s: G3, fewest tray uses %d, wanted %s" % [where, g.solve.fewest_tray_uses, str(wanted)])
	check_eq(level.tray_size, spec.tray, "%s: tray" % where)
	check(QaSample.board_allowed(level), "%s: on %s, a board 22f keeps out of numbered levels (tier %d)" % [where, level.blueprint_id, level.tier])


func test_final_build_no_numbered_level_from_9_to_400_falls_back() -> void:
	if not _hints_ready():
		return
	var fell := PackedInt32Array()
	var searched := PackedInt32Array()
	var slowest := 0
	var total := 0
	for n: int in range(Tuning.tutorial_levels + 1, NUMBERED_TO + 1):
		var g := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		check(g != null and g.level != null, "numbered %d: a level" % n)
		if g == null or g.level == null:
			continue
		total += g.gen_ms
		slowest = maxi(slowest, g.gen_ms)
		if g.fell_back:
			fell.append(n)
		elif not g.by_hint:
			searched.append(n)
		_check_rules(g, n)
	print("        levels 9 to %d: %d ms in all, slowest %d ms; %d fell back, %d were searched for although the table had a hint" % [NUMBERED_TO, total, slowest, fell.size(), searched.size()])
	check_eq(Array(fell), [], "numbered levels that fell back to a stored level")
	check_eq(Array(searched), [], "numbered levels that were searched for instead of made from their hint")


func test_final_build_numbered_levels_from_401_to_3000_are_kept_attempts_made_from_their_hint() -> void:
	# GDD 22i: no numbered level from 9 to 3000 comes from the stored pool. 9 to 400 is every level
	# (above); past it, every 13th.
	if not _hints_ready():
		return
	var fell := PackedInt32Array()
	var searched := PackedInt32Array()
	for n: int in range(401, 3001, 13):
		var g := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		check(g != null and g.level != null, "numbered %d: a level" % n)
		if g == null or g.level == null:
			continue
		if g.fell_back:
			fell.append(n)
		elif not g.by_hint:
			searched.append(n)
		_check_rules(g, n)
	check_eq(Array(fell), [], "levels past 400 that fell back to a stored level")
	check_eq(Array(searched), [], "levels past 400 that were searched for instead of made from their hint")


func test_final_build_first_wave_is_1_on_tiers_1_to_5_and_unset_on_6_to_10() -> void:
	# GDD 22j (6.9.3, 6.9.9).
	for t: int in range(1, 11):
		check_eq(Tuning.tier(t).first_wave, 1 if t <= 5 else 0, "tier %d first_wave" % t)


func test_final_build_the_dailies_of_three_years_are_kept_attempts_made_from_their_hint() -> void:
	if not _hints_ready():
		return
	var first := Seeds.day_number(2026, 12, 3)
	var fell := PackedInt32Array()
	var slowest := 0
	for d: int in range(0, 1096, 15):
		var date := Seeds.date_of_day(first + d)
		var g := LevelCatalog.get_level(LevelData.DAILY, date, "")
		check(g != null and g.level != null, "daily %d: a level" % date)
		if g == null or g.level == null:
			continue
		slowest = maxi(slowest, g.gen_ms)
		if g.fell_back or not g.by_hint:
			fell.append(date)
	print("        74 dailies over three years: slowest %d ms, %d not made from their hint" % [slowest, fell.size()])
	check_eq(Array(fell), [], "dailies that fell back or were searched for")


func test_final_build_a_hinted_level_is_the_level_a_search_finds() -> void:
	if not _hints_ready():
		return
	var saved := LevelCatalog.hints
	var status := LevelCatalog.hints_status
	var pairs: Array[Array] = []
	for n: int in [9, 21, 35, 50, 100]:
		var hinted := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		LevelCatalog.hints = null
		var searched := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		LevelCatalog.hints = saved
		LevelCatalog.hints_status = status
		pairs.append([n, hinted, searched])
	check(LevelCatalog.hints == saved, "the table is back")
	var compared := 0
	for p: Array in pairs:
		var hinted: GeneratedLevel = p[1]
		var searched: GeneratedLevel = p[2]
		check(hinted.by_hint, "numbered %d: made from its hint" % p[0])
		if searched.fell_back:
			continue
		compared += 1
		check_eq(var_to_str(hinted.level.to_dict()), var_to_str(searched.level.to_dict()), "numbered %d: the hinted level is the searched level" % p[0])
		check_eq(hinted.attempt, searched.attempt, "numbered %d: the same attempt" % p[0])
	check(compared >= 1, "%d of %d levels could be searched without the table and compared (at least one is needed)" % [compared, pairs.size()])


## Adds one problem under a heading (the stored pools hold hundreds of checks; the report names
## each heading once, with a count and the first few).
func _note(found: Dictionary, heading: String, message: String) -> void:
	var list: PackedStringArray = found.get(heading, PackedStringArray())
	list.append(message)
	found[heading] = list


func _report(found: Dictionary) -> void:
	for heading: String in found:
		var list: PackedStringArray = found[heading]
		check(false, "%s: %d stored levels, for example %s" % [heading, list.size(), "; ".join(list.slice(0, 3))])


func test_final_build_the_stored_fallback_levels_are_version_8_levels_inside_their_tiers_and_bands() -> void:
	var total := 0
	var found := {}
	for t: int in range(1, 11):
		var spec := Tuning.tier(t)
		var pool: Array = LevelCatalog.fallback[t - 1]
		check(pool.size() >= 1, "tier %d has stored levels" % t)
		for stored: GeneratedLevel in pool:
			total += 1
			var level := stored.level
			var where := "tier %d %s" % [t, level.blueprint_id]
			if level.tier != t:
				_note(found, "tier", "%s: tier %d" % [where, level.tier])
			if level.generator_version != Generator.GENERATOR_VERSION:
				_note(found, "made by another generator version than %d" % Generator.GENERATOR_VERSION, "%s: version %d" % [where, level.generator_version])
			if not (stored.solve.solved and stored.solve.complete):
				_note(found, "not solved with a complete search", where)
			if level.tray_size != spec.tray:
				_note(found, "tray is not the tier's", "%s: %d slots, wanted %d" % [where, level.tray_size, spec.tray])
			if level.screw_count() < spec.screws.x or level.screw_count() > spec.screws.y:
				_note(found, "G1 screws outside the tier's range", "%s: %d screws, wanted %s" % [where, level.screw_count(), str(spec.screws)])
			if level.color_count() < spec.colors.x or level.color_count() > spec.colors.y:
				_note(found, "G1 colors outside the tier's range", "%s: %d colors, wanted %s" % [where, level.color_count(), str(spec.colors)])
			var wanted := Generator.acceptance_range(t)
			if stored.solve.fewest_tray_uses < wanted.x or stored.solve.fewest_tray_uses > wanted.y:
				_note(found, "G3 fewest tray uses outside the tier's range", "%s: %d, wanted %s" % [where, stored.solve.fewest_tray_uses, str(wanted)])
			if not QaSample.board_allowed(level):
				_note(found, "on a board 22f keeps out of numbered levels and Dailies (a numbered level that falls back would show it)", where)
			var solver := Solver.prepared(level)
			if solver == null:
				_note(found, "cannot be modeled", where)
				continue
			for player: int in PLAYERS:
				var band := spec.band(player)
				if band.x < 0:
					continue
				var pct := solver.share(player, band, Tuning.second_look_games[player], Tuning.second_look_margin) * 100.0
				if pct < band.x - 0.0001 or pct > band.y + 0.0001:
					_note(found, "G11 the %s player's share is outside the band" % Solver.PLAYER_NAMES[player], "%s: %.1f%%, wanted %s" % [where, pct, str(band)])
	check(total >= 20, "%d stored levels looked at" % total)
	# Relaxed's own pools: played with Relaxed's tray, solved, not held to the bands.
	for t: int in range(1, 11):
		for stored: GeneratedLevel in LevelCatalog.relaxed_fallback[t - 1]:
			var where := "tier %d Relaxed pool %s" % [t, stored.level.blueprint_id]
			if stored.level.tray_size != Tuning.relaxed_tray:
				_note(found, "Relaxed pool: tray is not Relaxed's", where)
			if not (stored.solve.solved and stored.solve.complete):
				_note(found, "Relaxed pool: not solved", where)
			if stored.level.generator_version != Generator.GENERATOR_VERSION:
				_note(found, "Relaxed pool: made by another generator version", "%s: version %d" % [where, stored.level.generator_version])
	_report(found)


func test_final_build_every_sampled_level_is_a_kept_attempt_and_random_tapping_loses_on_all() -> void:
	var from_21: Array[float] = []
	var fell := PackedStringArray()
	var items: Array[Array] = []
	for n: int in QaSample.numbered_numbers():
		items.append([LevelData.NUMBERED, n])
	for d: int in QaSample.daily_dates():
		items.append([LevelData.DAILY, d])
	for item: Array in items:
		var g := QaSample.level(int(item[0]), int(item[1]))
		var where := QaSample.where(int(item[0]), int(item[1]))
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null:
			continue
		if g.fell_back:
			fell.append(where)
		var entry := BotEntry.new()
		entry.level = g.level
		entry.solve = g.solve
		entry.label = where
		var won := 0
		for i: int in 200:
			if BotRunner.play(entry, RandomBot.new(20261203 + i * 7919 + g.level.number), false).won:
				won += 1
		if int(item[0]) == LevelData.NUMBERED and int(item[1]) < 12:
			continue
		check(won < 100, "%s: random tapping wins %d of 200 games (under 50 percent from level 12)" % [where, won])
		if int(item[0]) == LevelData.NUMBERED and int(item[1]) >= 21:
			check(won < 50, "%s: random tapping wins %d of 200 games (under 25 percent from level 21)" % [where, won])
			from_21.append(won / 200.0)
	check_eq(Array(fell), [], "sampled levels that fell back to a stored level")
	var sum := 0.0
	for s: float in from_21:
		sum += s
	check(from_21.size() > 0 and sum / maxf(from_21.size(), 1.0) < 0.10, "random tapping wins %.1f%% on average from level 21" % (100.0 * sum / maxf(from_21.size(), 1.0)))
