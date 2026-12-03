# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## Phase 8 (the skill ladder, GDD 6.9) acceptance items that need no generated level, so the whole
## suite runs in seconds: the schedule by level (12, 21, 22f), the rungs in the data against the
## GDD's table (22d), the Daily's tier (22h, 26), tray, least peak, slack and par time, the eleven
## boards with nothing covered (6.9.6) and Relaxed easy dealing them. The numbers that are
## decisions (the schedule, the trays) are written out here from the brief of 3 December 2026, so a
## change to the data shows up; the bands and the GDD tables are read from the GDD.

const TRAY_BY_TIER: Array[int] = [5, 5, 4, 4, 3, 3, 3, 3, 3, 3]
const PEAK_BY_TIER: Array[int] = [0, 0, 1, 1, 1, 2, 2, 2, 3, 3]

var _gdd := ""


func _text() -> String:
	if _gdd == "":
		_gdd = FileAccess.get_file_as_string("res://docs/GDD.md")
	return _gdd


## The schedule of 6.3 written out by hand (not by the data's own form): 9 and 10 tier 1, 11 tier
## 2, 12 to 15 tier 3, 16 to 20 tier 4, then the cycle of five by (n - 1) mod 5 for each range.
func _expected_tier(n: int) -> int:
	if n <= 10:
		return 1
	if n == 11:
		return 2
	if n <= 15:
		return 3
	if n <= 20:
		return 4
	var cycle: Array[int] = [5, 5, 5, 5, 6]
	if n >= 100:
		cycle = [7, 8, 8, 9, 10]
	elif n >= 75:
		cycle = [7, 8, 8, 8, 9]
	elif n >= 50:
		cycle = [6, 7, 7, 7, 8]
	elif n >= 31:
		cycle = [5, 6, 6, 6, 7]
	return cycle[(n - 1) % 5]


func test_acc_21_22f_the_tier_of_every_level_from_9_to_400_follows_the_schedule() -> void:
	for n: int in range(9, 401):
		check_eq(Tuning.tier_for_level(n), _expected_tier(n), "tier of level %d" % n)
	for n: int in [500, 501, 777, 1000, 4999, 99999]:
		check_eq(Tuning.tier_for_level(n), _expected_tier(n), "tier of level %d (the cycle goes on)" % n)
	# Levels 9 to 25 as the brief lists them.
	var listed: Array[int] = [1, 1, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5, 5, 5, 6]
	for i: int in listed.size():
		check_eq(Tuning.tier_for_level(9 + i), listed[i], "level %d, by the list in the brief" % (9 + i))
	check_eq(Tuning.sawtooth_ranges.size(), 9, "the data gives nine ranges")


func test_acc_21_the_schedule_in_tuning_json_matches_the_gdd_6_3_table() -> void:
	# The Phase 8 table of 6.3: a header row of level ranges, a rule and a row of tiers.
	var header := PackedStringArray()
	var tiers_row := PackedStringArray()
	var lines := _text().split("\n")
	for i: int in lines.size() - 2:
		if lines[i].begins_with("| Levels | 9, 10 |") and lines[i + 2].begins_with("| tiers |"):
			header = lines[i].split("|")
			tiers_row = lines[i + 2].split("|")
			break
	check(header.size() == 12 and tiers_row.size() == 12, "the GDD has the Phase 8 schedule table in 6.3 (nine ranges)")
	if header.size() != 12 or tiers_row.size() != 12:
		return
	var entries: Array[Array] = Tuning.sawtooth_ranges
	check_eq(entries.size(), 9, "nine ranges in the data")
	for c: int in range(2, 11):
		var i := c - 2
		if i >= entries.size():
			break
		var first := header[c].strip_edges().get_slice(" ", 0).get_slice(",", 0).to_int()
		check_eq(int(entries[i][0]), first, "range %d: its first level (GDD 6.3)" % i)
		var list: PackedInt32Array = entries[i][1]
		var gdd_tiers: Array[int] = []
		for part: String in tiers_row[c].split(","):
			gdd_tiers.append(part.strip_edges().to_int())
		if gdd_tiers.size() == 1:
			# A range of one tier is listed once, level by level in the data.
			for t: int in list:
				check_eq(t, gdd_tiers[0], "range %d from level %d: a tier (GDD 6.3)" % [i, first])
		else:
			check_eq(Array(list), gdd_tiers, "range %d from level %d: its tiers (GDD 6.3)" % [i, first])


func test_acc_30_the_level_after_each_hard_level_is_a_breather_and_9_to_20_climb_without_one() -> void:
	# GDD 12 item 30, Phase 8 form: from 21, the level after each fifth (the hard level of its
	# range) is the breather of that range: 1 tier lower after 25 and 30, 2 lower from 35 to 99,
	# 3 lower from 100 (10 to 7). The breather has a tray no smaller and a least peak no higher
	# than the hard level's (smaller, never looser: GDD 6.3).
	for n: int in range(25, 400, 5):
		var hard := Tuning.tier(Tuning.tier_for_level(n))
		var after := Tuning.tier(Tuning.tier_for_level(n + 1))
		var drop := hard.tier - after.tier
		var wanted := 1
		if n >= 100:
			wanted = 3
		elif n >= 35:
			wanted = 2
		check_eq(drop, wanted, "level %d (tier %d) is followed by level %d (tier %d): the breather is %d tiers lower" % [n, hard.tier, n + 1, after.tier, wanted])
		var cycle_min := 99
		for k: int in range(n + 1, n + 6):
			cycle_min = mini(cycle_min, Tuning.tier_for_level(k))
		check_eq(after.tier, cycle_min, "level %d: the level after the hard level is the lowest tier of its cycle" % n)
		check(after.tray >= hard.tray, "level %d to %d: the tray (%d) is not smaller than the hard level's (%d)" % [n, n + 1, after.tray, hard.tray])
		check(after.peak.x <= hard.peak.x, "level %d to %d: the breather's least peak (%d) is not above the hard level's (%d)" % [n, n + 1, after.peak.x, hard.peak.x])
	# 9 to 20: no breather, no step down.
	for n: int in range(9, 21):
		check(Tuning.tier_for_level(n + 1) >= Tuning.tier_for_level(n), "level %d to %d does not step down" % [n, n + 1])
	# From 21 the tier only goes down from a fifth level to the next.
	for n: int in range(21, 400):
		if (n - 1) % 5 != 4:
			check(Tuning.tier_for_level(n + 1) >= Tuning.tier_for_level(n), "level %d to %d: a drop in the middle of a cycle" % [n, n + 1])
	check_eq(Tuning.tier_for_level(21), 5, "level 21 starts the 21 to 30 range")


func test_acc_22b_tray_and_least_peak_by_tier_and_the_tray_never_grows_with_the_level() -> void:
	for t: int in range(1, 11):
		check_eq(Tuning.tier(t).tray, TRAY_BY_TIER[t - 1], "tier %d tray" % t)
		check_eq(Tuning.tier(t).peak.x, PEAK_BY_TIER[t - 1], "tier %d least peak" % t)
	var last := Tuning.tray_size
	for n: int in range(9, 400):
		var slots := Tuning.tier(Tuning.tier_for_level(n)).tray
		check(slots <= last, "level %d: the tray (%d) is not bigger than the level before (%d)" % [n, slots, last])
		last = slots
	# Level 11 is the last with 5 slots, 12 to 20 have 4 and 21 on have 3 (the closing and the
	# shrink line are keyed to those levels, GDD 6.8).
	for pair: Array in [[9, 5], [11, 5], [12, 4], [20, 4], [21, 3], [400, 3]]:
		check_eq(Tuning.tier(Tuning.tier_for_level(int(pair[0]))).tray, int(pair[1]), "level %d tray" % pair[0])


## "45 to 90" as a Vector2i, an empty cell as (-1, -1).
func _band(cell: String) -> Vector2i:
	var text := cell.strip_edges()
	if text == "":
		return Vector2i(-1, -1)
	var parts := text.split(" to ")
	return Vector2i(parts[0].strip_edges().to_int(), parts[parts.size() - 1].strip_edges().to_int())


func test_acc_22d_the_bands_trays_and_least_peaks_in_tuning_json_match_the_gdd_6_9_2_table() -> void:
	var rows := 0
	for l: String in _text().split("\n"):
		var cells := l.split("|")
		if cells.size() != 8 or not cells[1].strip_edges().is_valid_int():
			continue
		var tray_peak := cells[2].strip_edges().split(", ")
		if tray_peak.size() != 2 or not tray_peak[0].is_valid_int() or not tray_peak[1].is_valid_int():
			continue
		var t := cells[1].strip_edges().to_int()
		if t < 1 or t > 10:
			continue
		rows += 1
		var spec := Tuning.tier(t)
		check_eq(tray_peak[0].to_int(), spec.tray, "tier %d tray (GDD 6.9.2)" % t)
		check_eq(tray_peak[1].to_int(), spec.peak.x, "tier %d least peak (GDD 6.9.2)" % t)
		check_eq(_band(cells[3]), spec.careless, "tier %d careless band (GDD 6.9.2)" % t)
		check_eq(_band(cells[4]), spec.one_ahead, "tier %d one ahead band (GDD 6.9.2)" % t)
		check_eq(_band(cells[5]), spec.digger, "tier %d digger band (GDD 6.9.2)" % t)
	check_eq(rows, 10, "ten rungs in the GDD table 6.9.2")


func test_acc_22d_the_bands_make_a_ladder_that_only_gets_harder() -> void:
	for t: int in range(1, 11):
		var spec := Tuning.tier(t)
		check(spec.has_bands(), "tier %d has bands" % t)
		check(spec.careless.x >= 0 and spec.one_ahead.x >= 0, "tier %d names the careless and the one ahead player" % t)
		check_eq(spec.digger.x >= 0, t >= 5, "tier %d: the digger is measured from tier 5 on" % t)
		for player: int in 3:
			var band := spec.band(player)
			if band.x >= 0:
				check(band.x <= band.y and band.y <= 100, "tier %d %s band %s is a range inside 0 to 100" % [t, Solver.PLAYER_NAMES[player], str(band)])
		check(not spec.waves.is_empty(), "tier %d has wave plans" % t)
		check_eq(spec.far, 50 if t >= 8 else 0, "tier %d far colors (percent)" % t)
		if t > 1:
			var below := Tuning.tier(t - 1)
			check(spec.careless.y <= below.careless.y, "the careless band's top does not rise from tier %d to %d" % [t - 1, t])
			check(spec.one_ahead.y <= below.one_ahead.y, "the one ahead band's top does not rise from tier %d to %d" % [t - 1, t])
			if below.digger.x >= 0:
				check(spec.digger.y <= below.digger.y, "the digger band's top does not rise from tier %d to %d" % [t - 1, t])
	check_eq(Tuning.tier(1).novice, Tuning.NOVICE_EITHER, "G4 asks nothing of the novice on a tier with bands")
	check(Generator.SURVIVAL_TIERS.is_empty(), "G9a is not required on any tier")
	check(Generator.LATE_TRAY_TIERS.is_empty(), "G9b is not required on any tier")
	check_eq(Generator.GENERATOR_VERSION, 8, "the ladder is generator version 8")


func test_acc_20_slack_and_par_time_follow_the_data() -> void:
	# Tray par slack: +2 from level 9, +1 from level 31, and no step to 0 at 101.
	for n: int in [9, 10, 20, 30]:
		check_eq(Tuning.slack_for_level(n), 2, "level %d tray par slack" % n)
	for n: int in [31, 49, 50, 100, 101, 102, 150, 1000]:
		check_eq(Tuning.slack_for_level(n), 1, "level %d tray par slack" % n)
	# Par time is 10 s plus 3.5, 4.0, 4.5 or 5.0 s a screw by group, rounded up to 5 s.
	var per_screw_tenths := {"easy": 35, "medium": 40, "hard": 45, "expert": 50}
	for g: String in per_screw_tenths:
		for screws: int in [15, 18, 21, 24, 27, 30, 33, 36]:
			var tenths: int = 100 + int(per_screw_tenths[g]) * screws
			@warning_ignore("integer_division")
			var want := ((tenths + 49) / 50) * 5
			check_eq(Tuning.par_time_for(screws, g), want, "par time of %d %s screws" % [screws, g])
	check_eq(Tuning.par_round_s, 5, "par time rounds to 5 s")


func test_acc_26_22h_the_daily_is_the_tier_of_the_data_in_the_medium_group_with_slack_1() -> void:
	check_eq(Tuning.daily_tier, 5, "the Daily is tier 5")
	check_eq(Tuning.daily_group, "medium", "the Daily is Medium")
	check_eq(Tuning.daily_slack, 1, "the Daily's tray par slack is +1")
	check_eq(Tuning.tier(Tuning.daily_tier).group, Tuning.daily_group, "the Daily's group is its tier's")
	check_eq(Tuning.tier(Tuning.daily_tier).tray, 3, "the Daily has 3 slots")
	check(Tuning.tier(Tuning.daily_tier).has_bands(), "the Daily's tier has bands, so the Daily meets G11")
	var plan := Generator.plan_for(LevelData.DAILY, 20261203, "")
	check(plan.blueprint >= 0, "the Daily has a board")
	check_eq(plan.tier, Tuning.daily_tier, "the Daily's plan is its tier's")
	check(plan.bands, "the Daily is checked against the bands")
	check(not Generator.plan_for(LevelData.RELAXED, 1, "easy").bands, "Relaxed is not checked against the bands")


func _id(index: int) -> String:
	return LevelCatalog.blueprints[index].id


func test_6_9_6_the_eleven_flat_boards_exist_and_have_almost_nothing_covered() -> void:
	check_eq(QaSample.FLAT_BOARDS.size(), 11, "eleven boards")
	for id: String in QaSample.FLAT_BOARDS:
		var at := LevelCatalog.blueprint_index(id)
		check(at >= 0, "%s is a blueprint" % id)
		if at >= 0:
			var covered := LevelCatalog.covered_at_start(LevelCatalog.blueprints[at])
			check(covered < LevelCatalog.COVER_PER_TRAY_USE + 1, "%s: %d screws covered at the start (a wave needs something to dig through)" % [id, covered])


func test_acc_22f_no_numbered_level_and_no_daily_is_dealt_one_of_the_ten_boards() -> void:
	# GDD 22f: no numbered level and no Daily uses heart, kite, mug, mushroom, signpost, flower,
	# target, rocket, snowman or dominoes. Lighthouse and sailboat appear in numbered levels only
	# on tier 2 (level 11). Every board suits its tier and is not on its skip list.
	var banned := QaSample.NO_NUMBERED
	var tier_2_only := QaSample.TIER_2_ONLY
	for id: String in banned:
		check(LevelCatalog.blueprint_index(id) >= 0, "%s is a blueprint" % id)
	# The pools the deal draws from.
	for t: int in range(1, 11):
		var spec := Tuning.tier(t)
		for b: int in LevelCatalog.suits[t - 1]:
			var id := _id(b)
			check(not banned.has(id), "tier %d suits %s, one of the ten" % [t, id])
			check(not spec.skip.has(id), "tier %d suits %s, which is on its skip list" % [t, id])
			check(LevelCatalog.suits_tier(LevelCatalog.blueprints[b], spec), "tier %d suits %s, which suits_tier refuses" % [t, id])
			if t != 2:
				check(not tier_2_only.has(id), "tier %d suits %s, which belongs to tier 2 only" % [t, id])
	for b: int in LevelCatalog.daily_pool:
		check(not banned.has(_id(b)) and not tier_2_only.has(_id(b)), "the Daily's pool holds %s" % _id(b))
	var scheduled: PackedInt32Array = LevelCatalog.numbered_schedule[2]
	for b: int in scheduled:
		check(not banned.has(_id(b)), "the numbered schedule deals %s" % _id(b))
	# The deal itself, level by level and day by day.
	var tier_2_levels := 0
	for n: int in range(9, 1001):
		var b := Generator.blueprint_for(LevelData.NUMBERED, n, "")
		check(b >= 0, "numbered level %d has a board" % n)
		if b < 0:
			continue
		var id := _id(b)
		var tier := Tuning.tier_for_level(n)
		check(not banned.has(id), "numbered level %d is on %s, one of the ten" % [n, id])
		check(not Tuning.tier(tier).skip.has(id), "numbered level %d (tier %d) is on %s, a skipped board" % [n, tier, id])
		check(LevelCatalog.suits_tier(LevelCatalog.blueprints[b], Tuning.tier(tier)), "numbered level %d: %s does not suit tier %d" % [n, id, tier])
		if tier_2_only.has(id):
			check_eq(tier, 2, "numbered level %d is on %s, which only tier 2 may deal" % [n, id])
		if tier == 2:
			tier_2_levels += 1
	check(tier_2_levels >= 1, "the schedule deals tier 2 at least once")
	var first_day := Seeds.day_number(2026, 12, 3)
	for d: int in 800:
		var date := Seeds.date_of_day(first_day + d)
		var b := Generator.blueprint_for(LevelData.DAILY, date, "")
		check(b >= 0 and not banned.has(_id(b)) and not tier_2_only.has(_id(b)), "the Daily of %d is on %s" % [date, _id(b) if b >= 0 else "none"])
		if b >= 0:
			check(not Tuning.tier(Tuning.daily_tier).skip.has(_id(b)), "the Daily of %d is on %s, a skipped board of tier %d" % [date, _id(b), Tuning.daily_tier])


func test_acc_22h_relaxed_easy_can_deal_the_small_boards_and_the_other_bands_cannot() -> void:
	var span: Vector2i = Tuning.relaxed["easy"]
	var easy_all := {}
	for t: int in range(span.x, span.y + 1):
		for b: int in Generator.relaxed_suits("easy", t):
			easy_all[_id(b)] = true
	for id: String in QaSample.FLAT_BOARDS:
		var bp := LevelCatalog.blueprints[LevelCatalog.blueprint_index(id)]
		check(bp.screw_count() >= Generator.RELAXED_EASY_SCREWS, "%s has %d screws, from the %d Relaxed easy takes" % [id, bp.screw_count(), Generator.RELAXED_EASY_SCREWS])
		check(easy_all.has(id), "Relaxed easy's pool holds %s" % id)
	# Some of them come up in the easy band's schedule (60 levels long).
	var schedule: Array = LevelCatalog.relaxed_schedule["easy"]
	var easy_boards: PackedInt32Array = schedule[0]
	var dealt := {}
	for b: int in easy_boards:
		if QaSample.FLAT_BOARDS.has(_id(b)):
			dealt[_id(b)] = true
		check(LevelCatalog.blueprints[b].screw_count() >= Generator.RELAXED_EASY_SCREWS, "Relaxed easy deals %s with %d screws" % [_id(b), LevelCatalog.blueprints[b].screw_count()])
	check(dealt.size() >= 3, "Relaxed easy's schedule deals %d of the flat boards" % dealt.size())
	# Medium and hard stay on the tiers' own boards.
	for band: String in ["medium", "hard"]:
		var other: Array = LevelCatalog.relaxed_schedule[band]
		var boards: PackedInt32Array = other[0]
		for b: int in boards:
			check(not QaSample.FLAT_BOARDS.has(_id(b)), "Relaxed %s deals %s, a flat board" % [band, _id(b)])


func test_the_deal_is_fair_no_board_takes_more_than_a_quarter_of_any_tier_from_5_up() -> void:
	# From the player's side: over numbered levels 9 to 3000, count each board's uses per tier. From
	# tier 5 up no board may take more than a quarter of the levels of its tier, so a player does not
	# meet the same picture again and again. Read from the deal itself (Generator.blueprint_for).
	var uses: Array[Dictionary] = []
	var totals := PackedInt32Array()
	for t: int in range(11):
		uses.append({})
		totals.append(0)
	for n: int in range(Tuning.tutorial_levels + 1, 3001):
		var b := Generator.blueprint_for(LevelData.NUMBERED, n, "")
		if b < 0:
			check(false, "numbered level %d has a board" % n)
			continue
		var t := Tuning.tier_for_level(n)
		uses[t][_id(b)] = int(uses[t].get(_id(b), 0)) + 1
		totals[t] += 1
	for t: int in range(5, 11):
		if totals[t] == 0:
			continue
		var worst := 0.0
		var worst_id := ""
		for id: String in uses[t]:
			var share := float(uses[t][id]) / totals[t]
			if share > worst:
				worst = share
				worst_id = id
		print("        tier %d: %d levels on %d boards, the most used (%s) takes %.1f%%" % [t, totals[t], uses[t].size(), worst_id, worst * 100.0])
		check(worst <= 0.25, "tier %d: %s takes %.1f%% of its %d levels (at most 25 percent)" % [t, worst_id, worst * 100.0, totals[t]])


func test_6_9_1_the_second_look_and_6_9_5_the_peak_ceiling_in_the_data_match_the_gdd() -> void:
	# GDD 6.9.1 (G11b): `"second_look": {"margin": 10, "careless": 128, "one_ahead": 64, "digger": 0}`.
	var text := _text()
	var at := text.find("**The second look, G11b**")
	check(at >= 0, "the GDD describes the second look")
	if at >= 0:
		var snippet := text.substr(at, 400).replace("\n", " ")
		var margin_at := snippet.find("\"margin\": ")
		check(margin_at >= 0, "the GDD gives the margin")
		if margin_at >= 0:
			check_eq(snippet.substr(margin_at + 10, 3).to_int(), Tuning.second_look_margin, "second look margin (GDD 6.9.1)")
		for key: String in ["careless", "one_ahead", "digger"]:
			var k := snippet.find("\"%s\": " % key)
			check(k >= 0, "the GDD gives the %s games" % key)
			if k >= 0:
				var player := Solver.CARELESS if key == "careless" else (Solver.ONE_AHEAD if key == "one_ahead" else Solver.DIGGER)
				check_eq(snippet.substr(k + key.length() + 4, 4).to_int(), Tuning.second_look_games[player], "second look games for %s (GDD 6.9.1)" % key)
	# 6.1 and 6.9.5 (G10c): a ceiling of 2 on tiers 5 and 6 only, and never below the least peak or above the tray.
	for t: int in range(1, 11):
		var spec := Tuning.tier(t)
		if t == 5 or t == 6:
			check_eq(spec.peak_max, 2, "tier %d peak ceiling" % t)
		else:
			check_eq(spec.peak_max, -1, "tier %d has no peak ceiling" % t)
		if spec.peak_max > 0:
			check(spec.peak_max >= spec.peak.x and spec.peak_max <= spec.tray, "tier %d: the ceiling %d is between the least peak %d and the tray %d" % [t, spec.peak_max, spec.peak.x, spec.tray])


func test_crane_is_in_no_mode_at_all() -> void:
	# fun-4 session 6: crane is off tier 5 (its only tier), so it is dealt to no numbered level, no
	# Daily and no Relaxed band (Relaxed easy takes boards from 9 screws up; crane has more).
	var crane := LevelCatalog.blueprint_index("crane")
	check(crane >= 0, "crane is a blueprint")
	for t: int in range(1, 11):
		check(not LevelCatalog.suits[t - 1].has(crane), "tier %d suits crane" % t)
	for band: String in ["easy", "medium", "hard"]:
		var span: Vector2i = Tuning.relaxed[band]
		for t: int in range(span.x, span.y + 1):
			check(not Generator.relaxed_suits(band, t).has(crane), "Relaxed %s tier %d can deal crane" % [band, t])
	check(not LevelCatalog.daily_pool.has(crane), "the Daily's pool holds crane")
