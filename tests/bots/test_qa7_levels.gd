# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## Phase 8 (the skill ladder, GDD 6.9) acceptance items on generated levels, from a small spread
## (QaSample: two numbered levels per tier, three Dailies and a few Relaxed levels, each made once
## per run): G1, G3, G5, G6 and G10 on what was kept, G11 (22d: the three test players' shares
## the generator reports are inside the tier's bands, and a fresh measure agrees), the waves
## coloring (22e: the walk is a solution and its plan comes from the tier), determinism, the Daily
## and Relaxed (22h), the flat boards (22f) and random tapping (22g).
##
## The tests assert rules, never a particular level, so they hold while the data and the stored
## levels change. A level that fell back (a stored level, not a kept attempt) is left out of the
## G11 and waves checks; how many fell back is printed. The checks that can only pass after the
## final build (every level kept, hints loaded, the stored pools rebuilt) are in test_qa7_final.gd.

const PLAYERS: Array[int] = [Solver.CARELESS, Solver.ONE_AHEAD, Solver.DIGGER]
## Random games per level for 22g.
const RANDOM_GAMES := 200
const RANDOM_SEED := 20261203


## Every sampled numbered level and Daily: [kind, number, band, GeneratedLevel].
func _sample() -> Array[Array]:
	var out: Array[Array] = []
	for n: int in QaSample.numbered_numbers():
		out.append([LevelData.NUMBERED, n, "", QaSample.level(LevelData.NUMBERED, n)])
	for d: int in QaSample.daily_dates():
		out.append([LevelData.DAILY, d, "", QaSample.level(LevelData.DAILY, d)])
	return out


func _kept_sample() -> Array[Array]:
	var out: Array[Array] = []
	for item: Array in _sample():
		if QaSample.kept(item[3] as GeneratedLevel):
			out.append(item)
	return out


func _name(item: Array) -> String:
	return QaSample.where(int(item[0]), int(item[1]), str(item[2]))


func test_the_sample_is_made_and_every_level_is_solved() -> void:
	var fell := 0
	var total := 0
	for item: Array in _sample():
		var g: GeneratedLevel = item[3]
		check(g != null and g.level != null and not g.stopped, "%s: a level" % _name(item))
		if g == null or g.level == null:
			continue
		total += 1
		fell += 1 if g.fell_back else 0
		check(g.solve.solved and g.solve.complete, "%s: solved with a complete search" % _name(item))
		check_eq(g.level.generator_version, Generator.GENERATOR_VERSION, "%s: generator version" % _name(item))
	print("        sampled %d levels, %d of them stored fallbacks (the rest were kept attempts)" % [total, fell])
	check(total >= 15, "%d levels sampled" % total)


func test_g1_g3_g5_g6_g10_and_the_pars_hold_for_every_kept_level() -> void:
	var kept := _kept_sample()
	check(kept.size() >= 1, "at least one sampled level was a kept attempt (%d)" % kept.size())
	for item: Array in kept:
		var g: GeneratedLevel = item[3]
		var level := g.level
		var where := _name(item)
		var kind := int(item[0])
		var number := int(item[1])
		var spec := Tuning.tier(level.tier)
		var want_tier := Tuning.tier_for_level(number) if kind == LevelData.NUMBERED else Tuning.daily_tier
		check_eq(level.tier, want_tier, "%s: tier" % where)
		check_eq(level.group, spec.group, "%s: group" % where)
		# G1.
		check(level.screw_count() >= spec.screws.x and level.screw_count() <= spec.screws.y, "%s: G1, %d screws, tier %d wants %s" % [where, level.screw_count(), level.tier, str(spec.screws)])
		check(level.color_count() >= spec.colors.x and level.color_count() <= spec.colors.y, "%s: G1, %d colors, tier %d wants %s" % [where, level.color_count(), level.tier, str(spec.colors)])
		check(level.layer_count() >= spec.layers.x and level.layer_count() <= spec.layers.y, "%s: G1, %d layers, tier %d wants %s" % [where, level.layer_count(), level.tier, str(spec.layers)])
		check_eq(level.screw_count() % Tuning.box_slots, 0, "%s: screws are a multiple of the box size" % where)
		for c: int in LevelData.MAX_COLORS:
			check_eq(level.screw_colors.count(c), Tuning.box_slots * level.queue.count(c), "%s: R3 for color %d" % [where, c])
		# G3: solved, and the fewest tray uses is in the tier's range (widened for its peak).
		var wanted := Generator.acceptance_range(level.tier)
		check(g.solve.fewest_tray_uses >= wanted.x and g.solve.fewest_tray_uses <= wanted.y, "%s: G3, fewest tray uses %d, wanted %s" % [where, g.solve.fewest_tray_uses, str(wanted)])
		var state := PlayState.start(level)
		var ok := true
		for s: int in g.solve.solution:
			ok = ok and state.tap(s).ok
		check(ok and state.status() == PlayState.WON, "%s: the stored solution wins in PlayState" % where)
		check_eq(state.tray_uses(), g.solve.fewest_tray_uses, "%s: the solution's tray uses are the fewest" % where)
		# G5 and G6.
		check(Generator.first_tap_fits(level), "%s: G5, a free screw fits an open box at the start" % where)
		for i: int in range(1, level.queue.size()):
			check(level.queue[i] != level.queue[i - 1], "%s: G6, the same color twice in a row at box %d" % [where, i])
		# The tray, the least peak and the pars.
		check_eq(level.tray_size, spec.tray, "%s: tray" % where)
		if spec.peak.x >= 1:
			check(Generator.peak_holds(level, g.solve, spec.peak.x, 150000) != 0, "%s: G10, a solution with fewer than %d slots exists" % [where, spec.peak.x])
		var slack := Tuning.slack_for_level(number) if kind == LevelData.NUMBERED else Tuning.daily_slack
		check_eq(level.tray_par, g.solve.fewest_tray_uses + slack, "%s: tray par" % where)
		check_eq(level.par_time_s, Tuning.par_time_for(level.screw_count(), spec.group), "%s: par time" % where)
		# G8, for a numbered level: its board as authored suits the tier.
		if kind == LevelData.NUMBERED:
			var at := LevelCatalog.blueprint_index(level.blueprint_id)
			check(at >= 0 and LevelCatalog.suits_tier(LevelCatalog.blueprints[at], spec), "%s: G8, %s suits tier %d" % [where, level.blueprint_id, level.tier])
		check(QaSample.board_allowed(level), "%s: on %s, a board 22f keeps out of numbered levels and Dailies (tier %d)" % [where, level.blueprint_id, level.tier])


func test_acc_22d_g11_every_kept_level_has_its_three_shares_inside_its_tiers_bands() -> void:
	var checked := 0
	for item: Array in _kept_sample():
		var g: GeneratedLevel = item[3]
		var where := _name(item)
		var spec := Tuning.tier(g.level.tier)
		var solver := Solver.prepared(g.level)
		check(solver != null, "%s: the level can be modeled" % where)
		if solver == null:
			continue
		for player: int in PLAYERS:
			var band := spec.band(player)
			var pname: String = Solver.PLAYER_NAMES[player]
			var reported := QaSample.reported_share(g.solve, player)
			if band.x < 0:
				continue
			checked += 1
			# What the generator reports is inside the band (percent, both ends included).
			check(reported >= 0.0, "%s: the %s share was measured (the tier names it)" % [where, pname])
			var pct := reported * 100.0
			check(pct >= band.x - 0.0001 and pct <= band.y + 0.0001, "%s: G11, the %s player wins %.1f%%, tier %d wants %s" % [where, pname, pct, g.level.tier, str(band)])
			# And a fresh measure on the level as handed out gives the same share (same games, with the
			# second look of G11b when the share is near an edge of its band: Solver.share's extra
			# games and margin, from the tuning).
			var fresh := solver.share(player, band, Tuning.second_look_games[player], Tuning.second_look_margin)
			check(absf(fresh - reported) < 0.000001, "%s: the %s share measured again is %.4f, the generator reported %.4f" % [where, pname, fresh, reported])
	print("        G11 checked %d shares on %d kept levels" % [checked, _kept_sample().size()])


func test_acc_22e_every_kept_level_was_colored_by_waves_and_its_walk_is_a_solution() -> void:
	var leaky := 0
	for item: Array in _kept_sample():
		var g: GeneratedLevel = item[3]
		var where := _name(item)
		var level := g.level
		var spec := Tuning.tier(level.tier)
		check(g.waves.begins_with("plan "), "%s: colored by waves (%s)" % [where, g.waves])
		check(g.attempt >= 0, "%s: the kept attempt is named (%d)" % [where, g.attempt])
		# The plan is one of the tier's.
		var planned := g.waves.trim_prefix("plan ").get_slice(",", 0)
		var plans := PackedStringArray()
		for plan: PackedInt32Array in spec.waves:
			var parts := PackedStringArray()
			for d: int in plan:
				parts.append(str(d))
			plans.append("-".join(parts))
		check(plans.has(planned), "%s: the plan %s is one of tier %d's %s" % [where, planned, level.tier, str(Array(plans))])
		if g.waves.contains("leaks ") and not g.waves.ends_with("leaks 0"):
			leaky += 1
		# The walk that colored the level is itself a solution (solvable by construction).
		check_eq(g.walk.size(), level.screw_count(), "%s: the walk takes every screw once" % where)
		var state := PlayState.start(level)
		var ok := true
		for s: int in g.walk:
			ok = ok and state.tap(s).ok
		check(ok and state.status() == PlayState.WON, "%s: the coloring walk wins in PlayState" % where)
		check(state.tray_uses() >= g.solve.fewest_tray_uses, "%s: the walk (%d tray uses) is no better than the solver's fewest (%d)" % [where, state.tray_uses(), g.solve.fewest_tray_uses])
		check(g.last_wave_at >= -1 and g.last_wave_at <= level.screw_count(), "%s: where the last wave fired" % where)
	print("        waves: %d kept levels had a wave looser than planned (a leak)" % leaky)


func test_the_same_level_twice_is_the_same_level() -> void:
	# Determinism (GDD 6.6, 22f): a fresh make of a level equals the one made earlier in the run.
	var numbers: Array[int] = [9, 21, 25]
	var checks: Array[Array] = []
	for n: int in numbers:
		checks.append([LevelData.NUMBERED, n, ""])
	checks.append([LevelData.DAILY, QaSample.daily_dates()[0], ""])
	checks.append([LevelData.RELAXED, 1, "easy"])
	checks.append([LevelData.RELAXED, 2, "hard"])
	for c: Array in checks:
		var a := QaSample.level(int(c[0]), int(c[1]), str(c[2]))
		var b := LevelCatalog.get_level(int(c[0]), int(c[1]), str(c[2]))
		var where := QaSample.where(int(c[0]), int(c[1]), str(c[2]))
		check_eq(var_to_str(a.level.to_dict()), var_to_str(b.level.to_dict()), "%s: the same level both times" % where)
		check_eq(a.solve.fewest_tray_uses, b.solve.fewest_tray_uses, "%s: the same fewest tray uses" % where)
		check_eq(a.solve.solution, b.solve.solution, "%s: the same solution" % where)
		check_eq(a.fell_back, b.fell_back, "%s: fell back both times or neither" % where)
		check_eq(a.attempt, b.attempt, "%s: the same attempt kept" % where)
		check(absf(a.solve.trap - b.solve.trap) < 0.000001 and absf(a.solve.one_ahead - b.solve.one_ahead) < 0.000001 and absf(a.solve.digger - b.solve.digger) < 0.000001, "%s: the same test player shares" % where)


func test_acc_22h_26_the_daily_is_an_ordinary_level_of_its_tier() -> void:
	var seen := {}
	for date: int in QaSample.daily_dates():
		var g := QaSample.level(LevelData.DAILY, date)
		var where := QaSample.where(LevelData.DAILY, date)
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null:
			continue
		var level := g.level
		check_eq(level.kind, LevelData.DAILY, "%s: kind" % where)
		check_eq(level.number, date, "%s: numbered by the date" % where)
		check_eq(level.tier, Tuning.daily_tier, "%s: the Daily's tier" % where)
		check_eq(level.group, Tuning.daily_group, "%s: group" % where)
		check_eq(level.tray_size, Tuning.tier(Tuning.daily_tier).tray, "%s: tray" % where)
		check_eq(level.tray_par, g.solve.fewest_tray_uses + Tuning.daily_slack, "%s: tray par slack" % where)
		check_eq(level.par_time_s, Tuning.par_time_for(level.screw_count(), Tuning.daily_group), "%s: par time" % where)
		check(QaSample.board_allowed(level), "%s: on %s, a board 22f keeps out of numbered levels and Dailies (tier %d)" % [where, level.blueprint_id, level.tier])
		seen[var_to_str(level.to_dict())] = true
	check_eq(seen.size(), QaSample.daily_dates().size(), "three dates are three puzzles")
	# G11 for a kept Daily is part of test_acc_22d above; here, that the Daily is judged by the
	# bands at all (a kept Daily has measured shares for the players its tier names).
	for date: int in QaSample.daily_dates():
		var g := QaSample.level(LevelData.DAILY, date)
		if QaSample.kept(g):
			check(g.solve.one_ahead >= 0.0, "daily %d: the one ahead player was measured" % date)
			if Tuning.tier(Tuning.daily_tier).digger.x >= 0:
				check(g.solve.digger >= 0.0, "daily %d: the digger was measured" % date)


func test_acc_22h_relaxed_levels_are_waves_colored_but_not_held_to_the_bands() -> void:
	var made := 0
	for band: String in Tuning.BANDS:
		var span: Vector2i = Tuning.relaxed[band]
		for i: int in [1, 2]:
			var g := QaSample.level(LevelData.RELAXED, i, band)
			var where := QaSample.where(LevelData.RELAXED, i, band)
			check(g != null and g.level != null, "%s: a level" % where)
			if g == null or g.level == null:
				continue
			made += 1
			var level := g.level
			check(g.solve.solved and g.solve.complete, "%s: solved with a complete search" % where)
			check_eq(level.kind, LevelData.RELAXED, "%s: kind" % where)
			check(level.tier >= span.x and level.tier <= span.y, "%s: tier %d in %s" % [where, level.tier, str(span)])
			check_eq(level.tray_size, Tuning.relaxed_tray, "%s: Relaxed has its own tray" % where)
			check_eq(Stars.award(level, true, 1, 0, PackedStringArray()), Vector3i.ZERO, "%s: no stars" % where)
			check(Generator.first_tap_fits(level), "%s: G5" % where)
			if QaSample.kept(g) and not QaSample.FLAT_BOARDS.has(level.blueprint_id):
				check(g.waves.begins_with("plan "), "%s: colored by waves (%s)" % [where, g.waves])
	check_eq(made, 6, "six Relaxed levels made")


func test_acc_22h_relaxed_easy_deals_a_flat_board_and_makes_a_solved_level_of_it() -> void:
	var at := -1
	for i: int in range(1, Generator.RELAXED_SCHEDULE + 1):
		var b := Generator.blueprint_for(LevelData.RELAXED, i, "easy")
		if b >= 0 and QaSample.FLAT_BOARDS.has(LevelCatalog.blueprints[b].id):
			at = i
			break
	check(at >= 1, "a flat board comes up in Relaxed easy's first %d levels" % Generator.RELAXED_SCHEDULE)
	if at < 1:
		return
	var g := QaSample.level(LevelData.RELAXED, at, "easy")
	var where := QaSample.where(LevelData.RELAXED, at, "easy")
	check(g != null and g.level != null, "%s: a level" % where)
	if g == null or g.level == null:
		return
	check(QaSample.FLAT_BOARDS.has(g.level.blueprint_id) or g.fell_back, "%s: on a flat board (%s)" % [where, g.level.blueprint_id])
	check(g.solve.solved and g.solve.complete, "%s: solved with a complete search" % where)
	check(g.level.screw_count() >= Generator.RELAXED_EASY_SCREWS, "%s: %d screws" % [where, g.level.screw_count()])
	check_eq(g.level.tray_size, Tuning.relaxed_tray, "%s: Relaxed's tray" % where)
	check(Generator.first_tap_fits(g.level), "%s: G5" % where)
	# The perfect bot wins it through the public API, the rules checked after every tap.
	var entry := BotEntry.new()
	entry.level = g.level
	entry.solve = g.solve
	entry.label = where
	var r := BotRunner.play(entry, PerfectBot.new(g.solve.solution))
	check(r.won, "%s: the perfect bot won" % where)
	check_eq(r.violation_count, 0, "%s: %s" % [where, str(Array(r.violations))])


## The share of RANDOM_GAMES random games a level is won, through the bot API.
func _random_share(g: GeneratedLevel, where: String) -> float:
	var entry := BotEntry.new()
	entry.level = g.level
	entry.solve = g.solve
	entry.label = where
	var won := 0
	for i: int in RANDOM_GAMES:
		var r := BotRunner.play(entry, RandomBot.new(RANDOM_SEED + i * 7919 + g.level.number), false)
		if r.won:
			won += 1
	return float(won) / RANDOM_GAMES


const RANGES_OF_6_9_4: Array[Vector2i] = [Vector2i(21, 30), Vector2i(31, 49), Vector2i(50, 74), Vector2i(75, 99), Vector2i(100, 150)]


func test_acc_22g_random_tapping_loses_every_level_from_12_and_nearly_all_from_21() -> void:
	# GDD 22g, with RANDOM_GAMES (200) fresh games a level: from level 12 random tapping wins under
	# 50 percent on every level; from 21 under 25 percent on every level and under 10 percent on
	# average over each range of 6.9.4. Levels 9 to 11 (the on-ramp) are held to the careless band,
	# widened by 10 points, in the next test.
	var lines := PackedStringArray()
	var by_range: Array[Array] = []
	for r: Vector2i in RANGES_OF_6_9_4:
		by_range.append([])
	for n: int in QaSample.ladder_numbers():
		var g := QaSample.level(LevelData.NUMBERED, n)
		var where := QaSample.where(LevelData.NUMBERED, n)
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null:
			continue
		var share := _random_share(g, where)
		lines.append("%d (tier %d): %.1f%%" % [n, g.level.tier, share * 100.0])
		if n >= 12:
			check(share < 0.5, "%s: random tapping wins %.1f%% of %d games (under 50 percent from level 12)" % [where, share * 100.0, RANDOM_GAMES])
		if n >= 21:
			check(share < 0.25, "%s: random tapping wins %.1f%% of %d games (under 25 percent from level 21)" % [where, share * 100.0, RANDOM_GAMES])
			for i: int in RANGES_OF_6_9_4.size():
				if n >= RANGES_OF_6_9_4[i].x and n <= RANGES_OF_6_9_4[i].y:
					by_range[i].append(share)
	print("        random player, %d games a level: %s" % [RANDOM_GAMES, "; ".join(lines)])
	for i: int in RANGES_OF_6_9_4.size():
		var shares: Array = by_range[i]
		if shares.is_empty():
			continue
		var sum := 0.0
		for s: float in shares:
			sum += s
		var mean := sum / shares.size()
		check(mean < 0.10, "levels %s: random tapping wins %.1f%% on average over %d levels (under 10 percent)" % [str(RANGES_OF_6_9_4[i]), mean * 100.0, shares.size()])


func test_acc_22g_on_ramp_levels_9_to_11_have_a_careless_share_within_10_points_of_the_band() -> void:
	# The promise on the on-ramp is the careless band (tier 1: 45 to 90, tier 2: 15 to 50 percent);
	# a fresh measure of 200 games may sit up to 10 points outside it (GDD 22g).
	for n: int in [9, 10, 11]:
		var g := QaSample.level(LevelData.NUMBERED, n)
		var where := QaSample.where(LevelData.NUMBERED, n)
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null:
			continue
		var band := Tuning.tier(g.level.tier).band(Solver.CARELESS)
		var share := 100.0 * _bot_share(g, where, Solver.CARELESS, 200)
		print("        %s tier %d: careless %.1f%% of 200 games, band %d to %d" % [where, g.level.tier, share, band.x, band.y])
		check(share >= band.x - 10.0 and share <= band.y + 10.0, "%s: careless wins %.1f%%, outside the band %d to %d widened by 10 points" % [where, share, band.x, band.y])


## A hints table that matches the loaded generator and data, with these hints for numbered levels
## (every other level: no hint). For the hints tests, which put it in LevelCatalog and take it out.
func _table_with(hints: Dictionary) -> LevelHints:
	var table := LevelHints.new()
	table.generator_version = Generator.GENERATOR_VERSION
	table.fingerprint = LevelCatalog.data_fingerprint()
	table.attempts = 1000
	table.numbered_from = Tuning.tutorial_levels + 1
	var top := table.numbered_from
	for n: Variant in hints:
		top = maxi(top, int(n))
	for n: int in range(table.numbered_from, top + 1):
		table.numbered.append(int(hints.get(n, LevelHints.NONE)))
	return table


func test_acc_22i_a_table_that_matches_is_read_and_one_that_does_not_is_ignored() -> void:
	var saved := LevelCatalog.hints
	var table := _table_with({9: 5, 10: 7, 11: LevelHints.NOT_FOUND})
	LevelCatalog.hints = table
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 9), 5, "level 9's hint")
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 10), 7, "level 10's hint")
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 11), LevelHints.NOT_FOUND, "level 11: no attempt was kept offline")
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 12), LevelHints.NONE, "level 12 is past the table")
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 8), LevelHints.NONE, "level 8 is before the table (a tutorial level)")
	check_eq(LevelCatalog.hint_for(LevelData.RELAXED, 9), LevelHints.NONE, "Relaxed has no hints")
	# Another generator version: ignored.
	table.generator_version = Generator.GENERATOR_VERSION + 1
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 9), LevelHints.NONE, "a table of another generator version is ignored")
	table.generator_version = Generator.GENERATOR_VERSION
	# Another fingerprint (the tuning or the blueprints changed): ignored.
	table.fingerprint = "0".repeat(32)
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 9), LevelHints.NONE, "a table of other data is ignored")
	table.fingerprint = LevelCatalog.data_fingerprint()
	check_eq(LevelCatalog.hint_for(LevelData.NUMBERED, 9), 5, "and read again once it matches")
	# The file form round trips, and a broken file is refused rather than half read.
	var errors := PackedStringArray()
	var parsed := LevelHints.parse(table.to_json(), errors)
	check(parsed != null and errors.is_empty(), "the table's own text parses (%s)" % "; ".join(errors))
	if parsed != null:
		check_eq(parsed.numbered, table.numbered, "the hints survive the file form")
		check_eq(parsed.fingerprint, table.fingerprint, "and the fingerprint")
	for broken: String in ["", "[]", "{\"generator_version\":8}", table.to_json().replace("\"numbered\":[", "\"numbered\":[\"x\",")]:
		var errs := PackedStringArray()
		check(LevelHints.parse(broken, errs) == null and not errs.is_empty(), "a broken hints file is refused: %s" % broken.left(40))
	LevelCatalog.hints = saved


func test_acc_22i_a_level_made_from_its_hint_is_the_level_a_search_finds() -> void:
	# For every sampled numbered level that was a kept attempt: a table that hints its attempt makes
	# that one attempt (by_hint) and gives the identical level; a table whose hint is wrong (an
	# earlier attempt, which the search turned down) is searched past, and gives it too. A hint of
	# NOT_FOUND goes straight to a stored level, and no hint at all searches.
	var saved := LevelCatalog.hints
	var tried := 0
	var table_only := 0
	for item: Array in _kept_sample():
		if int(item[0]) != LevelData.NUMBERED:
			continue
		var n := int(item[1])
		var searched: GeneratedLevel = item[3]
		var where := _name(item)
		LevelCatalog.hints = _table_with({n: searched.attempt})
		var hinted := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		check(hinted.by_hint, "%s: made from its hint" % where)
		check_eq(hinted.hint, searched.attempt, "%s: the hint it used" % where)
		check_eq(hinted.attempts, 1, "%s: one attempt, not a search" % where)
		check_eq(var_to_str(hinted.level.to_dict()), var_to_str(searched.level.to_dict()), "%s: the hinted level is the searched level" % where)
		check_eq(hinted.solve.solution, searched.solve.solution, "%s: the same solution" % where)
		check(absf(hinted.solve.trap - searched.solve.trap) < 0.000001 and absf(hinted.solve.one_ahead - searched.solve.one_ahead) < 0.000001 and absf(hinted.solve.digger - searched.solve.digger) < 0.000001, "%s: the same shares (it was judged in full)" % where)
		tried += 1
		if searched.attempt > 0:
			LevelCatalog.hints = _table_with({n: 0})
			var wrong := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
			check(not wrong.by_hint, "%s: attempt 0 is not kept, so the level is not made from the hint" % where)
			# GDD 6.9.10: the hint is the first attempt kept offline with a far larger budget. When it is
			# inside the phone's own search (WAVE_ATTEMPTS) the search finds the same level; past it the
			# table is what makes the level exist, and without it the level is a stored one.
			var limit: int = Generator.WAVE_ATTEMPTS[searched.level.tier - 1]
			var same := var_to_str(wrong.level.to_dict()) == var_to_str(searched.level.to_dict())
			if searched.attempt < limit:
				check(same, "%s: attempt %d is inside the phone's %d attempts, so a wrong hint still gives the searched level" % [where, searched.attempt, limit])
			else:
				table_only += 1
				check(wrong.fell_back, "%s: attempt %d is past the phone's %d attempts, so without the hint the search cannot keep it and the level is a stored one" % [where, searched.attempt, limit])
	LevelCatalog.hints = saved
	print("        %d of %d sampled numbered levels have a hint past the phone's own search (they exist only because of the table)" % [table_only, tried])
	check(tried >= 1, "%d kept numbered levels were remade from a hint" % tried)


func test_acc_22i_a_stale_table_leaves_the_search_alone() -> void:
	# With a table for another version the level is made by the phone's own search, hint NONE.
	var saved := LevelCatalog.hints
	var level_number := QaSample.numbered_numbers()[0]
	var table := _table_with({level_number: 3})
	table.generator_version = Generator.GENERATOR_VERSION - 1
	LevelCatalog.hints = table
	var g := LevelCatalog.get_level(LevelData.NUMBERED, level_number, "")
	LevelCatalog.hints = saved
	check_eq(g.hint, LevelHints.NONE, "a stale table gives no hint")
	check(not g.by_hint, "and the level is not made from a hint")
	var searched := QaSample.level(LevelData.NUMBERED, level_number)
	check_eq(var_to_str(g.level.to_dict()), var_to_str(searched.level.to_dict()), "the level is the one the search makes")


## The share of `games` games one test player (a bot through the public API) wins on a level.
func _bot_share(g: GeneratedLevel, where: String, player: int, games: int) -> float:
	var entry := BotEntry.new()
	entry.level = g.level
	entry.solve = g.solve
	entry.label = where
	var won := 0
	for i: int in games:
		var bot: Bot = CarelessBot.new(7000 + i * 31 + g.level.number) if player == Solver.CARELESS else OneAheadBot.new(8000 + i * 37 + g.level.number)
		if BotRunner.play(entry, bot, false).won:
			won += 1
	return float(won) / games


func test_acc_22d_a_fresh_run_of_100_games_puts_most_kept_levels_inside_their_bands_widened_by_10_points() -> void:
	# GDD 22d: fresh games by independent players (the bots, through PlayState alone) agree with the
	# generator's own measure to within the bands widened by 10 points, on at least 80 percent of the
	# kept levels. The careless and one ahead players are played here; the digger searches runs of
	# tray taps, which is too slow through the public API for a suite (the generator's own measure
	# of it is what test_acc_22d_g11 above checks).
	var levels := 0
	var inside := 0
	var lines := PackedStringArray()
	for item: Array in _kept_sample():
		var g: GeneratedLevel = item[3]
		var where := _name(item)
		var spec := Tuning.tier(g.level.tier)
		var ok := true
		var parts := PackedStringArray()
		for player: int in [Solver.CARELESS, Solver.ONE_AHEAD]:
			var band := spec.band(player)
			if band.x < 0:
				continue
			var pct := 100.0 * _bot_share(g, where, player, 100)
			parts.append("%s %.0f%% (band %d to %d)" % [Solver.PLAYER_NAMES[player], pct, band.x, band.y])
			if pct < band.x - 10.0 or pct > band.y + 10.0:
				ok = false
		levels += 1
		inside += 1 if ok else 0
		lines.append("%s tier %d: %s%s" % [where, g.level.tier, ", ".join(parts), "" if ok else " OUTSIDE"])
	print("        fresh 100 games per player: %s" % " | ".join(lines))
	check(levels >= 1, "%d kept levels were measured" % levels)
	check(levels == 0 or 100.0 * inside / levels >= 80.0, "%d of %d kept levels (%.0f%%) have the careless and one ahead shares inside their bands widened by 10 points; 80 percent are asked for" % [inside, levels, 100.0 * inside / maxi(levels, 1)])


func test_g4_g9a_and_g9b_are_still_measured_though_no_tier_requires_them() -> void:
	# GDD 6.9.5: on a tier with bands G4 and G9a are not required and G9b stays reported. The
	# solve still carries them, and the greedy novice bot agrees with the solver's novice result.
	var told := 0
	for item: Array in _kept_sample():
		var g: GeneratedLevel = item[3]
		var where := _name(item)
		var n := g.level.screw_count()
		check(g.solve.novice_taps >= 1 and g.solve.novice_taps <= n, "%s: novice taps %d of %d screws" % [where, g.solve.novice_taps, n])
		check_eq(g.solve.novice_won, g.solve.novice_taps == n, "%s: the novice won exactly when it took every screw" % where)
		check(g.solve.last_tray_use >= 0 and g.solve.last_tray_use <= n, "%s: the last tray use (G9b) is a tap from 0 to %d" % [where, n])
		check(g.solve.peak_tray >= Tuning.tier(g.level.tier).peak.x, "%s: the solution's own peak tray load %d reaches the tier's least peak" % [where, g.solve.peak_tray])
		var entry := BotEntry.new()
		entry.level = g.level
		entry.solve = g.solve
		entry.label = where
		var novice := BotRunner.play(entry, NoviceBot.new(), false)
		check_eq(novice.won, g.solve.novice_won, "%s: the novice bot agrees with Solver.novice_won" % where)
		check_eq(novice.violation_count, 0, "%s: %s" % [where, str(Array(novice.violations))])
		told += 1
	check(told >= 1, "%d kept levels checked" % told)
	check(Generator.SURVIVAL_TIERS.is_empty() and Generator.LATE_TRAY_TIERS.is_empty(), "no tier requires G9a or G9b")


func test_acc_22b_every_level_of_tiers_5_and_6_and_every_daily_forgives_at_least_one_wrong_move() -> void:
	# GDD 22b, G10c (fun-4 session 6): tiers 5 and 6 keep a ceiling on the least peak (peak_max 2 of a
	# tray of 3), so every level from 21 to 34 forgives at least 1 wrong move. From the player's side:
	# the tray minus the TRUE least peak (the fewest slots any solution needs, by searches with a
	# smaller tray, not the generator's own check) is at least 1. Numbered levels 21 to 49 of tiers 5
	# and 6, and 12 dailies, which are tier 5.
	var checked := 0
	var worst := 99
	var items: Array[Array] = []
	for n: int in range(Tuning.tutorial_levels + 13, 50):
		var tier := Tuning.tier_for_level(n)
		if tier == 5 or tier == 6:
			items.append([LevelData.NUMBERED, n])
	var first_day := Seeds.day_number(2026, 12, 3)
	for d: int in 12:
		items.append([LevelData.DAILY, Seeds.date_of_day(first_day + d * 3)])
	for item: Array in items:
		var g := QaSample.level(int(item[0]), int(item[1]))
		var where := QaSample.where(int(item[0]), int(item[1]))
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null or g.fell_back or g.stopped:
			continue
		var spec := Tuning.tier(g.level.tier)
		check(spec.peak_max > 0, "tier %d has a ceiling on the least peak" % spec.tier)
		var peak := Generator.least_peak(g.level, g.solve, 1, 600000)
		check(peak >= 1, "%s: the least peak was proven (%d)" % [where, peak])
		if peak < 1:
			continue
		var forgiven := g.level.tray_size - peak
		worst = mini(worst, forgiven)
		check(forgiven >= 1, "%s: tray %d, true least peak %d, so %d wrong moves forgiven (at least 1)" % [where, g.level.tray_size, peak, forgiven])
		checked += 1
	print("        tiers 5 and 6, wrong moves forgiven: %d levels checked, the least is %d" % [checked, worst])
	check(checked >= 12, "%d levels checked" % checked)
