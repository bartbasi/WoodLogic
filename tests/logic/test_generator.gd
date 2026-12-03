# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The generator (GDD 6.3 to 6.6, G1 to G7; docs/ARCHITECTURE.md 4.4).

const FIRST := 9


func _ready_catalog() -> void:
	check(LevelCatalog.load_all(), "the catalog loads")


func _id(kind: int, number: int, band: String) -> String:
	return LevelCatalog.blueprints[Generator.blueprint_for(kind, number, band)].id


func test_g7_no_blueprint_repeats_within_five_numbered_levels() -> void:
	_ready_catalog()
	var recent: Array[String] = []
	var bad := 0
	for n: int in range(FIRST, 3000):
		var b := Generator.blueprint_for(LevelData.NUMBERED, n, "")
		var id := LevelCatalog.blueprints[b].id
		if recent.has(id):
			bad += 1
			if bad < 5:
				check(false, "level %d repeats %s from the last five" % [n, id])
		if not LevelCatalog.suits[Tuning.tier_for_level(n) - 1].has(b):
			check(false, "level %d: %s does not suit tier %d" % [n, id, Tuning.tier_for_level(n)])
		recent.append(id)
		if recent.size() > Tuning.recent_blueprints_excluded:
			recent.pop_front()
	check_eq(bad, 0, "repeats within five levels, 9 to 2999")


func test_g7_is_a_pure_function_of_the_level_number() -> void:
	_ready_catalog()
	# Asking for a level far out first, or out of order, gives the same answers.
	var far := _id(LevelData.NUMBERED, 2718, "")
	for n: int in range(FIRST, 60):
		_id(LevelData.NUMBERED, n, "")
	check_eq(_id(LevelData.NUMBERED, 2718, ""), far, "level 2718's blueprint does not depend on what was asked before")


func test_g7_relaxed_streams_and_the_daily() -> void:
	_ready_catalog()
	for band: String in Tuning.BANDS:
		var recent: Array[String] = []
		var range_ok := true
		for i: int in 1500:
			var tier := Generator.relaxed_tier(band, i)
			var r: Vector2i = Tuning.relaxed[band]
			range_ok = range_ok and tier >= r.x and tier <= r.y
			var id := _id(LevelData.RELAXED, i, band)
			check(not recent.has(id), "relaxed %s %d repeats %s" % [band, i, id])
			recent.append(id)
			if recent.size() > Tuning.recent_blueprints_excluded:
				recent.pop_front()
		check(range_ok, "relaxed %s tiers stay in the band" % band)
	var recent_days: Array[String] = []
	for day: int in 400:
		var date := Seeds.date_of_day(Seeds.day_number(2026, 10, 19) + day)
		var id := _id(LevelData.DAILY, date, "")
		check(not recent_days.has(id), "daily %d repeats %s" % [date, id])
		recent_days.append(id)
		if recent_days.size() > Tuning.recent_blueprints_excluded:
			recent_days.pop_front()
	check_eq(_date_of(Seeds.day_number(2028, 3, 1)), Seeds.date_of_day(Seeds.day_number(2028, 3, 1)), "date_of_day agrees with a walk through the months")


func test_6_6_relaxed_bands_give_each_tier_its_share() -> void:
	_ready_catalog()
	for band: String in Tuning.BANDS:
		var span: Vector2i = Tuning.relaxed[band]
		var count := {}
		var n := 600
		for i: int in n:
			var t := Generator.relaxed_tier(band, i)
			count[t] = int(count.get(t, 0)) + 1
			var b := Generator.blueprint_for(LevelData.RELAXED, i, band)
			check(Generator.relaxed_suits(band, t).has(b), "relaxed %s %d: the band deals the blueprint on its tier" % [band, i])
		for t: int in range(span.x, span.y + 1):
			var share := float(count.get(t, 0)) / n
			check(share >= 0.8 / (span.y - span.x + 1), "relaxed %s: tier %d gets %.0f%% of levels" % [band, t, 100.0 * share])
		print("        relaxed %s: %s" % [band, str(count)])


func test_6_3_plans_follow_the_sawtooth_daily_and_bands() -> void:
	_ready_catalog()
	for n: int in range(FIRST, 200):
		var plan := Generator.plan_for(LevelData.NUMBERED, n, "")
		check_eq(plan.tier, Tuning.tier_for_level(n), "level %d tier" % n)
		check_eq(plan.slack, Tuning.slack_for_level(n), "level %d slack" % n)
	var daily := Generator.plan_for(LevelData.DAILY, 20261019, "")
	check(daily.tier == 5 and daily.slack == 1 and daily.group == "medium", "the daily is tier 5, slack 1, medium")
	check(daily.bands, "the daily holds its tier's bands (G11)")
	for band: String in Tuning.BANDS:
		check(not Generator.plan_for(LevelData.RELAXED, 3, band).bands, "Relaxed %s skips G11" % band)
	check(Generator.plan_for(LevelData.NUMBERED, 40, "").bands, "numbered levels hold G11")


func test_g1_to_g6_hold_and_every_level_is_solved() -> void:
	_ready_catalog()
	var requests: Array[Array] = []
	for n: int in range(FIRST, 41):
		requests.append([LevelData.NUMBERED, n, ""])
	for n: int in [101, 152, 155]:
		requests.append([LevelData.NUMBERED, n, ""])
	for d: int in [20261019, 20261231, 20270301]:
		requests.append([LevelData.DAILY, d, ""])
	for band: String in Tuning.BANDS:
		requests.append([LevelData.RELAXED, 3, band])
	var fell := 0
	for req: Array in requests:
		var g := Generator.make(req[0], req[1], req[2])
		var where := LevelPrefetcher.key_for(req[0], req[1], req[2])
		check(g != null and g.level != null, "%s: a level" % where)
		if g == null or g.level == null:
			continue
		var level := g.level
		var r := g.solve
		check(r.solved and r.complete, "%s: solved with a complete search" % where)
		check_eq(_replay(level, r.solution), r.fewest_tray_uses, "%s: the solution replays with the fewest tray uses" % where)
		check_eq(level.kind, req[0], "%s: kind" % where)
		check_eq(level.number, req[1], "%s: number" % where)
		check_eq(level.generator_version, Generator.GENERATOR_VERSION, "%s: generator version" % where)
		var plan := Generator.plan_for(req[0], req[1], req[2])
		check_eq(level.tray_par, r.fewest_tray_uses + plan.slack, "%s: tray par is fewest plus slack (S7)" % where)
		check_eq(level.par_time_s, Tuning.par_time_for(level.screw_count(), level.group), "%s: par time (S8)" % where)
		# G6.
		for i: int in range(1, level.queue.size()):
			check(level.queue[i] != level.queue[i - 1], "%s: G6, no color twice in a row" % where)
		# G5.
		check(_g5(level), "%s: G5, a free screw fits an open box at the start" % where)
		if g.fell_back:
			fell += 1
			continue
		var spec := Tuning.tier(level.tier)
		check_eq(level.tier, plan.tier, "%s: tier" % where)
		# G1.
		var n := level.screw_count()
		check(n >= spec.screws.x and n <= spec.screws.y, "%s: G1 screws %d in %s" % [where, n, spec.screws])
		check(level.color_count() >= spec.colors.x and level.color_count() <= spec.colors.y, "%s: G1 colors %d in %s" % [where, level.color_count(), spec.colors])
		check(level.layer_count() >= spec.layers.x and level.layer_count() <= spec.layers.y, "%s: G1 layers" % where)
		# G2.
		check(BlueprintValidator.check(level).is_empty(), "%s: G2, the varied board keeps the blueprint rules" % where)
		# G3 and G4.
		check(r.fewest_tray_uses >= spec.tray_uses.x and r.fewest_tray_uses <= spec.tray_uses.y, "%s: G3 fewest tray uses %d in %s" % [where, r.fewest_tray_uses, spec.tray_uses])
		if spec.novice == Tuning.NOVICE_WIN:
			check(r.novice_won, "%s: G4, the novice must win" % where)
		elif spec.novice == Tuning.NOVICE_LOSE:
			check(not r.novice_won, "%s: G4, the novice must lose" % where)
		# G9 where the tier requires it.
		check(Generator.g9_holds(level.tier, level, r), "%s: G9 (novice taps %d of %d)" % [where, r.novice_taps, n])
		# G10 and the level's own tray (GDD 6.8).
		check_eq(level.tray_size, plan.tray, "%s: the tier's tray" % where)
		check_eq(Generator.peak_holds(level, r, plan.peak, 400000), 1, "%s: G10, every solution holds at least %d in the tray at once" % [where, plan.peak])
		# G11 where the plan asks for it: measured again from scratch, each share in its band.
		if plan.bands:
			_check_bands(level, r, spec, where)
	print("        %d levels made, %d from a fallback" % [requests.size(), fell])


func test_g9a_survival_needed_follows_the_gdd_table() -> void:
	# GDD 6.4.1: ceil(n / 3) taps, 9 for 27 screws up to 12 for 34 to 36.
	var table := {27: 9, 28: 10, 30: 10, 31: 11, 33: 11, 34: 12, 36: 12}
	for n: int in table:
		check_eq(Generator.survival_needed(n), table[n], "%d screws" % n)
	# Version 8: the test players' bands (G11) take G9's place, so no tier requires it.
	check(Generator.SURVIVAL_TIERS.is_empty(), "G9a is reported only")
	check(Generator.LATE_TRAY_TIERS.is_empty(), "G9b is reported only")
	for t: int in range(1, 11):
		var peak := Tuning.tier(t).peak.x >= 1
		check_eq(Generator.budget_scale(t), 2 if peak else 1, "tier %d budget scale (a peak doubles it)" % t)


func test_g9a_is_measured_on_tiers_7_and_8() -> void:
	# Version 8 requires G9a nowhere (SURVIVAL_TIERS is empty); the novice is still measured.
	_ready_catalog()
	var tiers := {}
	for n: int in range(50, 100):
		var t := Tuning.tier_for_level(n)
		if (t == 7 or t == 8) and not tiers.has(t):
			var g := Generator.make(LevelData.NUMBERED, n, "")
			tiers[t] = true
			check_eq(g.short_survival + g.early_tray, 0, "level %d: nothing turned down for G9" % n)
			check_eq(g.solve.novice_taps, _novice_taps(g.level), "level %d: the novice taps agree with PlayState" % n)
	check(tiers.has(7) and tiers.has(8), "levels of both tiers were made")


func test_g9_is_only_reported_on_tiers_9_and_10() -> void:
	_ready_catalog()
	for n: int in [154, 155, 159, 160]:
		var g := Generator.make(LevelData.NUMBERED, n, "")
		check(g.level.tier >= 9, "level %d is expert" % n)
		check_eq(g.short_survival + g.early_tray, 0, "level %d: nothing turned down for G9" % n)
		check_eq(g.solve.novice_taps, _novice_taps(g.level), "level %d: but the novice taps are measured" % n)


func test_g9_closest_try_prefers_one_that_holds_g9a() -> void:
	_ready_catalog()
	var board := LevelCatalog.blueprints[LevelCatalog.blueprint_index("skyline")]
	check_eq(board.screw_count(), 30, "a 30 screw board, so G9a needs 10 taps")
	var deep := SolveResult.new()
	deep.solved = true
	deep.fewest_tray_uses = 3
	deep.novice_taps = 6
	var soft := SolveResult.new()
	soft.solved = true
	soft.fewest_tray_uses = 2
	soft.novice_taps = 12
	for t: int in [7, 8, 9, 10]:
		var plan := Generator.Plan.new()
		plan.tier = t
		var spec := Tuning.tier(t)
		var a := Generator._closeness(plan, spec, board, deep)
		var b := Generator._closeness(plan, spec, board, soft)
		if Generator.SURVIVAL_TIERS.has(t):
			check(b > a, "tier %d: two tray uses holding G9a beat three that do not" % t)
		else:
			check(a > b, "tier %d: G9a is not required, so the most tray uses come first" % t)


func test_4_1_generated_levels_read_back_from_json_with_the_same_fingerprint_and_solve() -> void:
	# The app saves the next level as JSON and plays it from the file (ARCHITECTURE 10.3).
	_ready_catalog()
	var requests: Array[Array] = []
	for n: int in range(FIRST, 61):
		requests.append([LevelData.NUMBERED, n, ""])
	for n: int in [101, 152, 153, 155]:
		requests.append([LevelData.NUMBERED, n, ""])
	for d: int in [20261019, 20261231]:
		requests.append([LevelData.DAILY, d, ""])
	for band: String in Tuning.BANDS:
		requests.append([LevelData.RELAXED, 2, band])
	var made: Array[GeneratedLevel] = []
	for req: Array in requests:
		made.append(Generator.make(req[0], req[1], req[2]))
	# Stored fallback levels too, as they are handed out (relabeled, with play fields).
	for n: int in [12, 47, 158]:
		var g := GeneratedLevel.new()
		Generator._fall_back(Generator.plan_for(LevelData.NUMBERED, n, ""), g)
		made.append(g)
	var moved_centers := 0
	for g: GeneratedLevel in made:
		var level := g.level
		var where := level.id
		var errors := PackedStringArray()
		var back := LevelData.parse(JSON.stringify(level.to_dict()), errors)
		check(back != null and errors.is_empty(), "%s reads back: %s" % [where, "; ".join(errors)])
		if back == null:
			continue
		check_eq(back.fingerprint(), level.fingerprint(), "%s: the same fingerprint" % where)
		check_eq(back.to_dict(), level.to_dict(), "%s: the same data" % where)
		for p: PlankData in level.planks:
			if p.shape != PlankData.DISC and p.shape != PlankData.RING and p.center != Vector2.ZERO:
				moved_centers += 1
		# The same search the generator ran, on both.
		var budget: int = Generator.MAX_STATES[level.tier - 1]
		var cap := Tuning.tier(level.tier).tray_uses.y
		var a := g.solve if not g.fell_back else Solver.solve(level, budget * 4, cap)
		var b := Solver.solve(back, budget * 4 if g.fell_back else budget, cap)
		check(b.solved and b.complete, "%s: the file solves" % where)
		# A careless share the generator judged on a second look (G11b) is over more games than
		# Solver.solve plays: the file's is judged the same way.
		if not g.fell_back and a.games[Solver.CARELESS] > Solver.PLAYER_GAMES[Solver.CARELESS]:
			var band := Tuning.tier(level.tier).careless
			b.trap = 1.0 - Solver.prepared(back).share(Solver.CARELESS, band, Tuning.second_look_games[Solver.CARELESS], Tuning.second_look_margin)
		check_eq([b.fewest_tray_uses, b.solution, b.novice_won, b.novice_taps, b.last_tray_use, b.trap], [a.fewest_tray_uses, a.solution, a.novice_won, a.novice_taps, a.last_tray_use, a.trap], "%s: the same solve" % where)
		if not g.fell_back:
			check_eq(b.states, a.states, "%s: the same search, state for state" % where)
	check_eq(moved_centers, 0, "no bar or polygon carries a center the file would drop")
	print("        %d levels read back from JSON" % made.size())


func test_6_8_plans_take_their_tiers_tray_and_peak() -> void:
	_ready_catalog()
	for n: int in range(FIRST, 401):
		var plan := Generator.plan_for(LevelData.NUMBERED, n, "")
		var spec := Tuning.tier(plan.tier)
		if plan.tray != spec.tray or plan.peak != spec.peak.x:
			check(false, "level %d: tray %d peak %d, the tier says %d and %d" % [n, plan.tray, plan.peak, spec.tray, spec.peak.x])
	var daily := Generator.plan_for(LevelData.DAILY, 20261022, "")
	check_eq([daily.tray, daily.peak], [Tuning.tier(Tuning.daily_tier).tray, Tuning.tier(Tuning.daily_tier).peak.x], "the daily takes its tier's tray and peak")
	for band: String in Tuning.BANDS:
		var relaxed := Generator.plan_for(LevelData.RELAXED, 4, band)
		var tray: int = Tuning.relaxed_tray if Tuning.relaxed_tray > 0 else Tuning.tier(relaxed.tier).tray
		check_eq([relaxed.tray, relaxed.peak], [tray, Tuning.tier(relaxed.tier).peak.x], "Relaxed %s: its own tray when the tuning has one, its tier's peak" % band)
	for n: int in range(1, Tuning.tutorial_levels + 1):
		check_eq(LevelCatalog.get_level(LevelData.NUMBERED, n, "").level.tray_size, 5, "tutorial level %d has 5 slots" % n)
	# The widened range: a peak of p needs at least p tray uses, and one more is allowed.
	var plan := Generator.plan_for(LevelData.NUMBERED, 104, "")
	var widened := Generator.spec_for(plan)
	check(widened.tray_uses.x >= plan.peak and widened.tray_uses.y >= plan.peak + 1, "level 104: tray uses %s for a peak of %d" % [widened.tray_uses, plan.peak])


func test_6_8_a_relaxed_level_falls_back_to_a_level_made_with_its_tray() -> void:
	_ready_catalog()
	# QA G4: Relaxed has 5 slots of its own. A Relaxed level that falls back hands out a stored
	# level made and measured with those 5 (the Relaxed pool), never a 3 slot one grown to 5, so
	# its novice result is the one it is played with and G4 holds. Numbered levels keep their
	# tier's pool and tray.
	for band: String in Tuning.BANDS:
		for i: int in 12:
			var plan := Generator.plan_for(LevelData.RELAXED, i, band)
			var g := GeneratedLevel.new()
			Generator._fall_back(plan, g)
			var where := "Relaxed %s %d (tier %d)" % [band, i, plan.tier]
			check_eq(g.level.tray_size, plan.tray, "%s: Relaxed's tray" % where)
			var pool := Generator.stored_pool(LevelData.RELAXED, plan.tier, plan.tray)
			var stored: GeneratedLevel = pool[Generator.stored_pick(LevelData.RELAXED, i, band, {})]
			check(g.solve == stored.solve, "%s: the stored solve as it is, nothing grown" % where)
			check_eq(stored.level.tray_size, plan.tray, "%s: made with that tray" % where)
			if Generator.needs_relaxed_pool(plan.tier):
				check(LevelCatalog.relaxed_fallback[plan.tier - 1].has(stored), "%s: from the Relaxed pool" % where)
			var novice := SolveResult.new()
			Solver.measure(g.level, novice, false)
			check_eq(novice.novice_won, g.solve.novice_won, "%s: the novice result as played" % where)
			check(Generator._novice_right(Tuning.tier(plan.tier), novice), "%s: G4 as played" % where)
			check_eq(_replay(g.level, g.solve.solution), g.solve.fewest_tray_uses, "%s: the solution replays" % where)
	for n: int in [52, 57, 104]:
		var g := GeneratedLevel.new()
		Generator._fall_back(Generator.plan_for(LevelData.NUMBERED, n, ""), g)
		check_eq(g.level.tray_size, Tuning.tier(Tuning.tier_for_level(n)).tray, "level %d: its tier's tray" % n)


func test_6_8_a_stored_level_grown_to_a_larger_tray_is_measured_again() -> void:
	_ready_catalog()
	# The last resort, when no stored level was made with the tray asked for: the stored level
	# grows (more slots never break its solution) and its novice and trap measure come from the
	# level as played. On tier 8 some stored levels play differently for the novice or the
	# careless player with 5 slots than with 3.
	var changed := 0
	for stored: GeneratedLevel in LevelCatalog.fallback[7]:
		var grown := Generator.with_tray(stored.level, 5)
		var r := Generator.remeasured(grown, stored.solve)
		var fresh := SolveResult.new()
		Solver.measure(grown, fresh)
		check_eq([r.novice_won, r.novice_taps, r.trap], [fresh.novice_won, fresh.novice_taps, fresh.trap], "%s: measured with 5 slots" % stored.level.id)
		check_eq([r.solution, r.fewest_tray_uses, r.peak_tray, r.last_tray_use], [stored.solve.solution, stored.solve.fewest_tray_uses, stored.solve.peak_tray, stored.solve.last_tray_use], "%s: the stored solution kept" % stored.level.id)
		check_eq(_replay(grown, r.solution), r.fewest_tray_uses, "%s: and it replays" % stored.level.id)
		changed += 1 if r.novice_won != stored.solve.novice_won or r.trap != stored.solve.trap else 0
	check(changed >= 1, "the measure differs on some (%d), which is why it is taken again" % changed)
	# Without a Relaxed pool, a Relaxed level gets the grown and measured level.
	var plan := Generator.plan_for(LevelData.RELAXED, 0, "hard")
	var saved := LevelCatalog.relaxed_fallback[plan.tier - 1]
	LevelCatalog.relaxed_fallback[plan.tier - 1] = []
	var g := GeneratedLevel.new()
	Generator._fall_back(plan, g)
	# The pick is made on the pool in use, so it is worked out before the Relaxed pool is back.
	var stored: GeneratedLevel = LevelCatalog.fallback[plan.tier - 1][Generator.stored_pick(LevelData.RELAXED, 0, "hard", {})]
	LevelCatalog.relaxed_fallback[plan.tier - 1] = saved
	check_eq(g.level.tray_size, plan.tray, "grown to Relaxed's tray")
	var fresh := SolveResult.new()
	Solver.measure(g.level, fresh)
	check(g.solve != stored.solve and g.solve.novice_won == fresh.novice_won and g.solve.trap == fresh.trap, "with the novice and trap measured as played")
	check_eq(g.level.blueprint_id, stored.level.blueprint_id, "the tier's stored pick")


func test_6_8_relaxed_pools_hold_every_rule_with_relaxed_tray() -> void:
	_ready_catalog()
	# Every tier a Relaxed band plays whose own tray is not Relaxed's has a Relaxed pool, and each
	# of its levels holds the tier's rules with Relaxed's tray (made by _try like the others).
	var r := Tuning.recent_blueprints_excluded
	for t: int in range(1, Tuning.tiers.size() + 1):
		var pool: Array = LevelCatalog.relaxed_fallback[t - 1]
		if not Generator.needs_relaxed_pool(t):
			check(pool.is_empty(), "tier %d needs no Relaxed pool" % t)
			continue
		check(pool.size() > r, "tier %d has a Relaxed pool of more than %d levels (%d)" % [t, r, pool.size()])
		var spec := Tuning.tier(t)
		for stored: GeneratedLevel in pool:
			var level := stored.level
			check_eq([level.tier, level.tray_size], [t, Tuning.relaxed_tray], "%s: tier and Relaxed's tray" % level.id)
			check(BlueprintValidator.check(level).is_empty(), "%s: keeps the blueprint rules" % level.id)
			var solved := Solver.solve(level, 400000)
			check(solved.solved and solved.complete, "%s: solves" % level.id)
			check_eq(solved.fewest_tray_uses, stored.solve.fewest_tray_uses, "%s: the stored fewest tray uses" % level.id)
			var widened := spec.tray_uses if spec.peak.x <= 0 else Vector2i(maxi(spec.tray_uses.x, spec.peak.x), maxi(spec.tray_uses.y, spec.peak.x + 1))
			check(solved.fewest_tray_uses >= widened.x and solved.fewest_tray_uses <= widened.y, "%s: G3" % level.id)
			check_eq(_replay(level, stored.solve.solution), solved.fewest_tray_uses, "%s: the stored solution replays" % level.id)
			check_eq([solved.novice_won, solved.novice_taps, solved.trap], [stored.solve.novice_won, stored.solve.novice_taps, stored.solve.trap], "%s: the stored novice and trap" % level.id)
			check(Generator._novice_right(spec, solved), "%s: G4" % level.id)
			check(Generator.g9_holds(t, level, stored.solve), "%s: G9 as tier %d requires it" % [level.id, t])
			check_eq(Generator.peak_holds(level, stored.solve, spec.peak.x, 400000), 1, "%s: G10 for tier %d" % [level.id, t])


func test_acceptance_cap_is_the_generators_own_cap_on_every_tier() -> void:
	_ready_catalog()
	# AppFlow checks a saved level with acceptance_cap; the generator's acceptance search uses
	# spec_for(plan).tray_uses.y. They must agree for every tier and every kind of plan.
	var plans: Array[Generator.Plan] = []
	for n: int in range(FIRST, 400):
		plans.append(Generator.plan_for(LevelData.NUMBERED, n, ""))
	plans.append(Generator.plan_for(LevelData.DAILY, 20261022, ""))
	for band: String in Tuning.BANDS:
		for i: int in 60:
			plans.append(Generator.plan_for(LevelData.RELAXED, i, band))
	var seen := {}
	for plan: Generator.Plan in plans:
		check_eq(Generator.spec_for(plan).tray_uses.y, Generator.acceptance_cap(plan.tier), "%s %d (tier %d)" % [LevelData.KIND_NAMES[plan.kind], plan.number, plan.tier])
		seen[plan.tier] = true
	check_eq(seen.size(), Tuning.tiers.size(), "every tier was planned")
	for t: int in range(1, Tuning.tiers.size() + 1):
		var spec := Tuning.tier(t)
		var cap := Generator.acceptance_cap(t)
		check(cap >= spec.tray_uses.y and (spec.peak.x <= 0 or cap >= spec.peak.x + 1), "tier %d: the cap %d holds the tier's range and its peak" % [t, cap])
	# A tuning whose peak passes the tier's range widens the cap for both alike.
	var tier7 := Tuning.tier(7)
	var saved := tier7.peak
	tier7.peak = Vector2i(tier7.tray_uses.y + 1, saved.y)
	var seven := FIRST
	while Tuning.tier_for_level(seven) != 7:
		seven += 1
	var plan := Generator.plan_for(LevelData.NUMBERED, seven, "")
	var widened := Generator.acceptance_cap(7)
	var spec_cap := Generator.spec_for(plan).tray_uses.y
	tier7.peak = saved
	check_eq(widened, tier7.tray_uses.y + 2, "a peak above the range widens the cap")
	check_eq(spec_cap, widened, "and the generator's search for level %d uses the same" % seven)


func test_6_8_skipped_boards_are_never_dealt_on_their_tier() -> void:
	_ready_catalog()
	for t: int in range(1, 11):
		for id: String in Tuning.tier(t).skip:
			var b := LevelCatalog.blueprint_index(id)
			check(b >= 0, "tier %d skips %s, a blueprint" % [t, id])
			check(not LevelCatalog.suits[t - 1].has(b), "tier %d does not suit %s" % [t, id])
	var bad := 0
	for n: int in range(FIRST, 2000):
		var t := Tuning.tier_for_level(n)
		if Tuning.tier(t).skip.has(LevelCatalog.blueprints[Generator.blueprint_for(LevelData.NUMBERED, n, "")].id):
			bad += 1
	check_eq(bad, 0, "numbered levels 9 to 1999 dealt a board their tier skips")
	# Relaxed easy deals the boards its tiers skip (fun-4 item 8); the other bands do not.
	for band: String in Tuning.BANDS:
		if band == Generator.RELAXED_EASY_BAND:
			continue
		for i: int in 120:
			var t := Generator.relaxed_tier(band, i)
			check(not Tuning.tier(t).skip.has(LevelCatalog.blueprints[Generator.blueprint_for(LevelData.RELAXED, i, band)].id), "Relaxed %s %d" % [band, i])


func test_6_9_relaxed_easy_keeps_the_small_flat_boards() -> void:
	# fun-4 item 8: the eleven boards with nothing (or almost nothing) covered carry no wave, so
	# no tier with waves deals them to numbered levels or the daily, but Relaxed easy does
	# (any screw count from 9, no skip list) and makes them without falling back.
	_ready_catalog()
	var flat: Array[String] = ["heart", "kite", "mug", "mushroom", "signpost", "flower", "target", "snowman", "rocket", "sailboat", "lighthouse"]
	for id: String in flat:
		check(LevelCatalog.blueprint_index(id) >= 0, "%s is a blueprint" % id)
	var dealt := {}
	for i: int in Generator.RELAXED_SCHEDULE:
		var id := LevelCatalog.blueprints[Generator.blueprint_for(LevelData.RELAXED, i, Generator.RELAXED_EASY_BAND)].id
		if flat.has(id) and not dealt.has(id):
			dealt[id] = i
	check_eq(dealt.size(), flat.size(), "Relaxed easy deals all eleven in one round of its schedule (%s)" % str(dealt.keys()))
	for id: String in flat:
		if not dealt.has(id):
			continue
		var i: int = dealt[id]
		var g := Generator.make(LevelData.RELAXED, i, Generator.RELAXED_EASY_BAND)
		var where := "Relaxed easy %d (%s, tier %d)" % [i, id, g.level.tier]
		check(not g.fell_back, "%s: made, not a fallback (%s)" % [where, g.rejections()])
		check(g.solve.solved and g.solve.complete, "%s: solved" % where)
		check_eq(g.level.screw_count(), LevelCatalog.blueprints[LevelCatalog.blueprint_index(id)].screw_count(), "%s: every plank kept" % where)
		check(g.level.tray_size == Tuning.relaxed_tray, "%s: Relaxed's tray" % where)
	# Numbered levels and the daily never meet them.
	for n: int in range(FIRST, 2000):
		var id := LevelCatalog.blueprints[Generator.blueprint_for(LevelData.NUMBERED, n, "")].id
		if flat.has(id):
			check(false, "numbered level %d deals %s" % [n, id])
			break
	for b: int in LevelCatalog.daily_pool:
		check(not flat.has(LevelCatalog.blueprints[b].id), "the daily pool holds %s" % LevelCatalog.blueprints[b].id)
	for band: String in Tuning.BANDS:
		if band == Generator.RELAXED_EASY_BAND:
			continue
		for i: int in Generator.RELAXED_SCHEDULE:
			var id := LevelCatalog.blueprints[Generator.blueprint_for(LevelData.RELAXED, i, band)].id
			check(not flat.has(id), "Relaxed %s %d deals %s" % [band, i, id])


func test_same_seed_same_level() -> void:
	_ready_catalog()
	for req: Array in [[LevelData.NUMBERED, 9, ""], [LevelData.NUMBERED, 25, ""], [LevelData.NUMBERED, 60, ""], [LevelData.DAILY, 20261019, ""], [LevelData.RELAXED, 11, "hard"]]:
		var a := Generator.make(req[0], req[1], req[2])
		var b := Generator.make(req[0], req[1], req[2])
		check_eq(a.level.fingerprint(), b.level.fingerprint(), "%s: the same level twice" % str(req))
		check_eq(a.solve.solution, b.solve.solution, "%s: the same solution" % str(req))
		check_eq(a.attempts, b.attempts, "%s: the same tries" % str(req))


func test_fallback_files_hold_good_levels_for_every_tier() -> void:
	_ready_catalog()
	for t: int in range(1, Tuning.tiers.size() + 1):
		var pool: Array = LevelCatalog.fallback[t - 1]
		check(pool.size() >= 1, "tier %d has fallback levels" % t)
		for stored: GeneratedLevel in pool:
			var level := stored.level
			var spec := Tuning.tier(t)
			check_eq(level.tier, t, "%s: tier" % level.id)
			check(BlueprintValidator.check(level).is_empty(), "%s: keeps the blueprint rules" % level.id)
			var r := Solver.solve(level, 400000)
			check(r.solved and r.complete, "%s: solves" % level.id)
			check_eq(r.fewest_tray_uses, stored.solve.fewest_tray_uses, "%s: the stored fewest tray uses" % level.id)
			check(r.fewest_tray_uses >= spec.tray_uses.x and r.fewest_tray_uses <= spec.tray_uses.y, "%s: G3" % level.id)
			check_eq(_replay(level, stored.solve.solution), r.fewest_tray_uses, "%s: the stored solution replays" % level.id)
			check_eq(r.novice_won, stored.solve.novice_won, "%s: the stored novice result" % level.id)
			check_eq(r.novice_taps, stored.solve.novice_taps, "%s: the stored novice taps" % level.id)
			check_eq(_last_tray_tap(level, stored.solve.solution), stored.solve.last_tray_use, "%s: the stored last tray use" % level.id)
			# GDD 6.8: the tier's tray, and G10 for the tier's least peak.
			check_eq(level.tray_size, Tuning.tier(t).tray, "%s: the tier's tray" % level.id)
			check_eq(r.peak_tray, stored.solve.peak_tray, "%s: the stored solution's peak" % level.id)
			check_eq(Generator.peak_holds(level, stored.solve, Tuning.tier(t).peak.x, 400000), 1, "%s: G10 for tier %d" % [level.id, t])
			# G10c: the tier's ceiling on the least peak, where it has one.
			check_eq(Generator.peak_ceiling_holds(level, stored.solve, spec.peak_max, 400000), 1, "%s: G10c for tier %d" % [level.id, t])
			# GDD 6.4.1: the stored levels of tiers that require G9 hold it too.
			check(Generator.g9_holds(t, level, stored.solve), "%s: G9 as tier %d requires it (novice taps %d of %d, last tray use %d)" % [level.id, t, stored.solve.novice_taps, level.screw_count(), stored.solve.last_tray_use])
			# G11: a tier with bands keeps only stored levels inside them, as measured now.
			if Generator.uses_waves(t) and spec.has_bands():
				_check_bands(level, stored.solve, spec, level.id)


func test_fallbacks_hand_out_the_stored_pick_relabeled() -> void:
	_ready_catalog()
	# A level that falls back hands out the stored level stored_pick names, and the relabeled
	# colors keep the stored solve.
	for n: int in range(100, 241):
		var plan := Generator.plan_for(LevelData.NUMBERED, n, "")
		var g := GeneratedLevel.new()
		Generator._fall_back(plan, g)
		var stored: GeneratedLevel = LevelCatalog.fallback[Generator.fallback_tier(plan.tier) - 1][Generator.stored_pick(LevelData.NUMBERED, n, "", {})]
		check(g.level.blueprint_id == stored.level.blueprint_id and g.variation == "fallback " + stored.variation, "level %d hands out the stored pick" % n)
		check_eq(g.solve, stored.solve, "level %d: with the stored solve" % n)
		check_eq(_replay(g.level, g.solve.solution), g.solve.fewest_tray_uses, "level %d: the relabeled fallback keeps its solve" % n)
	var a := Generator.relabeled(LevelCatalog.fallback[7][0].level, 1)
	var b := Generator.relabeled(LevelCatalog.fallback[7][0].level, 2)
	check(a.screw_colors != b.screw_colors, "different seeds relabel differently")
	var r := Solver.solve(a, 400000)
	check_eq(r.fewest_tray_uses, LevelCatalog.fallback[7][0].solve.fewest_tray_uses, "relabeling keeps the fewest tray uses")
	check_eq(r.novice_won, LevelCatalog.fallback[7][0].solve.novice_won, "and the novice result")
	# The stored trap is the careless share as the generator judged it, with the tuning's second
	# look (G11b) where the share came near an edge of the tier's band: judge the relabeled level
	# the same way.
	var careless := Solver.prepared(a).share(Solver.CARELESS, Tuning.tier(8).careless, Tuning.second_look_games[Solver.CARELESS], Tuning.second_look_margin)
	check_eq(1.0 - careless, LevelCatalog.fallback[7][0].solve.trap, "and the trap measure")


func test_6_4_1_no_two_levels_within_5_hand_out_the_same_stored_level() -> void:
	_ready_catalog()
	# For numbered levels 9 to 1000, 400 days and 300 Relaxed levels per band, the stored level
	# each would hand out if it fell back: never the same as a level within 5 of it on the same
	# pool, and otherwise as far from its blueprint's planned uses as the pool allows once the
	# lower ranked neighbors' picks (rank: stream position mod 6) are taken out.
	var r := Tuning.recent_blueprints_excluded
	var streams: Array[Array] = [[LevelData.NUMBERED, "", range(FIRST, 1001)]]
	var days: Array[int] = []
	for day: int in 400:
		days.append(Seeds.date_of_day(Seeds.day_number(2026, 10, 19) + day))
	streams.append([LevelData.DAILY, "", days])
	for band: String in Tuning.BANDS:
		streams.append([LevelData.RELAXED, band, range(0, 300)])
	var levels := 0
	var same := 0
	var too_close := 0
	var full := 0
	var most := PackedStringArray()
	for stream: Array in streams:
		var kind: int = stream[0]
		var band: String = stream[1]
		var memo := {}
		var picks := {}
		var pools := {}
		var most_taken := 0
		# The pool each tier draws on in this stream (Relaxed's own for Relaxed, see stored_pool).
		var tier_pools := {}
		for t: int in range(1, Tuning.tiers.size() + 1):
			tier_pools[t] = Generator.stored_pool(kind, t, Generator.tray_for(kind, t))
		for number: int in stream[2]:
			var at := Generator.stream_position(kind, number)
			picks[at] = Generator.stored_pick(kind, number, band, memo)
			pools[at] = tier_pools[Generator.tier_of(kind, number, band)]
		for at: int in picks:
			levels += 1
			var number := Generator.stream_number(kind, at)
			var pool: Array = pools[at]
			for k: int in range(1, r + 1):
				if picks.has(at + k) and pools[at + k] == pools[at] and picks[at + k] == picks[at]:
					same += 1
					if same <= 5:
						check(false, "%s and %d ahead hand out the same stored level" % [LevelPrefetcher.key_for(kind, number, band), k])
			var taken := PackedInt32Array()
			for k: int in range(-r, r + 1):
				var other := at + k
				var in_stream := other > Tuning.tutorial_levels if kind == LevelData.NUMBERED else (other >= 0 if kind == LevelData.RELAXED else true)
				if k == 0 or posmod(other, r + 1) >= posmod(at, r + 1) or not in_stream:
					continue
				var other_number := Generator.stream_number(kind, other)
				if tier_pools[Generator.tier_of(kind, other_number, band)] == pool:
					taken.append(Generator.stored_pick(kind, other_number, band, memo))
			most_taken = maxi(most_taken, taken.size())
			var nearest := Generator.neighbor_distances(kind, number, band)
			var best := 0
			var left := 0
			for i: int in pool.size():
				if not taken.has(i):
					left += 1
					best = maxi(best, int(nearest.get((pool[i] as GeneratedLevel).level.blueprint_id, r + 1)))
			if left == 0:
				full += 1
				continue
			var got := int(nearest.get((pool[int(picks[at])] as GeneratedLevel).level.blueprint_id, r + 1))
			if taken.has(int(picks[at])) or got != best:
				too_close += 1
				if too_close <= 5:
					check(false, "%s: stored level %d is %d from a planned use; %d was possible" % [LevelPrefetcher.key_for(kind, number, band), picks[at], got, best])
		most.append("%s %s %d" % [LevelData.KIND_NAMES[kind], band, most_taken])
	print("        most lower ranked neighbors on one pool: %s" % ", ".join(most))
	check_eq(same, 0, "pairs within 5 on one pool with the same stored level, of %d levels" % levels)
	check_eq(full, 0, "levels whose lower ranked neighbors took every stored level")
	check_eq(too_close, 0, "picks nearer their blueprint than the pool allows")


func test_g7_every_tier_deals_every_board_it_suits_in_fair_shares() -> void:
	_ready_catalog()
	# Levels 9 to 3000 with the shipped data: each tier deals every board it suits (after its
	# skip list), or one board per level when it has fewer levels than boards; on the late tiers
	# (at least 4 levels per board) no board takes over a quarter of the tier, and on the others
	# at most one level over its fair share. G7 holds throughout, and levels 9 to 60 show at
	# least 20 boards.
	var r := Tuning.recent_blueprints_excluded
	var per_tier := {}
	var last: Array[int] = []
	var repeats := 0
	var early := {}
	for n: int in range(FIRST, 3001):
		var b := Generator.blueprint_for(LevelData.NUMBERED, n, "")
		var t := Tuning.tier_for_level(n)
		check(LevelCatalog.suits[t - 1].has(b), "level %d: a board its tier suits" % n)
		repeats += 1 if last.has(b) else 0
		last.append(b)
		if last.size() > r:
			last.pop_front()
		if not per_tier.has(t):
			per_tier[t] = {}
		var d: Dictionary = per_tier[t]
		d[b] = int(d.get(b, 0)) + 1
		if n <= 60:
			early[b] = true
	check_eq(repeats, 0, "levels within %d of each other with the same board (G7)" % r)
	check(early.size() >= 20, "levels %d to 60 show %d boards" % [FIRST, early.size()])
	var tiers := per_tier.keys()
	tiers.sort()
	for t: int in tiers:
		var d: Dictionary = per_tier[t]
		var suited := LevelCatalog.suits[t - 1].size()
		var levels := 0
		var most := 0
		for b: int in d:
			levels += int(d[b])
			most = maxi(most, int(d[b]))
		check_eq(d.size(), mini(levels, suited), "tier %d: boards dealt over %d levels, of %d it suits" % [t, levels, suited])
		if levels >= 4 * suited:
			check(most * 4 <= levels, "tier %d: the most used board has %d of %d levels, over a quarter" % [t, most, levels])
		else:
			@warning_ignore("integer_division")
			var fair := (levels + suited - 1) / suited
			check(most <= fair + 1, "tier %d: the most used board has %d of %d levels (fair share %d)" % [t, most, levels, fair])


func test_g7_numbered_schedule_repeats_its_period_without_a_repeat_at_the_wrap() -> void:
	_ready_catalog()
	var schedule := LevelCatalog.numbered_schedule
	var first: int = schedule[0]
	var periodic: int = schedule[1]
	var boards: PackedInt32Array = schedule[2]
	check_eq(first, Tuning.tutorial_levels + 1, "it starts after the tutorial")
	check_eq(boards.size(), periodic - first + Generator.NUMBERED_PERIOD, "the levels up to the repeating part, and one period")
	for n: int in range(periodic, periodic + 3 * Generator.NUMBERED_PERIOD):
		check_eq(Generator.blueprint_for(LevelData.NUMBERED, n, ""), Generator.blueprint_for(LevelData.NUMBERED, n + Generator.NUMBERED_PERIOD, ""), "level %d and one period later" % n)
		check_eq(Tuning.tier_for_level(n), Tuning.tier_for_level(n + Generator.NUMBERED_PERIOD), "the same tier one period later (%d)" % n)
	# Every blueprint that suits a tier from the repeating part on gets used there.
	var used := {}
	for n: int in range(periodic, periodic + Generator.NUMBERED_PERIOD):
		used[Generator.blueprint_for(LevelData.NUMBERED, n, "")] = true
	for t: int in [Tuning.tier_for_level(periodic), Tuning.tier_for_level(periodic + 1)]:
		for b: int in LevelCatalog.suits[t - 1]:
			check(used.has(b), "%s (tier %d) is dealt in the repeating part" % [LevelCatalog.blueprints[b].id, t])


func test_g11_attempt_i_is_a_pure_function_of_the_plan_and_i() -> void:
	_ready_catalog()
	for n: int in [12, 27, 58]:
		var plan := Generator.plan_for(LevelData.NUMBERED, n, "")
		check(Generator.uses_waves(plan.tier), "level %d: tier %d has waves" % [n, plan.tier])
		# In a row, sharing the varied boards, as _try_waves makes them.
		var row := GeneratedLevel.new()
		var boards := {}
		var before := row.reason_counts()
		var in_row: Array = []
		for i: int in 8:
			var kept := Generator.attempt(plan, i, row, null, boards)
			var after := row.reason_counts()
			var delta := PackedInt32Array()
			for j: int in after.size():
				delta.append(after[j] - before[j])
			before = after
			in_row.append([kept, delta, row.level.fingerprint() if kept else ""])
			row.level = null
		# Each alone, on a fresh record and no boards: the same outcome, for the same reason.
		for i: int in [7, 3, 0, 5]:
			var alone := GeneratedLevel.new()
			var kept := Generator.attempt(plan, i, alone)
			check_eq([kept, alone.reason_counts(), alone.level.fingerprint() if kept else ""], in_row[i], "level %d attempt %d alone and in a row" % [n, i])
			check_eq(alone.attempts, 1, "one attempt counted")


func test_g11_a_kept_level_is_the_same_twice_and_names_its_attempt() -> void:
	_ready_catalog()
	var kept := 0
	for n: int in [9, 13, 22, 33]:
		var a := Generator.make(LevelData.NUMBERED, n, "")
		var b := Generator.make(LevelData.NUMBERED, n, "")
		check_eq([a.level.fingerprint(), a.attempt, a.attempts, a.waves], [b.level.fingerprint(), b.attempt, b.attempts, b.waves], "level %d twice" % n)
		if a.fell_back:
			continue
		kept += 1
		if a.by_hint:
			# Made from the hints table: the hinted attempt alone.
			check(a.attempt == a.hint and a.attempts == 1, "level %d: kept the hinted attempt %d alone (%d of %d)" % [n, a.hint, a.attempt, a.attempts])
		else:
			check(a.attempt >= 0 and a.attempt < a.attempts, "level %d: kept attempt %d of %d" % [n, a.attempt, a.attempts])
		var again := GeneratedLevel.new()
		check(Generator.attempt(Generator.plan_for(LevelData.NUMBERED, n, ""), a.attempt, again), "level %d: its attempt alone is kept too" % n)
		check_eq(again.level.fingerprint() if again.level != null else "", a.level.fingerprint(), "level %d: the same level" % n)
		# The coloring's walk is kept (for a later check of how levels end): a win, every screw once.
		check_eq(a.walk.size(), a.level.screw_count(), "level %d: the walk takes every screw" % n)
		var state := PlayState.start(a.level)
		var ok := true
		for s: int in a.walk:
			ok = ok and state.tap(s).ok
		check(ok and state.status() == PlayState.WON, "level %d: the kept walk replays as a win" % n)
		check(a.last_wave_at >= -1 and a.last_wave_at < a.level.screw_count(), "level %d: the last wave fired at %d" % [n, a.last_wave_at])
	print("        %d of 4 kept without a fallback" % kept)


func test_g11_relaxed_levels_skip_the_bands() -> void:
	_ready_catalog()
	# Relaxed plays a tier's levels with Relaxed's tray, so its attempts never ask a test player.
	var asked := 0
	var made := 0
	for band: String in Tuning.BANDS:
		for i: int in 3:
			var g := Generator.make(LevelData.RELAXED, i, band)
			made += 1
			for p: int in 3:
				asked += g.band_high[p] + g.band_low[p]
			check(g.level != null and g.solve.solved and g.solve.complete, "Relaxed %s %d: solved" % [band, i])
	check_eq(asked, 0, "no Relaxed attempt was turned down for a band, of %d levels" % made)
	# The same tier and board with bands turns attempts down for them.
	var t := 6
	var b := LevelCatalog.suits[t - 1][0]
	var banded := Generator.make_forced(t, b, 4242, false, 20)
	var relaxed := Generator.make_forced(t, b, 4242, true, 20)
	var counted := 0
	for p: int in 3:
		counted += banded.band_high[p] + banded.band_low[p]
		check_eq(relaxed.band_high[p] + relaxed.band_low[p], 0, "relaxed make_forced asks no player %d" % p)
	check(counted > 0 or banded.attempt == 0, "the banded one does ask them")


func test_g11_an_old_tuning_file_still_makes_levels() -> void:
	_ready_catalog()
	var errors := PackedStringArray()
	check(Tuning.load_text(FileAccess.get_file_as_string("res://tests/logic/fixtures/tuning-v6.json"), errors), "the version 6 fixture loads: %s" % "; ".join(errors))
	LevelCatalog._sort_blueprints()
	var made := 0
	for t: int in [2, 5, 8]:
		check(not Generator.uses_waves(t), "tier %d has no waves in the old file" % t)
		var b := LevelCatalog.suits[t - 1][0]
		var g := Generator.make_forced(t, b, 777 + t)
		if g.level == null:
			continue
		made += 1
		check(g.solve.solved and g.solve.complete, "tier %d: solved" % t)
		check_eq(_replay(g.level, g.solve.solution), g.solve.fewest_tray_uses, "tier %d: the solution replays" % t)
		check_eq(g.attempt, -1, "tier %d: made the version 7 way (no attempt index)" % t)
	check(Tuning.load_text(FileAccess.get_file_as_string(Tuning.PATH), errors), "data/tuning.json loads again")
	LevelCatalog._sort_blueprints()
	check(made >= 2, "the old file made levels (%d of 3)" % made)


## G11: each test player the tier has a band for, measured on a fresh solver, wins a share of its
## games inside the band (whole percents compared as whole numbers), and a measured share in
## the result agrees.
func _check_bands(level: LevelData, r: SolveResult, spec: Tuning.TierSpec, where: String) -> void:
	var solver := Solver.prepared(level)
	for p: int in 3:
		var band := spec.band(p)
		if band.x < 0:
			continue
		# As the generator judges it: with the tuning's second look (G11b) near an edge.
		var share := solver.share(p, band, Tuning.second_look_games[p], Tuning.second_look_margin)
		var games := solver.games_played
		var won := int(round(share * games))
		check(share >= 0.0 and band.x * games <= 100 * won and 100 * won <= band.y * games, "%s: G11 %s wins %d of %d, band %d to %d" % [where, Solver.PLAYER_NAMES[p], won, games, band.x, band.y])
		var stored: float = [1.0 - r.trap if r.trap >= 0.0 else -1.0, r.one_ahead, r.digger][p]
		if stored >= 0.0:
			# The careless share is kept as the trap (1 less it): the same sums here.
			var expected := 1.0 - (1.0 - share) if p == Solver.CARELESS else share
			check_eq(stored, expected, "%s: the result's %s share" % [where, Solver.PLAYER_NAMES[p]])


func _replay(level: LevelData, solution: PackedInt32Array) -> int:
	var state := PlayState.start(level)
	for s: int in solution:
		if not state.tap(s).ok:
			return -1
	return state.tray_uses() if state.status() == PlayState.WON else -1


## The novice policy (GDD 6.4) through PlayState: the taps it makes before the level ends.
func _novice_taps(level: LevelData) -> int:
	var order: Array[int] = []
	for s: int in level.screw_count():
		order.append(s)
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := level.screw_center(a)
		var pb := level.screw_center(b)
		return pa.y < pb.y if pa.y != pb.y else (pa.x < pb.x if pa.x != pb.x else a < b))
	var state := PlayState.start(level)
	var taps := 0
	while state.status() == PlayState.PLAYING:
		var pick := -1
		for s: int in order:
			if state.is_free(s) and (pick < 0 or state.destination(s).x == PlayState.BOX):
				pick = s
				if state.destination(s).x == PlayState.BOX:
					break
		if pick < 0 or not state.tap(pick).ok:
			break
		taps += 1
	return taps


## The tap number of the last tap of a solution that PlayState sends to the tray, or 0.
func _last_tray_tap(level: LevelData, solution: PackedInt32Array) -> int:
	var state := PlayState.start(level)
	var last := 0
	for i: int in solution.size():
		if state.destination(solution[i]).x == PlayState.TRAY:
			last = i + 1
		state.tap(solution[i])
	return last


func _g5(level: LevelData) -> bool:
	var state := PlayState.start(level)
	for s: int in level.screw_count():
		if state.is_free(s) and state.destination(s).x == PlayState.BOX:
			return true
	return false


## The yyyymmdd date of a day number (days since 2000-01-01), by walking months.
func _date_of(day_number: int) -> int:
	var y := 2000
	var m := 1
	var d := 1
	var left := day_number
	while left > 0:
		var lengths := [31, 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
		var rest: int = lengths[m - 1] - d + 1
		if left >= rest:
			left -= rest
			d = 1
			m += 1
			if m > 12:
				m = 1
				y += 1
		else:
			d += left
			left = 0
	return y * 10000 + m * 100 + d
