# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The waves coloring (generator version 8, WaveColoring): its walk is a solution, its colors
## fill whole boxes in the queue's order, its first tap fits (G5), and the same inputs give the
## same colors. Also when waves may start and how the walk aims them.


func _ready_catalog() -> void:
	check(LevelCatalog.load_all(), "the catalog loads")


## A coloring as attempt i of a plan makes it, with the board it colors (null if the board
## breaks the tier's rules).
func _coloring(plan: Generator.Plan, i: int) -> Array:
	var spec := Generator.spec_for(plan)
	@warning_ignore("integer_division")
	var made := Generator._wave_board(plan, spec, i / Generator.ATTEMPTS_PER_BOARD)
	if made[0] == null:
		return [null, null, PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var board: LevelData = made[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(plan.seed_value, Generator.ATTEMPT, i)
	var n := board.screw_count()
	@warning_ignore("integer_division")
	var boxes := n / Tuning.box_slots
	var top := mini(mini(spec.colors.y, boxes), LevelData.MAX_COLORS)
	var queue := Generator._box_colors(boxes, rng.randi_range(spec.colors.x, top), rng)
	var depths: PackedInt32Array = spec.waves[i % spec.waves.size()]
	var starts := Generator._wave_starts(n, depths.size(), rng, spec.first_wave)
	var far := rng.randi_range(0, 99) < spec.far
	var walk := WaveColoring.color(board.geometry, queue, plan.tray, depths, starts, far, rng, Generator.wave_aim(spec, depths.size()))
	return [board, walk, queue, depths, starts]


func _plan(tier: int, blueprint: int, seed_value: int) -> Generator.Plan:
	var plan := Generator.Plan.new()
	plan.kind = LevelData.NUMBERED
	plan.tier = tier
	plan.group = Tuning.tier(tier).group
	plan.seed_value = seed_value
	plan.blueprint = blueprint
	plan.tray = Tuning.tier(tier).tray
	plan.peak = Tuning.tier(tier).peak.x
	return plan


func test_waves_the_walk_is_a_solution_with_whole_boxes_on_every_tier() -> void:
	_ready_catalog()
	var walks := 0
	var stuck := 0
	var built := 0
	for t: int in range(1, Tuning.tiers.size() + 1):
		if not Generator.uses_waves(t):
			continue
		var suits := LevelCatalog.suits[t - 1]
		for k: int in 12:
			var b := suits[k % suits.size()]
			var plan := _plan(t, b, Seeds.derive(0x7761, t, k))
			var made := _coloring(plan, k)
			if made[0] == null:
				continue
			var board: LevelData = made[0]
			var walk: WaveColoring = made[1]
			var queue: PackedInt32Array = made[2]
			var depths: PackedInt32Array = made[3]
			var starts: PackedInt32Array = made[4]
			var where := "tier %d %s (%d)" % [t, board.id, k]
			walks += 1
			if walk.colors.is_empty():
				stuck += 1
				check(walk.stuck != "" and walk.order.is_empty(), "%s: a stuck walk says why and has no order" % where)
				continue
			var n := board.screw_count()
			# Whole boxes: each color as many screws as three times its boxes in the queue.
			var per := {}
			for c: int in walk.colors:
				per[c] = int(per.get(c, 0)) + 1
			var boxes := {}
			for c: int in queue:
				boxes[c] = int(boxes.get(c, 0)) + Tuning.box_slots
			check_eq(per, boxes, "%s: every color fills its boxes" % where)
			for c: int in per:
				check_eq(int(per[c]) % Tuning.box_slots, 0, "%s: color %d a multiple of three" % [where, c])
			# G6 holds for the queue it was given.
			for i: int in range(1, queue.size()):
				check(queue[i] != queue[i - 1], "%s: G6" % where)
			# The walk replays in PlayState as a win, every screw once.
			var level := board.with_colors(walk.colors, queue, PackedStringArray())
			check(level != null, "%s: the colors make a level" % where)
			if level == null:
				continue
			check_eq(walk.order.size(), n, "%s: the walk takes every screw" % where)
			var state := PlayState.start(level)
			var ok := true
			for s: int in walk.order:
				ok = ok and state.tap(s).ok
			check(ok and state.status() == PlayState.WON, "%s: the walk replays as a win" % where)
			# G5: the walk's first tap fits a box.
			check(Generator.first_tap_fits(level), "%s: G5" % where)
			var first := PlayState.start(level)
			check_eq(first.destination(walk.order[0]).x, PlayState.BOX, "%s: the walk's first tap goes to a box" % where)
			# Waves: one entry per planned wave, none deeper than planned, none before it may start.
			check_eq(walk.built.size(), depths.size(), "%s: a built depth per planned wave" % where)
			var fired := 0
			for w: int in depths.size():
				check(walk.built[w] >= 0 and walk.built[w] <= depths[w], "%s: wave %d built %d of %d" % [where, w, walk.built[w], depths[w]])
				if walk.built[w] > 0:
					check(walk.fired_at[fired] >= starts[w], "%s: wave %d fired at %d, may start at %d" % [where, w, walk.fired_at[fired], starts[w]])
					fired += 1
					built += 1
			check_eq(walk.fired_at.size(), fired, "%s: a firing tap per built wave" % where)
			check(walk.hollow >= 0 and walk.hollow <= fired, "%s: hollow waves are built waves" % where)
	print("        %d walks, %d stuck, %d waves built" % [walks, stuck, built])
	check(walks >= 80, "enough walks (%d)" % walks)
	check(stuck * 20 <= walks, "at most one walk in twenty gets stuck (%d of %d)" % [stuck, walks])
	check(built * 2 >= walks, "waves get built (%d over %d walks)" % [built, walks])


func test_waves_the_same_inputs_give_the_same_colors() -> void:
	_ready_catalog()
	for t: int in [2, 6, 9]:
		var b := LevelCatalog.suits[t - 1][0]
		for k: int in 4:
			var plan := _plan(t, b, Seeds.derive(0x7762, t, k))
			var a := _coloring(plan, k)
			var again := _coloring(plan, k)
			if a[0] == null:
				continue
			var wa: WaveColoring = a[1]
			var wb: WaveColoring = again[1]
			check_eq([wa.colors, wa.order, wa.built, wa.fired_at, wa.leaks], [wb.colors, wb.order, wb.built, wb.fired_at, wb.leaks], "tier %d attempt %d: the same walk" % [t, k])


func test_waves_bite_and_aim_are_whole_numbers() -> void:
	# R (R - 1) ... over F (F - 1) ..., per mille, rounded down.
	check_eq(WaveColoring.bite_permille(10, 1, 5), 500, "one of ten with five slots")
	check_eq(WaveColoring.bite_permille(4, 1, 5), 1000, "more slots than free screws")
	check_eq(WaveColoring.bite_permille(6, 2, 3), 200, "3 * 2 over 6 * 5")
	check_eq(WaveColoring.bite_permille(7, 3, 3), 28, "3 * 2 * 1 over 7 * 6 * 5, rounded down")
	check_eq(WaveColoring.bite_permille(5, 3, 2), 0, "a dig deeper than the room cannot be found")
	_ready_catalog()
	var one := Tuning.tier(1)
	check_eq(Generator.wave_aim(one, 1), (one.careless.x + one.careless.y) * 5, "one wave aims at the middle of the careless band")
	for k: int in range(1, Tuning.MAX_WAVES + 1):
		var a := Generator.wave_aim(one, k)
		var target := (one.careless.x + one.careless.y) * 5
		var limit := target
		for _j: int in k - 1:
			limit *= 1000
		var p := 1
		var q := 1
		for _j: int in k:
			p *= a
			q *= a + 1
		check(p <= limit and q > limit, "%d waves: aim %d is the largest whose power stays at or under the target" % [k, a])
	var no_band := Tuning.tier(5).copy()
	no_band.careless = Vector2i(-1, -1)
	check_eq(Generator.wave_aim(no_band, 2), 1000, "no careless band: every wave fires as soon as it may")


func test_waves_first_wave_from_the_tuning_starts_the_first_wave_exactly() -> void:
	# A tier's "first_wave" f: the first wave of any plan once f screws are taken (no delay, and
	# not the third of the screws for a single wave); later waves as before, never before f. The
	# draws are the same as without it, so nothing else about an attempt changes.
	var rng := RandomNumberGenerator.new()
	var plain := RandomNumberGenerator.new()
	for f: int in [1, 2, 6]:
		for n: int in [15, 18, 24, 36]:
			for seed_value: int in 20:
				for k: int in range(1, 4):
					rng.seed = seed_value
					plain.seed = seed_value
					var starts := Generator._wave_starts(n, k, rng, f)
					var rule := Generator._wave_starts(n, k, plain)
					check_eq(rng.randi(), plain.randi(), "%d screws, %d waves: the same draws" % [n, k])
					check_eq(starts[0], f, "%d screws, %d waves: the first wave at %d" % [n, k, f])
					for w: int in range(1, k):
						@warning_ignore("integer_division")
						var base := 1 + w * n / k
						check(starts[w] >= maxi(f, base) and starts[w] >= f, "%d screws, %d waves: wave %d at %d" % [n, k, w, starts[w]])
						# Here 1 + w * n / k is past the designer's least start, so only f can move it.
						check_eq(starts[w], maxi(f, rule[w]), "%d screws, %d waves: wave %d keeps its delay" % [n, k, w])


func test_waves_start_no_earlier_than_the_designer_allows() -> void:
	# fun-4: no wave before 3 screws are taken; a single wave not before ceil(n / 3); several
	# waves spread through the level.
	var rng := RandomNumberGenerator.new()
	for n: int in [15, 18, 24, 30, 36]:
		for seed_value: int in 30:
			rng.seed = seed_value
			var one := Generator._wave_starts(n, 1, rng)
			@warning_ignore("integer_division")
			check(one[0] >= (n + 2) / 3, "%d screws: a single wave from ceil(n / 3) (got %d)" % [n, one[0]])
			for k: int in range(2, 4):
				var starts := Generator._wave_starts(n, k, rng)
				for w: int in k:
					@warning_ignore("integer_division")
					var base := 1 + w * n / k
					check(starts[w] >= maxi(Generator.FIRST_WAVE, base), "%d screws, %d waves: wave %d at %d" % [n, k, w, starts[w]])
					@warning_ignore("integer_division")
					check(starts[w] <= maxi(Generator.FIRST_WAVE, base + n / (k * Generator.START_SPREAD)), "%d screws, %d waves: wave %d not too late" % [n, k, w])
