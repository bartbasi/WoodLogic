# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The solver (docs/ARCHITECTURE.md 4.4, GDD 6.4 and 8): fewest tray uses, solutions that
## replay in PlayState, the novice policy, determinism, the tutorial designs, and timings.

const Kit := preload("res://tests/logic/kit.gd")
const MAX_STATES := 200000

## Set while a test has changed Tuning.open_boxes; cleanup() puts it back.
var _saved_open_boxes := -1

## Nine screws. A big C disc in front covers one A and one B, so with A and B open first the
## C must wait in the tray once: the answer is 1.
const ONE_TRAY_USE := [
	{"layer": 0, "shape": "disc", "center": [43, 45], "radius": 14, "holes": [[43, 45]], "colors": [2]},
	{"layer": 1, "shape": "disc", "center": [31, 45], "radius": 5, "holes": [[31, 45]], "colors": [0]},
	{"layer": 1, "shape": "disc", "center": [55, 45], "radius": 5, "holes": [[55, 45]], "colors": [1]},
	{"layer": 1, "shape": "disc", "center": [13, 15], "radius": 5, "holes": [[13, 15]], "colors": [0]},
	{"layer": 1, "shape": "disc", "center": [31, 15], "radius": 5, "holes": [[31, 15]], "colors": [0]},
	{"layer": 1, "shape": "disc", "center": [55, 15], "radius": 5, "holes": [[55, 15]], "colors": [1]},
	{"layer": 1, "shape": "disc", "center": [73, 15], "radius": 5, "holes": [[73, 15]], "colors": [1]},
	{"layer": 1, "shape": "disc", "center": [13, 75], "radius": 5, "holes": [[13, 75]], "colors": [2]},
	{"layer": 1, "shape": "disc", "center": [73, 75], "radius": 5, "holes": [[73, 75]], "colors": [2]},
]


## Nine screws whose order is forced. A one hole A bar in front (screw 0, at (43, 40)) covers
## the screw of a big C disc (screw 1), which covers six screws behind it (A A B B B C, screws
## 2 to 7). One more C screw (8) is free at the top. Boxes A, B, then C. So the first tap must
## be the bar, then the disc's C screw has to wait in the tray (tap 2), and after that nothing
## needs the tray. The novice (topmost fitting screw, else topmost free screw) taps the bar,
## then the top C screw into the tray, then the disc's C screw into the tray, and wins.
const FORCED := [
	{"layer": 0, "shape": "bar", "path": [[43, 40], [43, 60]], "width": 10, "holes": [[43, 40]], "colors": [0]},
	{"layer": 1, "shape": "disc", "center": [43, 52], "radius": 26, "holes": [[43, 52]], "colors": [2]},
	{"layer": 2, "shape": "disc", "center": [31, 34], "radius": 5, "holes": [[31, 34]], "colors": [0]},
	{"layer": 2, "shape": "disc", "center": [55, 34], "radius": 5, "holes": [[55, 34]], "colors": [0]},
	{"layer": 2, "shape": "disc", "center": [25, 52], "radius": 5, "holes": [[25, 52]], "colors": [1]},
	{"layer": 2, "shape": "disc", "center": [61, 52], "radius": 5, "holes": [[61, 52]], "colors": [1]},
	{"layer": 2, "shape": "disc", "center": [31, 70], "radius": 5, "holes": [[31, 70]], "colors": [1]},
	{"layer": 2, "shape": "disc", "center": [55, 70], "radius": 5, "holes": [[55, 70]], "colors": [2]},
	{"layer": 2, "shape": "disc", "center": [43, 10], "radius": 5, "holes": [[43, 10]], "colors": [2]},
]


func test_g9a_novice_taps_count_every_tap_until_the_loss() -> void:
	var base := Kit.level(FORCED, [0, 1, 2])
	check(BlueprintValidator.check(base).is_empty(), "the level keeps the blueprint rules: %s" % "; ".join(BlueprintValidator.check(base)))
	var state := PlayState.start(base)
	check(state.is_free(0) and state.is_free(8) and not state.is_free(1), "at the start only the bar and the top C screw are free")
	for s: int in range(2, 8):
		check(not state.is_free(s), "screw %d starts under the disc" % s)
	# Five slots: the novice wins, so it makes a tap per screw.
	var r := Solver.solve(base, MAX_STATES)
	check(r.novice_won, "with five tray slots the novice wins")
	check_eq(r.novice_taps, 9, "and makes all nine taps")
	# One slot: the bar into box A (tap 1), the top C screw into the tray (tap 2). Then the
	# disc's C screw is free but fits no box and the tray is full: lost after tap 2, a tray tap.
	var one := _with_tray(base, 1)
	var r1 := Solver.solve(one, MAX_STATES)
	check(not r1.novice_won, "with one tray slot the novice loses")
	check_eq(r1.novice_taps, 2, "after two taps, the second into the tray")
	check_eq(_novice_taps(one), 2, "PlayState agrees")
	# No slots: the bar (tap 1), then both free screws are C and nothing can go anywhere.
	var none := _with_tray(base, 0)
	var r0 := Solver.solve(none, MAX_STATES)
	check(not r0.novice_won and r0.novice_taps == 1, "with no tray the novice is out after one tap (got %d)" % r0.novice_taps)
	check_eq(_novice_taps(none), 1, "PlayState agrees")


func test_g9b_last_tray_use_is_the_tap_number_of_the_solutions_last_tray_tap() -> void:
	var base := Kit.level(FORCED, [0, 1, 2])
	for slots: int in [5, 1]:
		var level := _with_tray(base, slots)
		var r := Solver.solve(level, MAX_STATES)
		check(r.solved and r.fewest_tray_uses == 1, "%d slots: one tray use" % slots)
		check_eq(r.last_tray_use, 2, "%d slots: the only tray use any best solution makes is tap 2" % slots)
		check_eq(_tray_taps(level, r.solution), PackedInt32Array([2]), "%d slots: PlayState sends tap 2 to the tray" % slots)
	var unsolved := Solver.solve(_with_tray(base, 0), MAX_STATES)
	check(not unsolved.solved and unsolved.last_tray_use == 0, "no solution, no last tray use")
	var no_tray := Solver.solve(Kit.level([Kit.bar(0, [[20, 45], [66, 45]], 10, [[22, 45], [43, 45], [64, 45]], [0, 0, 0])], [0]), MAX_STATES)
	check(no_tray.solved and no_tray.fewest_tray_uses == 0 and no_tray.last_tray_use == 0, "a solution with no tray use: 0")
	# search_only gives it too (the generator measures with search_only, then measure).
	var searched := Solver.search_only(base, MAX_STATES)
	check_eq(searched.last_tray_use, 2, "search_only reports it")
	Solver.measure(base, searched)
	check_eq(searched.novice_taps, 9, "measure adds the novice taps")
	# The novice alone, as the generator measures the tries it may turn down.
	var level := Kit.random_colors(Kit.blueprint("lattice"), 7, _rng(12))
	var full := SolveResult.new()
	Solver.measure(level, full)
	var quick := SolveResult.new()
	Solver.measure(level, quick, false)
	check_eq([quick.novice_won, quick.novice_taps], [full.novice_won, full.novice_taps], "measure without the trap gives the same novice")
	check(quick.trap == 0.0 and full.trap > 0.0, "and leaves the trap unmeasured (full: %.2f)" % full.trap)


func test_probe_mistakes_and_traps_on_the_forced_level() -> void:
	# Phase 5 report measures (ProbeResult). At the start only the bar (A, fits box A) and the
	# top C screw are free, so the one wrong tap there is the top C screw into the tray.
	var base := Kit.level(FORCED, [0, 1, 2])
	var five := Solver.probe(base, Solver.solve(base, MAX_STATES).solution, 6, MAX_STATES, 1)
	check_eq(five.tolerance_at(0, 1), 1.0, "five slots: one wrong tap at the start is still winnable")
	check_eq(five.skipped[1], 6, "and then no second wrong tap can be made (only the bar is free, and it fits)")
	check_eq(five.greedy_fatal, 0, "five slots: no novice move along the solution is fatal")
	# One slot: the wrong tap fills the tray, and after the bar the disc's C screw is stuck.
	var one := _with_tray(base, 1)
	var p := Solver.probe(one, Solver.solve(one, MAX_STATES).solution, 6, MAX_STATES, 1)
	check_eq(p.tolerance_at(0, 1), 0.0, "one slot: one wrong tap at the start loses the level")
	# After the bar, the novice taps the top C screw (topmost, nothing fits) instead of the
	# disc's: the tray is full and the disc's C screw is stuck at once.
	check(p.greedy_fatal >= 1 and p.trap_delays.has(0), "one slot: a novice trap that springs at once (%d traps, delays %s)" % [p.greedy_fatal, p.trap_delays])
	check(p.trap_share() > 0.0, "a trap share")


func test_tray_loads_and_mistakes_at_on_the_forced_level() -> void:
	# The solution taps the bar (tray 0), then the disc's C screw into the tray (1), and the
	# tray empties when the C box arrives.
	var base := Kit.level(FORCED, [0, 1, 2])
	var solution := Solver.solve(base, MAX_STATES).solution
	var loads := Solver.tray_loads(base, solution)
	check_eq(loads.size(), 9, "a load after every tap")
	check_eq([loads[0], loads[1], loads[-1]], [0, 1, 0], "0 after the bar, 1 after the disc's screw, 0 at the end")
	# The one wrong tap at the start (the top C screw) is forgiven with five slots, fatal with one.
	check_eq(Solver.mistakes_at(base, solution, 0, 1, 4, MAX_STATES, 1), Vector4i(4, 0, 0, 0), "five slots: winnable every time")
	var one := _with_tray(base, 1)
	check_eq(Solver.mistakes_at(one, Solver.solve(one, MAX_STATES).solution, 0, 1, 4, MAX_STATES, 1), Vector4i(0, 4, 0, 0), "one slot: lost every time")
	check_eq(Solver.mistakes_at(base, solution, 0, 2, 4, MAX_STATES, 1), Vector4i(0, 0, 0, 4), "no second wrong tap can be made, so skipped")


func test_probe_novice_point_of_no_return() -> void:
	# The forced level: with five slots the novice wins (no point of no return); with one slot
	# it taps the bar, then the top C screw into the tray, and is stuck at once.
	var base := Kit.level(FORCED, [0, 1, 2])
	var five := Solver.probe(base, Solver.solve(base, MAX_STATES).solution, 2, MAX_STATES, 1)
	check_eq([five.novice_taps, five.no_return, five.hidden, five.peak_tray], [9, -1, 0, 1], "five slots: taps, no return, hidden, peak tray")
	var one := _with_tray(base, 1)
	var p := Solver.probe(one, Solver.solve(one, MAX_STATES).solution, 2, MAX_STATES, 1)
	check_eq([p.novice_taps, p.no_return, p.hidden, p.peak_tray], [2, 2, 0, 1], "one slot: taps, no return, hidden, peak tray")
	# Random colorings the novice loses: one tap before its point of no return the level can
	# still be won, and at it, it cannot.
	var rng := _rng(17)
	var checked := 0
	var hidden := 0
	var ids: Array[String] = ["bridge", "tree", "rings", "bricks", "pagoda", "barn", "castle", "crates", "ladybug", "dominoes"]
	for attempt: int in 40:
		if checked >= 4:
			break
		var id := ids[attempt % ids.size()]
		var bp := Kit.blueprint(id)
		var level := Kit.random_colors(bp, mini(7, int(bp.screw_count() / 3.0)), rng)
		var r := Solver.solve(level, MAX_STATES)
		if not r.solved or r.novice_won:
			continue
		var q := Solver.probe(level, r.solution, 2, MAX_STATES, 3)
		var path := _novice_path(level)
		check_eq(q.novice_taps, path.size(), "%s: the novice's taps" % id)
		check(q.no_return >= 1 and q.no_return <= path.size() and not q.no_return_unknown, "%s: a point of no return (%d of %d)" % [id, q.no_return, path.size()])
		check_eq(Solver.winnable_after(level, path.slice(0, q.no_return - 1), MAX_STATES), 1, "%s: still winnable one tap before" % id)
		check_eq(Solver.winnable_after(level, path.slice(0, q.no_return), MAX_STATES), 0, "%s: not at it" % id)
		check_eq(q.hidden, path.size() - q.no_return, "%s: the hidden stretch" % id)
		checked += 1
		hidden = maxi(hidden, q.hidden)
	check(checked >= 4, "checked %d novice losses (longest hidden stretch %d taps)" % [checked, hidden])
	print("        %d novice losses checked, longest hidden stretch %d taps" % [checked, hidden])


## The novice's taps through PlayState until the level ends.
func _novice_path(level: LevelData) -> PackedInt32Array:
	var order: Array[int] = []
	for s: int in level.screw_count():
		order.append(s)
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := level.screw_center(a)
		var pb := level.screw_center(b)
		return pa.y < pb.y if pa.y != pb.y else (pa.x < pb.x if pa.x != pb.x else a < b))
	var state := PlayState.start(level)
	var path := PackedInt32Array()
	while state.status() == PlayState.PLAYING:
		var pick := -1
		for s: int in order:
			if state.is_free(s) and (pick < 0 or state.destination(s).x == PlayState.BOX):
				pick = s
				if state.destination(s).x == PlayState.BOX:
					break
		if pick < 0 or not state.tap(pick).ok:
			break
		path.append(pick)
	return path


func test_probe_is_deterministic_and_counts_every_trial() -> void:
	var level := Kit.random_colors(Kit.blueprint("bridge"), 6, _rng(41))
	var r := Solver.solve(level, MAX_STATES)
	check(r.solved, "solved")
	var a := Solver.probe(level, r.solution, 5, MAX_STATES, 7)
	var b := Solver.probe(level, r.solution, 5, MAX_STATES, 7)
	check_eq([a.won, a.lost, a.unknown, a.skipped, a.greedy_fatal, a.trap_delays], [b.won, b.lost, b.unknown, b.skipped, b.greedy_fatal, b.trap_delays], "the same answer twice")
	for slot: int in ProbeResult.POINTS * ProbeResult.MAX_MISTAKES:
		check_eq(a.won[slot] + a.lost[slot] + a.unknown[slot] + a.skipped[slot], 5, "slot %d: every trial counted once" % slot)
	check_eq(a.greedy_states, level.screw_count(), "the novice is asked at every state along the solution")


func test_winnable_after_agrees_with_a_brute_force_over_play_state() -> void:
	# The probe's searches start mid level. From the start and a third along the solution, every
	# wrong tap (a free screw into the tray while another fits a box): the solver's answer must
	# match an independent search over PlayState for a win with any number of tray uses. Each
	# coloring also with a one slot tray, so that some wrong taps lose.
	var rng := _rng(63)
	var counts := PackedInt32Array([0, 0])
	for id: String in ["house", "windmill", "fish", "sailboat"]:
		for colors: int in [4, 5]:
			var five := Kit.random_colors(Kit.blueprint(id), colors, rng)
			for level: LevelData in [five, _with_tray(five, 1)]:
				_compare_wrong_taps(level, "%s, %d colors, %d slots" % [id, colors, level.tray_size], counts)
	check(counts[0] >= 40 and counts[1] >= 5, "compared %d wrong taps (%d of them lose the level)" % [counts[0], counts[1]])
	print("        %d wrong taps compared, %d lose the level" % [counts[0], counts[1]])


## Compares Solver.winnable_after with _reach for every wrong tap at two points of the solution.
## counts gets the wrong taps compared and those that lose.
func _compare_wrong_taps(level: LevelData, what: String, counts: PackedInt32Array) -> void:
	var r := Solver.solve(level, MAX_STATES)
	if not r.solved:
		return
	for at: int in [0, int(level.screw_count() / 3.0)]:
		var state := PlayState.start(level)
		for i: int in at:
			state.tap(r.solution[i])
		var fits := false
		var wrong := PackedInt32Array()
		for s: int in level.screw_count():
			if state.is_on_board(s) and state.is_free(s):
				var d := state.destination(s)
				if d.x == PlayState.BOX:
					fits = true
				elif d.x == PlayState.TRAY:
					wrong.append(s)
		if not fits:
			continue
		for s: int in wrong:
			var taps := r.solution.slice(0, at)
			taps.append(s)
			var answer := Solver.winnable_after(level, taps, MAX_STATES)
			state.tap(s)
			var brute := _reach(state, 30, {}, level.screw_count() - at - 1)
			state.undo()
			check_eq(answer, 1 if brute else 0, "%s: tap %d then %d" % [what, at, s])
			counts[0] += 1
			counts[1] += 0 if brute else 1


func test_g9_measures_match_play_state_on_random_colorings() -> void:
	# The solver's own model against PlayState: the novice's taps (won or lost) and the tap
	# number of every tray use along the solution.
	var rng := _rng(99)
	var lost := 0
	var with_tray := 0
	# The novice on every blueprint, with many colors so it often loses (no search needed).
	for file: String in DirAccess.get_files_at(Kit.BLUEPRINT_DIR):
		if not file.ends_with(".json"):
			continue
		var bp := Kit.blueprint(file.get_basename())
		for colors: int in [4, 6, 8]:
			var level := Kit.random_colors(bp, mini(colors, int(bp.screw_count() / 3.0)), rng)
			var m := SolveResult.new()
			Solver.measure(level, m)
			var taps := _novice_taps(level)
			check_eq(m.novice_taps, taps, "%s with %d colors: novice taps" % [bp.id, colors])
			check_eq(m.novice_won, taps == level.screw_count(), "%s with %d colors: won exactly when it tapped every screw" % [bp.id, colors])
			lost += 0 if m.novice_won else 1
	# The last tray use along solutions.
	for id: String in Kit.BLUEPRINTS:
		for colors: int in [3, 5, 7]:
			var base := Kit.blueprint(id)
			var level := Kit.random_colors(base, mini(colors, int(base.screw_count() / 3.0)), rng)
			var r := Solver.solve(level, MAX_STATES)
			check_eq(r.novice_taps, _novice_taps(level), "%s with %d colors: novice taps from solve" % [id, colors])
			if r.solved:
				var trays := _tray_taps(level, r.solution)
				check_eq(trays.size(), r.fewest_tray_uses, "%s: the solution's tray taps" % id)
				check_eq(r.last_tray_use, trays[-1] if not trays.is_empty() else 0, "%s with %d colors: last tray use" % [id, colors])
				with_tray += 0 if trays.is_empty() else 1
	check(lost >= 10 and with_tray >= 5, "the colorings include novice losses (%d) and solutions with tray uses (%d)" % [lost, with_tray])
	print("        novice lost %d random colorings; %d solutions used the tray" % [lost, with_tray])


func test_solver_one_bar_needs_no_tray() -> void:
	var level := Kit.level([Kit.bar(0, [[20, 45], [66, 45]], 10, [[22, 45], [43, 45], [64, 45]], [0, 0, 0])], [0])
	var r := Solver.solve(level, MAX_STATES)
	check(r.solved and r.complete, "solved and complete")
	check_eq(r.fewest_tray_uses, 0, "fewest tray uses")
	check_eq(r.solution.size(), 3, "three taps")
	check(r.novice_won, "the novice wins")
	check_eq(r.trap, 0.0, "no traps")


func test_solver_a_covering_disc_forces_one_tray_use() -> void:
	var level := Kit.level(ONE_TRAY_USE, [0, 1, 2])
	check(BlueprintValidator.check(level).is_empty(), "the level keeps the blueprint rules: %s" % "; ".join(BlueprintValidator.check(level)))
	var r := Solver.solve(level, MAX_STATES)
	check(r.solved and r.complete, "solved")
	check_eq(r.fewest_tray_uses, 1, "fewest tray uses")
	check_eq(_replay(level, r.solution), 1, "the solution replays with one tray use")
	check_eq(_brute_force(level), 1, "a brute force search agrees")


func test_solver_proves_a_level_unsolvable() -> void:
	var base := Kit.level(ONE_TRAY_USE, [0, 1, 2])
	var errors := PackedStringArray()
	var level := base.with_colors(base.screw_colors, base.queue, errors)
	level.tray_size = 0
	var r := Solver.solve(level, MAX_STATES)
	check(not r.solved, "not solved")
	check(r.complete, "and the search is complete, so it has no solution")
	check_eq(r.fewest_tray_uses, -1, "no tray use count")
	check(not r.novice_won, "the novice loses")
	check_eq(r.trap, 1.0, "every careless playout loses")


func test_solver_stops_at_max_states_at_the_same_point_every_time() -> void:
	var level := Kit.random_colors(Kit.blueprint("lattice"), 7, _rng(3))
	var a := Solver.solve(level, 50)
	var b := Solver.solve(level, 50)
	check(not a.complete, "stopped early")
	check_eq(a.states, b.states, "at the same point")
	check_eq(a.solved, b.solved, "with the same answer")


func test_solver_is_deterministic() -> void:
	for id: String in ["house", "bridge", "rings"]:
		var level := Kit.random_colors(Kit.blueprint(id), 4, _rng(7))
		var a := Solver.solve(level, MAX_STATES)
		var b := Solver.solve(level, MAX_STATES)
		check_eq(a.solution, b.solution, "%s: the same solution" % id)
		check_eq(a.states, b.states, "%s: the same states" % id)
		check_eq(a.trap, b.trap, "%s: the same trap" % id)
		check_eq(a.fewest_tray_uses, b.fewest_tray_uses, "%s: the same fewest tray uses" % id)


func test_solver_agrees_with_a_brute_force_search_over_play_state() -> void:
	var rng := _rng(21)
	var compared := 0
	for id: String in ["house", "sailboat", "windmill", "fish"]:
		for game: int in 3:
			var level := Kit.random_colors(Kit.blueprint(id), 3 + game, rng)
			var started := Time.get_ticks_msec()
			var r := Solver.solve(level, MAX_STATES)
			var best := _brute_force(level)
			check(r.complete, "%s game %d complete" % [id, game])
			check_eq(r.fewest_tray_uses, best, "%s game %d: fewest tray uses" % [id, game])
			print("        %s with %d colors: fewest tray uses %d (brute force %d ms)" % [id, 3 + game, best, Time.get_ticks_msec() - started])
			compared += 1
	for n: int in range(1, 9):
		check_eq(Solver.solve(Kit.tutorial(n), MAX_STATES).fewest_tray_uses, _brute_force(Kit.tutorial(n)), "tutorial %d" % n)
	check_eq(compared, 12, "levels compared")


func test_solver_agrees_with_brute_force_where_the_tray_matters() -> void:
	# Colorings the solver says need the tray, or have no solution. For an answer k, the
	# independent search must fail with k - 1 tray uses and succeed with k. For no solution, it
	# must find no win within 3 tray uses. (Its cost grows fast with the budget, so the test
	# keeps to k of 4 or less.)
	var rng := _rng(77)
	var pressured := 0
	var unsolvable := 0
	var tries := 0
	while (pressured < 12 or unsolvable < 2) and tries < 400:
		tries += 1
		var id: String = ["house", "windmill", "fish", "sailboat", "bridge", "tree", "rings", "bricks"][tries % 8]
		var base := Kit.blueprint(id)
		var level := Kit.random_colors(base, mini(7, int(base.screw_count() / 3.0)), rng)
		var r := Solver.solve(level, MAX_STATES)
		check(r.complete, "%s: complete" % id)
		var started := Time.get_ticks_msec()
		if r.solved and r.fewest_tray_uses >= 1 and r.fewest_tray_uses <= 4 and pressured < 12:
			pressured += 1
			var k := r.fewest_tray_uses
			check(not _reach(PlayState.start(level), k - 1, {}, level.screw_count()), "%s: no win with %d tray uses" % [id, k - 1])
			check(_reach(PlayState.start(level), k, {}, level.screw_count()), "%s: a win with %d tray uses" % [id, k])
			print("        %s: %d colors, fewest tray uses %d, %d states (brute force %d ms)" % [id, level.color_count(), k, r.states, Time.get_ticks_msec() - started])
		elif not r.solved and unsolvable < 2:
			unsolvable += 1
			check(not _reach(PlayState.start(level), 3, {}, level.screw_count()), "%s: no win within 3 tray uses" % id)
			print("        %s: %d colors, no solution, %d states (brute force %d ms)" % [id, level.color_count(), r.states, Time.get_ticks_msec() - started])
	check_eq(pressured, 12, "colorings that need the tray")
	check_eq(unsolvable, 2, "colorings with no solution")


func test_solver_safe_move_rule_never_changes_the_answer() -> void:
	# On every blueprint, random colors from easy to dense: the search with the safe move rule
	# finds the same fewest tray uses as the search without it, and never more states.
	var rng := _rng(404)
	var compared := 0
	var saved := 0
	var total := 0
	for file: String in DirAccess.get_files_at(Kit.BLUEPRINT_DIR):
		if not file.ends_with(".json"):
			continue
		var base := Kit.blueprint(file.get_basename())
		var boxes := int(base.screw_count() / 3.0)
		for colors: int in [mini(3, boxes), mini(5, boxes), mini(7, boxes)]:
			var level := Kit.random_colors(base, colors, rng)
			var with := Solver.search_only(level, 60000, true)
			var without := Solver.search_only(level, 60000, false)
			if with.complete and without.complete:
				compared += 1
				check_eq(with.fewest_tray_uses, without.fewest_tray_uses, "%s with %d colors" % [base.id, colors])
				check(with.states <= without.states, "%s with %d colors: %d states, %d without the rule" % [base.id, colors, with.states, without.states])
				saved += without.states - with.states
				total += without.states
				if with.solved:
					check_eq(_replay(level, with.solution), with.fewest_tray_uses, "%s: the pruned solution replays" % base.id)
			elif without.complete:
				check(false, "%s with %d colors: the rule made the search miss its budget" % [base.id, colors])
	check(compared >= 100, "compared %d levels" % compared)
	print("        %d levels compared; the rule saves %d of %d states (%.0f percent)" % [compared, saved, total, 100.0 * saved / maxi(total, 1)])


func test_solver_general_path_with_three_open_boxes() -> void:
	# The search has a fast path for two open boxes and a general one for other counts
	# (data/tuning.json could change it). Tuning is changed only around the calls that read it,
	# and cleanup() puts it back even if one of them fails.
	var rng := _rng(31)
	var levels: Array[LevelData] = []
	for id: String in ["house", "windmill", "fish", "bridge", "rings"]:
		for colors: int in [4, 5]:
			levels.append(Kit.random_colors(Kit.blueprint(id), colors, rng))
	var results: Array[SolveResult] = []
	var replays: Array[PlayState] = []
	var searches: Array[PlayState] = []
	_saved_open_boxes = Tuning.open_boxes
	Tuning.open_boxes = 3
	for level: LevelData in levels:
		results.append(Solver.solve(level, MAX_STATES))
		replays.append(PlayState.start(level))
		searches.append(PlayState.start(level))
	Tuning.open_boxes = _saved_open_boxes
	_saved_open_boxes = -1
	for i: int in levels.size():
		var level := levels[i]
		var r := results[i]
		check(r.solved and r.complete, "%s with three open boxes solved" % level.id)
		for t: int in r.solution:
			replays[i].tap(t)
		check(replays[i].status() == PlayState.WON and replays[i].tray_uses() == r.fewest_tray_uses, "%s: the solution replays with three open boxes" % level.id)
		var k := r.fewest_tray_uses
		# _reach undoes every move it tries, so one three box state serves both searches.
		if k >= 1:
			check(not _reach(searches[i], k - 1, {}, level.screw_count(), 3), "%s: no win with %d tray uses" % [level.id, k - 1])
		check(_reach(searches[i], k, {}, level.screw_count(), 3), "%s: a win with %d tray uses" % [level.id, k])
	check_eq(Tuning.open_boxes, 2, "Tuning is back to two open boxes")
	check_eq(results.size(), 10, "levels compared")


func test_solver_solutions_replay_in_play_state_on_every_blueprint() -> void:
	var rng := _rng(5)
	for id: String in Kit.BLUEPRINTS:
		for colors: int in [3, 5]:
			var level := Kit.random_colors(Kit.blueprint(id), colors, rng)
			var r := Solver.solve(level, MAX_STATES)
			check(r.solved and r.complete, "%s with %d colors solved" % [id, colors])
			check_eq(r.solution.size(), level.screw_count(), "%s: one tap per screw" % id)
			check_eq(_replay(level, r.solution), r.fewest_tray_uses, "%s: the replay wins with the fewest tray uses" % id)


func test_6_4_novice_policy_matches_play_state() -> void:
	var rng := _rng(9)
	var wins := 0
	var games := 0
	for id: String in Kit.BLUEPRINTS:
		for colors: int in [2, 4, 6]:
			var level := Kit.random_colors(Kit.blueprint(id), mini(colors, int(level_boxes(id))), rng)
			var r := Solver.solve(level, MAX_STATES)
			var won := _novice(level)
			check_eq(r.novice_won, won, "%s with %d colors" % [id, colors])
			games += 1
			if won:
				wins += 1
	check(games == 30, "games played")
	print("        novice won %d of %d random colorings" % [wins, games])


func level_boxes(id: String) -> float:
	return Kit.blueprint(id).screw_count() / 3.0


func test_8_tutorial_levels_are_solvable_without_the_tray_and_cannot_be_lost() -> void:
	# GDD section 8 and 12 item 15: tray par and par time from the table, no tray use needed,
	# and no reachable losing state.
	var tray_par := [2, 2, 3, 2, 2, 2, 1, 1]
	var par_time := [30, 50, 65, 50, 65, 50, 85, 85]
	var screws := [3, 6, 9, 6, 9, 6, 12, 12]
	for n: int in range(1, 9):
		var level := Kit.tutorial(n)
		check(level != null, "tutorial %d loads" % n)
		if level == null:
			continue
		check_eq(level.screw_count(), screws[n - 1], "tutorial %d screws" % n)
		check_eq(level.tray_par, tray_par[n - 1], "tutorial %d tray par" % n)
		check_eq(level.par_time_s, par_time[n - 1], "tutorial %d par time" % n)
		check_eq(level.par_time_s, Stars.par_time(level.screw_count(), 60), "tutorial %d par time is 10 s plus 6 s a screw" % n)
		var r := Solver.solve(level, MAX_STATES)
		check(r.solved and r.complete, "tutorial %d solved" % n)
		check_eq(r.fewest_tray_uses, 0, "tutorial %d fewest tray uses" % n)
		check_eq(_replay(level, r.solution), 0, "tutorial %d: the solution replays" % n)
		var all := Solver.explore(level, MAX_STATES)
		check(all["complete"], "tutorial %d explored" % n)
		check_eq(all["lost"], 0, "tutorial %d lost states" % n)
		check(r.novice_won, "tutorial %d: the novice wins" % n)
		print("        tutorial %d: %d screws, %d reachable states, %d wins, trap %.2f" % [n, level.screw_count(), all["states"], all["won"], r.trap])


func test_8_tutorial_hints_name_screws_that_are_free_when_pointed_at() -> void:
	# The hand points at screws in order; each must be on the board when its turn comes (the
	# first covered one in level 4 is the wiggle).
	for n: int in range(1, 9):
		var level := Kit.tutorial(n)
		var state := PlayState.start(level)
		for s: int in level.hint:
			check(state.is_on_board(s), "tutorial %d: hint screw %d is on the board" % [n, s])
			if state.is_free(s):
				check(state.tap(s).ok, "tutorial %d: hint screw %d can be tapped" % [n, s])


func test_explore_counts_losses() -> void:
	var base := Kit.level(ONE_TRAY_USE, [0, 1, 2])
	var errors := PackedStringArray()
	var level := base.with_colors(base.screw_colors, base.queue, errors)
	level.tray_size = 0
	var all := Solver.explore(level, MAX_STATES)
	check(all["complete"], "complete")
	check_eq(all["won"], 0, "no wins")
	check(all["lost"] > 0, "some losses")


func test_solver_timing_table_for_the_shipped_blueprints() -> void:
	# Random but valid colors (seeded): 3, 5 and 7 colors (as many as the boxes allow), a few
	# games each, on every blueprint in data/blueprints. Random colors can make a level with no
	# solution, which the generator throws away. Wall-clock times on this PC are for the report
	# only; a mid-range phone runs GDScript several times slower.
	var rng := _rng(2026)
	var games := 4
	var budget := 100000
	var lines := PackedStringArray()
	lines.append("| Blueprint | Screws | Layers | Colors | Solved | No solution | Stopped | Fewest tray uses | Novice wins | Trap (mean) | States (max) | ms (median) | ms (max) |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	var all_ms := PackedInt32Array()
	var files := PackedStringArray()
	for file: String in DirAccess.get_files_at(Kit.BLUEPRINT_DIR):
		if file.ends_with(".json"):
			files.append(file.get_basename())
	files.sort()
	for id: String in files:
		var base := Kit.blueprint(id)
		var boxes := int(base.screw_count() / 3.0)
		for colors: int in _color_counts(boxes):
			var ms := PackedInt32Array()
			var fewest := PackedInt32Array()
			var novice := 0
			var trap := 0.0
			var states := 0
			var unsolvable := 0
			var stopped := 0
			for _g: int in games:
				var level := Kit.random_colors(base, colors, rng)
				var r := Solver.solve(level, budget)
				if r.solved:
					check(r.complete, "%s: a solution found is always proven" % id)
					check_eq(_replay(level, r.solution), r.fewest_tray_uses, "%s: the solution replays" % id)
					fewest.append(r.fewest_tray_uses)
				elif r.complete:
					unsolvable += 1
					check(not r.novice_won, "%s: the novice cannot win a level with no solution" % id)
				else:
					stopped += 1
				ms.append(r.ms)
				all_ms.append(r.ms)
				novice += 1 if r.novice_won else 0
				trap += r.trap
				states = maxi(states, r.states)
			ms.sort()
			fewest.sort()
			var range_text := "%d to %d" % [fewest[0], fewest[-1]] if not fewest.is_empty() else "none"
			lines.append("| %s | %d | %d | %d | %d | %d | %d | %s | %d | %.2f | %d | %d | %d |" % [id, base.screw_count(), base.layer_count(), colors, fewest.size(), unsolvable, stopped, range_text, novice, trap / games, states, ms[games >> 1], ms[-1]])
	all_ms.sort()
	print("")
	for l: String in lines:
		print(l)
	print("        %d solves, %d games per row, max_states %d: median %d ms, 95th percentile %d ms, worst %d ms" % [all_ms.size(), games, budget, all_ms[all_ms.size() >> 1], all_ms[int(all_ms.size() * 0.95)], all_ms[-1]])


## Twelve screws for the test players (G11). Colors A, B, C, D, one box each, queue A B C D.
## A big A disc (screw T, at (43, 45)) hides two A and three B screws; two C discs (X1 in front
## at (37, 45), X2 behind it at (49, 45)) both cover T, so T needs both in the tray. A third C
## disc (Y, at (15, 78)) hides two D screws, and a D screw (at (70, 80)) is free. At the start
## nothing fits A or B. With two tray slots: the digger sends X1 and X2 (the shortest run that
## frees a fit) and wins; the one ahead player sends Y (it uncovers the most) and then has one
## slot for a dig of two, so it loses; the careless player wins only when its first two random
## tray taps are X1 and X2.
const PLAYERS := [
	{"layer": 2, "shape": "disc", "center": [43, 45], "radius": 16, "holes": [[43, 45]], "colors": [0]},
	{"layer": 3, "shape": "disc", "center": [35, 38], "radius": 4, "holes": [[35, 38]], "colors": [0]},
	{"layer": 3, "shape": "disc", "center": [51, 38], "radius": 4, "holes": [[51, 38]], "colors": [0]},
	{"layer": 3, "shape": "disc", "center": [35, 52], "radius": 4, "holes": [[35, 52]], "colors": [1]},
	{"layer": 3, "shape": "disc", "center": [51, 52], "radius": 4, "holes": [[51, 52]], "colors": [1]},
	{"layer": 3, "shape": "disc", "center": [43, 58], "radius": 4, "holes": [[43, 58]], "colors": [1]},
	{"layer": 0, "shape": "disc", "center": [37, 45], "radius": 8, "holes": [[37, 45]], "colors": [2]},
	{"layer": 1, "shape": "disc", "center": [49, 45], "radius": 8, "holes": [[49, 45]], "colors": [2]},
	{"layer": 0, "shape": "disc", "center": [15, 78], "radius": 9, "holes": [[15, 78]], "colors": [2]},
	{"layer": 1, "shape": "disc", "center": [11, 78], "radius": 3, "holes": [[11, 78]], "colors": [3]},
	{"layer": 1, "shape": "disc", "center": [19, 78], "radius": 3, "holes": [[19, 78]], "colors": [3]},
	{"layer": 0, "shape": "disc", "center": [70, 80], "radius": 4, "holes": [[70, 80]], "colors": [3]},
]


func test_g11_the_test_players_follow_their_rules() -> void:
	var level := _with_tray(Kit.level(PLAYERS, [0, 1, 2, 3]), 2)
	var t := Kit.screw_at(level, 43, 45)
	var x1 := Kit.screw_at(level, 37, 45)
	var x2 := Kit.screw_at(level, 49, 45)
	var y := Kit.screw_at(level, 15, 78)
	var d3 := Kit.screw_at(level, 70, 80)
	var state := PlayState.start(level)
	var free := PackedInt32Array()
	for s: int in level.screw_count():
		if state.is_free(s):
			free.append(s)
			check(state.destination(s).x == PlayState.TRAY, "screw %d fits no open box at the start" % s)
	free.sort()
	var expected := PackedInt32Array([x1, x2, y, d3])
	expected.sort()
	check_eq(free, expected, "at the start only X1, X2, Y and the D screw are free")
	check(not state.is_free(t), "T starts under X1 and X2")
	var solver := Solver.prepared(level)
	var key := solver._start_key
	var loose := solver._free(key & solver._ob_mask)
	var fit := solver._fit_mask(key)
	check_eq(loose & fit, 0, "the solver agrees nothing fits")
	# One ahead: no tray tap frees a fit, so the one that uncovers the most (Y frees two).
	for seed_value: int in 20:
		var pick: int = solver._bit_index[solver._one_ahead_pick(key & solver._ob_mask, loose, fit, _rng(seed_value))]
		check_eq(pick, y, "one ahead sends Y to the tray (rng %d)" % seed_value)
	# Digger: the shortest run of tray taps after which a free screw fits is X1 and X2.
	var firsts := {}
	for seed_value: int in 20:
		var pick: int = solver._bit_index[solver._digger_pick(key, 0, loose, fit, _rng(seed_value))]
		check(pick == x1 or pick == x2, "the digger starts the dig of X1 and X2 (rng %d: %d)" % [seed_value, pick])
		firsts[pick] = true
	check_eq(firsts.size(), 2, "either screw of the dig may come first")
	# Whole games.
	check_eq(solver.share(Solver.DIGGER), 1.0, "the digger always wins")
	check_eq(solver.share(Solver.ONE_AHEAD), 0.0, "one ahead always loses")
	var careless := solver.share(Solver.CARELESS)
	check(careless > 0.0 and careless < 0.5, "the careless player wins sometimes, by luck (%.2f; about one in six)" % careless)
	# The careless share is the trap measure the other way round, game for game.
	var solved := Solver.solve(level, MAX_STATES)
	check(solved.solved and solved.fewest_tray_uses == 2, "the level is solvable with two tray uses")
	check_eq(1.0 - solved.trap, careless, "careless share = 1 - trap")
	var all := SolveResult.new()
	Solver.measure_players(level, all)
	check_eq([1.0 - all.trap, all.one_ahead, all.digger], [careless, 0.0, 1.0], "measure_players gives the same three")
	check_eq(Solver.prepared(level).share(Solver.CARELESS), careless, "the same games every time")
	# One slot more (a tray of three), and one ahead sometimes gets through after Y: it then has
	# two slots for X1 and X2, which it finds only by luck (no tap of the two uncovers anything).
	var roomy := Solver.prepared(_with_tray(level, 3)).share(Solver.ONE_AHEAD)
	check(roomy > 0.0 and roomy < 1.0, "with three slots one ahead gets through sometimes (%.2f)" % roomy)


func test_g11_one_ahead_takes_the_tray_tap_that_frees_a_fit() -> void:
	# PLAYERS with X2 moved off T: now X1 alone covers T, so one tray tap (X1) frees a fit, and
	# one ahead takes it although Y uncovers more screws. One tray slot.
	var planks := PLAYERS.duplicate(true)
	planks[7]["center"] = [70, 62]
	planks[7]["holes"] = [[70, 62]]
	var level := _with_tray(Kit.level(planks, [0, 1, 2, 3]), 1)
	var x1 := Kit.screw_at(level, 37, 45)
	var solver := Solver.prepared(level)
	var key := solver._start_key
	var loose := solver._free(key & solver._ob_mask)
	var fit := solver._fit_mask(key)
	check_eq(loose & fit, 0, "nothing fits at the start")
	for seed_value: int in 10:
		check_eq(solver._bit_index[solver._one_ahead_pick(key & solver._ob_mask, loose, fit, _rng(seed_value))], x1, "one ahead sends X1 (rng %d)" % seed_value)
		check_eq(solver._bit_index[solver._digger_pick(key, 0, loose, fit, _rng(seed_value))], x1, "so does the digger (rng %d)" % seed_value)
	check_eq(solver.share(Solver.ONE_AHEAD), 1.0, "one ahead wins")
	check_eq(solver.share(Solver.DIGGER), 1.0, "the digger wins")
	var careless := solver.share(Solver.CARELESS)
	check(careless > 0.0 and careless < 0.6, "the careless player picks X1 about one time in four (%.2f)" % careless)


func test_g11_a_share_stops_once_its_band_is_out_of_reach() -> void:
	var level := _with_tray(Kit.level(PLAYERS, [0, 1, 2, 3]), 2)
	var solver := Solver.prepared(level)
	check_eq(solver.share(Solver.DIGGER, Vector2i(90, 100)), 1.0, "inside the band: the full share")
	check_eq(solver.share(Solver.DIGGER, Vector2i(0, 50)), -1.0, "the digger wins too often for 0 to 50")
	check_eq(solver.band_miss, 1, "too many wins")
	check_eq(solver.share(Solver.ONE_AHEAD, Vector2i(10, 100)), -1.0, "one ahead wins too rarely for 10 to 100")
	check_eq(solver.band_miss, -1, "too few wins")
	check_eq(solver.share(Solver.ONE_AHEAD, Vector2i(0, 0)), 0.0, "0 to 0 holds a share of 0")
	check_eq(solver.band_miss, 0, "no miss")
	# A share right at an edge is inside: whole percents, compared as whole numbers.
	var careless := solver.share(Solver.CARELESS)
	var won := int(round(careless * Solver.PLAYER_GAMES[Solver.CARELESS]))
	@warning_ignore("integer_division")
	var low := 100 * won / Solver.PLAYER_GAMES[Solver.CARELESS]
	check_eq(solver.share(Solver.CARELESS, Vector2i(low, low + 1)), careless, "a band from the share's whole percent down holds it")
	check_eq(solver.share(Solver.CARELESS, Vector2i(low + 2, 100)), -1.0, "a band starting above it does not")


func cleanup() -> void:
	if _saved_open_boxes >= 0:
		Tuning.open_boxes = _saved_open_boxes
		_saved_open_boxes = -1
	await super()


func _color_counts(boxes: int) -> Array[int]:
	var out: Array[int] = []
	for c: int in [3, 5, 7]:
		if c <= mini(boxes, 8):
			out.append(c)
	return out


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Plays a solution in PlayState and returns its tray uses, or -1 if it does not win.
func _replay(level: LevelData, solution: PackedInt32Array) -> int:
	var state := PlayState.start(level)
	for s: int in solution:
		if not state.tap(s).ok:
			return -1
	return state.tray_uses() if state.status() == PlayState.WON else -1


## The novice policy (GDD 6.4) played through PlayState's public API.
func _novice(level: LevelData) -> bool:
	var state := PlayState.start(level)
	_novice_play(level, state)
	return state.status() == PlayState.WON


## The taps the novice policy makes through PlayState before the level ends (GDD G9a).
func _novice_taps(level: LevelData) -> int:
	return _novice_play(level, PlayState.start(level))


func _novice_play(level: LevelData, state: PlayState) -> int:
	var order: Array[int] = []
	for s: int in level.screw_count():
		order.append(s)
	order.sort_custom(func(a: int, b: int) -> bool:
		var pa := level.screw_center(a)
		var pb := level.screw_center(b)
		return pa.y < pb.y if pa.y != pb.y else pa.x < pb.x)
	var taps := 0
	while state.status() == PlayState.PLAYING:
		var pick := -1
		var first := -1
		for s: int in order:
			if not state.is_free(s):
				continue
			if first < 0:
				first = s
			if state.destination(s).x == PlayState.BOX:
				pick = s
				break
		if pick < 0:
			pick = first
		if not state.tap(pick).ok:
			break
		taps += 1
	return taps


## The tap numbers (from 1) at which PlayState sends a solution's screw to the tray.
func _tray_taps(level: LevelData, solution: PackedInt32Array) -> PackedInt32Array:
	var state := PlayState.start(level)
	var out := PackedInt32Array()
	for i: int in solution.size():
		if state.destination(solution[i]).x == PlayState.TRAY:
			out.append(i + 1)
		state.tap(solution[i])
	return out


## The same level with another tray size (as test_solver_proves_a_level_unsolvable does).
func _with_tray(base: LevelData, slots: int) -> LevelData:
	var errors := PackedStringArray()
	var level := base.with_colors(base.screw_colors, base.queue, errors)
	level.tray_size = slots
	return level


## The fewest tray uses by an independent search over PlayState itself: for budgets 0, 1, 2
## and so on, a depth first search (tap, recurse, undo) for a win with at most that many tray
## uses. Positions are remembered by the board, the boxes and the tray's colors slot by slot,
## so this shares nothing with the solver's model.
func _brute_force(level: LevelData) -> int:
	for budget: int in 13:
		var state := PlayState.start(level)
		if _reach(state, budget, {}, level.screw_count()):
			return budget
	return -1


func _reach(state: PlayState, budget: int, failed: Dictionary, left: int, boxes: int = 2) -> bool:
	var key := _key(state, boxes)
	if failed.get(key, -1) >= budget:
		return false
	for s: int in state.level().screw_count():
		if not state.is_free(s):
			continue
		var dest := state.destination(s)
		if dest.x == PlayState.NONE or (dest.x == PlayState.TRAY and budget == 0):
			continue
		if left == 1:
			# The last screw wins if it goes into a box. (A won game cannot be undone.)
			if dest.x == PlayState.BOX:
				return true
			continue
		state.tap(s)
		var ok := _reach(state, budget - (1 if dest.x == PlayState.TRAY else 0), failed, left - 1, boxes)
		state.undo()
		if ok:
			return true
	failed[key] = budget
	return false


func _key(state: PlayState, boxes: int) -> String:
	var level := state.level()
	var on := 0
	for s: int in level.screw_count():
		if state.is_on_board(s):
			on |= 1 << s
	var parts := PackedStringArray([str(on)])
	for position: int in boxes:
		var box := state.open_box(position)
		parts.append("%d:%d" % [box.x, box.y])
	for s: int in state.tray():
		parts.append(str(level.screw_colors[s]) if s >= 0 else "-")
	return ",".join(parts)


func test_g10_least_peak_is_the_smallest_tray_that_still_solves() -> void:
	# G10b rests on this: a solution whose fullest moment holds L screws fits a tray of L slots,
	# and a tray of L slots holds no more, so the least peak over every solution is the smallest
	# tray that still has one. Checked against a brute force over PlayState (any number of tray
	# uses) on small random colorings, and peak_holds against it.
	var rng := _rng(808)
	var compared := 0
	var below := 0
	for id: String in ["house", "windmill", "fish", "sailboat", "bridge", "tree"]:
		for colors: int in [4, 5, 6]:
			var base := Kit.blueprint(id)
			var level := Kit.random_colors(base, mini(colors, int(base.screw_count() / 3.0)), rng)
			var r := Solver.solve(level, MAX_STATES)
			if not r.solved:
				continue
			var least := Generator.least_peak(level, r, 0, MAX_STATES)
			var brute := -1
			for slots: int in Tuning.tray_size + 1:
				if _reach(PlayState.start(_with_tray(level, slots)), 30, {}, level.screw_count()):
					brute = slots
					break
			check_eq(least, brute, "%s with %d colors: least peak" % [id, colors])
			check(least <= r.peak_tray, "%s: the least is at most the solution's own peak" % id)
			check_eq(Generator.peak_holds(level, r, least, MAX_STATES), 1, "%s: G10 holds at the least peak" % id)
			check_eq(Generator.peak_holds(level, r, least + 1, MAX_STATES), 0, "%s: and not one above it" % id)
			compared += 1
			below += 1 if least < r.peak_tray else 0
	check(compared >= 12, "compared %d colorings (%d with a least peak below the solution's own)" % [compared, below])
	print("        %d colorings compared; on %d the least peak is below the solution's own peak" % [compared, below])
	# The forced level: the disc's C screw must wait, alone.
	var forced := Kit.level(FORCED, [0, 1, 2])
	var f := Solver.solve(forced, MAX_STATES)
	check_eq([f.peak_tray, Generator.peak_holds(forced, f, 1, MAX_STATES), Generator.peak_holds(forced, f, 2, MAX_STATES)], [1, 1, 0], "forced level: peak 1 holds, 2 does not")
