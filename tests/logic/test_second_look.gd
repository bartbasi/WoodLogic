# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The designer's two rules of 3 December 2026 (docs/reviews/qa-7.md F1 and F3): the second look
## at a test player's share near an edge of its band (G11b; Solver.share and the tuning's
## "second_look"), and the ceiling on the least peak tray load (G10c; the tier's "peak_max").
## Old data without the keys makes the levels of before: test_golden proves that on the shipped
## data.

const SECOND_LOOK: Array[int] = [128, 64, 48]

var _saved_margin := 0
var _saved_games := PackedInt32Array()
var _saved_ceilings := PackedInt32Array()
var _touched := false


func _ready_catalog() -> void:
	check(LevelCatalog.load_all(), "the catalog loads")


## Keeps the tuning's second look and ceilings, so cleanup can put them back after a test sets
## them directly.
func _save_tuning() -> void:
	if _touched:
		return
	_saved_margin = Tuning.second_look_margin
	_saved_games = Tuning.second_look_games.duplicate()
	_saved_ceilings = PackedInt32Array()
	for t: Tuning.TierSpec in Tuning.tiers:
		_saved_ceilings.append(t.peak_max)
	_touched = true


func cleanup() -> void:
	if _touched:
		Tuning.second_look_margin = _saved_margin
		Tuning.second_look_games = _saved_games
		for i: int in Tuning.tiers.size():
			Tuning.tiers[i].peak_max = _saved_ceilings[i]
		_touched = false
	await super()


## A player's wins as Solver.share plays them: Vector2i(over the first look's games, over those
## and extra more), from the player's own seed.
func _wins(solver: Solver, player: int, extra: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = Solver.PLAYER_SEEDS[player]
	var first: int = Solver.PLAYER_GAMES[player]
	var won := 0
	var first_won := 0
	for i: int in first + extra:
		if solver._game(player, rng):
			won += 1
		if i == first - 1:
			first_won = won
	return Vector2i(first_won, won)


## A level, a player and a band such that the player's first look is inside the band, right at
## an edge that is not 0 or 100, while its total over the second look's games is outside:
## [level, player, band, wins], or [] if levels 21 to 80 have none.
func _edge_case() -> Array:
	for n: int in range(21, 81):
		var level := LevelCatalog.get_level(LevelData.NUMBERED, n, "").level
		var solver := Solver.prepared(level)
		for player: int in [Solver.ONE_AHEAD, Solver.CARELESS]:
			var g: int = Solver.PLAYER_GAMES[player]
			var total: int = g + SECOND_LOOK[player]
			var w := _wins(solver, player, SECOND_LOOK[player])
			@warning_ignore("integer_division")
			var high := (100 * w.x + g - 1) / g
			@warning_ignore("integer_division")
			var low := (100 * w.x) / g
			if high < 100 and 100 * w.y > high * total:
				return [level, player, Vector2i(0, high), w]
			if low > 0 and 100 * w.y < low * total:
				return [level, player, Vector2i(low, 100), w]
	return []


func test_g11b_a_share_just_inside_an_edge_is_turned_down_on_the_total() -> void:
	_ready_catalog()
	var found := _edge_case()
	check(not found.is_empty(), "levels 21 to 80 have a share just inside an edge whose total is outside")
	if found.is_empty():
		return
	var level: LevelData = found[0]
	var player: int = found[1]
	var band: Vector2i = found[2]
	var w: Vector2i = found[3]
	var g: int = Solver.PLAYER_GAMES[player]
	var solver := Solver.prepared(level)
	var who: String = Solver.PLAYER_NAMES[player]
	# The first look alone keeps it: inside, over the first look's games.
	check_eq(solver.share(player, band), float(w.x) / g, "%s %s: inside %s on the first look" % [level.id, who, band])
	check_eq(solver.games_played, g, "over %d games" % g)
	# With the second look the total is judged, and it is outside, on the side the total went.
	check_eq(solver.share(player, band, SECOND_LOOK[player], 10), -1.0, "%s: turned down on the total (%d of %d)" % [who, w.y, g + SECOND_LOOK[player]])
	check_eq(solver.band_miss, 1 if band.x == 0 else -1, "missed on the side the total went")
	check(solver.games_played > g and solver.games_played <= g + SECOND_LOOK[player], "stopped once out of reach, after the first look (%d games)" % solver.games_played)
	# The same answer twice: it depends on the level alone.
	check_eq(solver.share(player, band, SECOND_LOOK[player], 10), -1.0, "the same again")


func test_g11b_no_second_look_far_from_an_edge_or_at_0_and_100() -> void:
	_ready_catalog()
	var level := LevelCatalog.get_level(LevelData.NUMBERED, 30, "").level
	var solver := Solver.prepared(level)
	var p := Solver.ONE_AHEAD
	var w := _wins(solver, p, 64)
	# A band of 0 to 100 has no edge: nothing lies beyond either end.
	check_eq(solver.share(p, Vector2i(0, 100), 64, 10), float(w.x) / 16, "0 to 100: the first look")
	check_eq(solver.games_played, 16, "no more games")
	# A share more than the margin from both edges plays no more either.
	@warning_ignore("integer_division")
	var pct := (100 * w.x) / 16
	if pct >= 25 and pct <= 75:
		check_eq(solver.share(p, Vector2i(pct - 20, pct + 20), 64, 10), float(w.x) / 16, "far from both edges")
		check_eq(solver.games_played, 16, "no more games far from the edges")
	# Near an edge with the total still inside: the share is the total's.
	@warning_ignore("integer_division")
	var high := maxi((100 * w.x + 15) / 16, (100 * w.y + 79) / 80)
	if high < 100:
		check_eq(solver.share(p, Vector2i(0, high), 64, 100), float(w.y) / 80, "judged on the total, inside")
		check_eq(solver.games_played, 80, "over 80 games")
	# Edges by the rule: within the margin of a low edge above 0 or a high edge below 100.
	check(Solver.near_edge(2, 16, Vector2i(10, 50), 10), "12.5 percent is within 10 of 10")
	check(not Solver.near_edge(4, 16, Vector2i(10, 50), 10), "25 percent is not within 10 of 10 or 50")
	check(Solver.near_edge(0, 16, Vector2i(0, 5), 10), "0 percent is within 10 of the top edge 5")
	check(not Solver.near_edge(16, 16, Vector2i(80, 100), 10) and Solver.near_edge(14, 16, Vector2i(80, 100), 10), "100 is no edge; 87.5 is within 10 of 80")


func test_g11b_the_generator_judges_bands_with_the_tuning_second_look() -> void:
	_ready_catalog()
	var found := _edge_case()
	if found.is_empty():
		check(false, "no edge case found")
		return
	var level: LevelData = found[0]
	var player: int = found[1]
	var band: Vector2i = found[2]
	var solver := Solver.prepared(level)
	var spec := Tuning.tier(level.tier).copy()
	spec.careless = band if player == Solver.CARELESS else Vector2i(-1, -1)
	spec.one_ahead = band if player == Solver.ONE_AHEAD else Vector2i(-1, -1)
	spec.digger = Vector2i(-1, -1)
	var players: Array[int] = [player]
	_save_tuning()
	Tuning.second_look_margin = 0
	var r := SolveResult.new()
	check(Generator._bands_hold(solver, spec, r, GeneratedLevel.new(), players), "kept without a second look")
	check_eq(r.games[player], Solver.PLAYER_GAMES[player], "over the first look's games")
	Tuning.second_look_margin = 10
	Tuning.second_look_games = PackedInt32Array(SECOND_LOOK)
	var out := GeneratedLevel.new()
	check(not Generator._bands_hold(solver, spec, SolveResult.new(), out, players), "turned down with the tuning's second look")
	check_eq(out.band_high[player] + out.band_low[player], 1, "counted as a band miss")
	# A count of 0 leaves the player out of the second look.
	Tuning.second_look_games[player] = 0
	check(Generator._bands_hold(solver, spec, SolveResult.new(), GeneratedLevel.new(), players), "no second look with a count of 0")


func test_g10c_a_level_over_the_ceiling_is_turned_down() -> void:
	_ready_catalog()
	# A kept late level whose least peak is the tray's 3.
	for n: int in range(50, 200):
		var plan := Generator.plan_for(LevelData.NUMBERED, n, "")
		var hint := LevelCatalog.hint_for(LevelData.NUMBERED, n)
		if plan.tier < 8 or hint < 0:
			continue
		var g := GeneratedLevel.new()
		if not Generator.attempt(plan, hint, g):
			continue
		var least := Generator.least_peak(g.level, g.solve, 0, 400000)
		if least < 3:
			continue
		check_eq(Generator.peak_ceiling_holds(g.level, g.solve, least - 1, 400000), 0, "level %d: a ceiling under its least peak %d fails" % [n, least])
		check_eq(Generator.peak_ceiling_holds(g.level, g.solve, least, 400000), 1, "level %d: its least peak holds" % n)
		check_eq(Generator._ceiling_check(g.level, g.solve, g.solve.peak_tray, 400000).y, 0, "free when the solution found keeps under it")
		check_eq(Generator.peak_ceiling_holds(g.level, g.solve, 0, 400000), 1, "no ceiling")
		# The tier's peak_max turns the same attempt down, after every other check, and counts it.
		_save_tuning()
		Tuning.tiers[plan.tier - 1].peak_max = least - 1
		var again := GeneratedLevel.new()
		check(not Generator.attempt(plan, hint, again), "level %d: turned down under a ceiling of %d" % [n, least - 1])
		check_eq(again.high_peak, 1, "counted as over the ceiling")
		check_eq(again.reason_counts()[GeneratedLevel.REASONS.find("peak over ceiling")], 1, "named in the reasons")
		check(not Generator.saved_level_holds(g.level, plan.tier), "the saved-level check holds the ceiling too")
		Tuning.tiers[plan.tier - 1].peak_max = least
		var kept := GeneratedLevel.new()
		check(Generator.attempt(plan, hint, kept), "level %d: kept at a ceiling of its least peak" % n)
		check_eq(kept.level.fingerprint() if kept.level != null else "", g.level.fingerprint(), "the same level")
		# The kept level's solve says how many games each share it was judged on is over.
		for p: int in 3:
			if Tuning.tier(plan.tier).band(p).x >= 0:
				check(kept.solve.games[p] >= Solver.PLAYER_GAMES[p], "level %d: the games of %s's share are kept (%d)" % [n, Solver.PLAYER_NAMES[p], kept.solve.games[p]])
		check(Generator.saved_level_holds(g.level, plan.tier), "and the saved-level check passes it")
		return
	check(false, "levels 50 to 199 have a kept late level with a least peak of 3")


func test_g10c_and_g11b_leave_relaxed_alone() -> void:
	_ready_catalog()
	# Relaxed is not held to the ladder: no bands, so no second look, and no ceiling.
	var before := Generator.make(LevelData.RELAXED, 0, "medium")
	_save_tuning()
	for t: Tuning.TierSpec in Tuning.tiers:
		t.peak_max = 1
	Tuning.second_look_margin = 50
	Tuning.second_look_games = PackedInt32Array([500, 500, 500])
	var after := Generator.make(LevelData.RELAXED, 0, "medium")
	check_eq(after.level.fingerprint(), before.level.fingerprint(), "the same Relaxed level")
