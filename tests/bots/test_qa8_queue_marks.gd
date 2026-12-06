# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends QaFlowCase
## Acceptance item 13f, the queue marks (GDD R4 "The rest of the queue", docs/UX.md 3.2.2), tested
## from the player's side and against the rule. The expected marks are never taken from
## PlayState.queue_rest() or from the HUD's helpers: they are worked out here from level.queue and
## a count of the boxes this test has seen close (boxes closed by a tap or a Screwdriver, less the
## ones an Undo took back). The next box is entry min(2 + closed, size), the two previews follow,
## and everything after them is the rest: queue.slice(next + 2). The scene's answer is read from
## its debug snapshot ("queue_rest", "queue_slide", "fixes") and from the LevelHud's public mark
## getters. tests/logic/test_play_state.gd (test_r4_*) and tests/level/test_queue_marks.gd are not
## repeated. The golden levels test (tests/logic/test_golden_levels.gd, run by the full suite) is
## what shows "the level itself is the same as without the marks"; it is not rebuilt here.

const SCENE := "res://src/level/level_scene.tscn"
## GDD R1 and R4: boxes open at once, boxes previewed, and UX 3.2.2: the most marks drawn, their
## size, their pitch, where the first one sits under the first preview, and the preview width.
const OPEN := 2
const PREVIEW := 2
const MAX_MARKS := 8
const MARK_W := 13.0
const MARK_H := 7.0
const PITCH := 16.0
const UNDER_FIRST_PREVIEW := Vector2(0.0, 46.0)
const PREVIEW_W := 62.0
const EPS := 0.02

var _sc: LevelScene
var _hud: LevelHud
var _mirror: PlayState
var _tr: Track
var _label := ""
var _instant := false
var _driver_covered := false
var _size := Vector2(360.0, 640.0)
var _closes := 0
var _fell := false
var _swung := false
var _cascades := 0
var _undone_after := {"close": 0, "cascade": 0, "fell": 0, "swung": 0, "loss": 0, "five": 0}


## What this test has seen: the queue and how many boxes are closed now. `per_action` holds the
## boxes each undoable action closed, so an Undo can take the last one back.
class Track extends RefCounted:
	var queue := PackedInt32Array()
	var per_action: Array[int] = []
	var closed := 0

	func _init(q: PackedInt32Array) -> void:
		queue = q

	func took(r: TapResult) -> void:
		var n := 0
		for e: LogicEvent in r.events:
			if e.kind == LogicEvent.BOX_CLOSED:
				n += 1
		per_action.append(n)
		closed += n

	func undid() -> void:
		closed -= per_action.pop_back()

	func next() -> int:
		return mini(OPEN + closed, queue.size())

	func previews() -> PackedInt32Array:
		return queue.slice(next(), mini(next() + PREVIEW, queue.size()))

	func rest() -> PackedInt32Array:
		return queue.slice(mini(next() + PREVIEW, queue.size()))


# == The scene and what it shows ==

func _begin(level: LevelData, label: String, instant: bool = false) -> void:
	_sc = (load(SCENE) as PackedScene).instantiate() as LevelScene
	add_node(_sc)
	_sc.set_layout_size(_size)
	_instant = instant
	_sc.set_instant(instant)
	_sc.play(level, false)
	await frames(2)
	_hud = nodes_of(_sc, "LevelHud")[0] as LevelHud
	_label = label
	_restart_tracking(level)
	_sc.debug_step(2.0)
	_moment("start", true)


func _restart_tracking(level: LevelData) -> void:
	_mirror = PlayState.start(level)
	_tr = Track.new(level.queue)


## Compares what the scene shows with what the rule says it must show, now.
func _moment(what: String, settled: bool) -> void:
	var tag := "%s, %s" % [_label, what]
	var snap := _sc.debug_snapshot()
	var shown: PackedInt32Array = snap["queue_rest"]
	var want := _tr.rest()
	check_eq(shown, want, "%s: the marks are the queue after the previews" % tag)
	check_eq(int(snap["fixes"]), 0, "%s: the scene never had to repair its marks" % tag)
	var drawn := _hud.queue_marks_drawn()
	check_eq(drawn, mini(want.size(), MAX_MARKS), "%s: marks drawn (none for an empty rest, at most 8)" % tag)
	check(drawn <= MAX_MARKS, "%s: never more than 8 marks" % tag)
	if want.is_empty():
		check_eq(_hud.queue_mark_rect(0), Rect2(), "%s: an empty rest draws no mark" % tag)
	var lay := _sc.get_layout()
	var bs := lay.box_scale
	var slide := _hud.get_queue_slide()
	check(slide >= -EPS, "%s: the slide is never to the left of rest (%f)" % [tag, slide])
	var origin := lay.preview_pos[0] + UNDER_FIRST_PREVIEW * bs
	for k: int in drawn:
		var r := _hud.queue_mark_rect(k)
		check_between(r.size.x, MARK_W * bs - EPS, MARK_W * bs + EPS, "%s: mark %d width" % [tag, k])
		check_between(r.size.y, MARK_H * bs - EPS, MARK_H * bs + EPS, "%s: mark %d height" % [tag, k])
		check_between(r.position.y, origin.y - EPS, origin.y + EPS, "%s: mark %d is on the line under the previews" % [tag, k])
		check_between(r.position.x, origin.x + (PITCH * k + slide) * bs - EPS, origin.x + (PITCH * k + slide) * bs + EPS, "%s: mark %d place (pitch 16, slide %f)" % [tag, k, slide])
		if settled:
			check(r.end.x <= lay.preview_pos[1].x + PREVIEW_W * bs + EPS, "%s: mark %d stays inside the previews' width" % [tag, k])
	if settled:
		check_between(slide, -EPS, EPS, "%s: settled, the marks are at rest" % tag)
		check_eq(snap["preview"], _tr.previews(), "%s: the previews are the two entries before the rest" % tag)
		check_eq((snap["preview"] as PackedInt32Array) + shown, _tr.queue.slice(_tr.next()), "%s: previews then marks are all the boxes still to come" % tag)
		check_eq(str(var_to_str(_sc.get_state().snapshot())), str(var_to_str(_mirror.snapshot())), "%s: the scene and the mirror agree" % tag)


func _rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k: int in _hud.queue_marks_drawn():
		out.append(_hud.queue_mark_rect(k))
	return out


func _settle(what: String) -> void:
	_sc.debug_step(2.0)
	_moment(what + " (settled)", true)


## One tap on the scene and the mirror together. Returns whether it was accepted.
func _tap(s: int, settle: bool = true) -> bool:
	var before := _rects()
	var slide_before := _hud.get_queue_slide()
	var rest_before := _hud.get_queue_rest().size()
	var r := _sc.tap_screw(s)
	var m := _mirror.tap(s)
	check_eq(r.ok, m.ok, "%s: the scene and the mirror agree that tap %d is %s" % [_label, s, "accepted" if m.ok else "refused"])
	_closes = 0
	_fell = false
	_swung = false
	if not m.ok:
		return false
	for e: LogicEvent in m.events:
		if e.kind == LogicEvent.BOX_CLOSED:
			_closes += 1
		elif e.kind == LogicEvent.PLANK_FELL:
			_fell = true
		elif e.kind == LogicEvent.PLANK_SWUNG:
			_swung = true
	_tr.took(m)
	if _closes >= 2:
		_cascades += 1
	_moment("after tap %d" % s, false)
	# The marks that left the line are the ones that slide: a close moves one mark to the previews,
	# so n boxes closed move min(n, marks there were). With fewer marks than boxes closed, nothing
	# is left on the line to slide.
	var moved := mini(_closes, rest_before)
	if moved > 0 and slide_before < EPS and not _instant:
		# Nothing jumps: a mark is where its place in the old line was, then slides left.
		check_between(_hud.get_queue_slide(), PITCH * moved - EPS, PITCH * moved + EPS, "%s: a close of %d box(es) with %d marks starts the slide at %d units" % [_label, _closes, rest_before, int(PITCH) * moved])
		if moved < _closes:
			check_eq(_hud.queue_marks_drawn(), 0, "%s: boxes closed past the last mark, so no mark is left to slide" % _label)
		var now := _rects()
		for k: int in now.size():
			if k + moved < before.size():
				check(now[k].position.is_equal_approx(before[k + moved].position), "%s: mark %d did not jump when %d box(es) closed" % [_label, k, moved])
	if settle:
		_settle("after tap %d" % s)
	return true


func _undo(what: String, settle: bool = true) -> bool:
	if not _mirror.can_undo():
		return false
	var m := _mirror.undo()
	check(m.ok, "%s: the mirror takes the undo (%s)" % [_label, what])
	if not m.ok:
		return false
	_sc.use_helper("undo")
	_tr.undid()
	_moment("after undo (%s)" % what, false)
	if settle:
		_settle("after undo (%s)" % what)
	return true


## Uses the Extra slot on the scene and the mirror; false if the logic refused it.
func _extra() -> bool:
	var m := _mirror.use_extra_slot()
	check(m.ok, "%s: the Extra slot was taken" % _label)
	if not m.ok:
		return false
	_sc.use_helper("extra_slot")
	check_eq(_sc.get_state().tray().size(), _mirror.tray().size(), "%s: the scene opened the Extra slot too" % _label)
	_moment("after Extra slot", false)
	_settle("after Extra slot")
	return true


## Screwdriver on a covered screw that fits a box (any screw that fits a box if none is covered).
## Returns whether it was used; `_driver_covered` says whether the screw was covered.
func _driver() -> bool:
	_driver_covered = false
	var pick := -1
	for s: int in _mirror.level().screw_count():
		if _mirror.is_on_board(s) and _mirror.destination(s).x == PlayState.BOX:
			if pick < 0 or (not _mirror.is_free(s) and _mirror.is_free(pick)):
				pick = s
	if pick < 0:
		return false
	_driver_covered = not _mirror.is_free(pick)
	var m := _mirror.use_screwdriver(pick)
	if not m.ok:
		return false
	_sc.use_helper("screwdriver")
	_sc.tap_at(_sc.get_layout().gu_to_scene(_mirror.level().screw_center(pick)))
	_tr.took(m)
	_moment("after Screwdriver on %d" % pick, false)
	_settle("after Screwdriver on %d" % pick)
	check(not _sc.get_state().is_on_board(pick), "%s: the Screwdriver took screw %d" % [_label, pick])
	return true


func _retry(what: String) -> void:
	_sc.retry()
	_restart_tracking(_sc.get_level())
	_moment(what, false)
	_settle(what)


## Taps `count` screws from the solution that are still on the board (all of them when -1),
## with an Undo and the same tap again after each kind of event the first time it is seen.
func _play(sol: PackedInt32Array, count: int = -1) -> int:
	var done := 0
	for s: int in sol:
		if count >= 0 and done >= count:
			break
		if _mirror.status() != PlayState.PLAYING:
			break
		if not _mirror.is_on_board(s):
			continue
		if not _tap(s):
			continue
		done += 1
		var kind := ""
		if _closes >= 2:
			kind = "cascade"
		elif _closes == 1:
			kind = "close"
		elif _fell:
			kind = "fell"
		elif _swung:
			kind = "swung"
		if kind != "" and int(_undone_after[kind]) < 2 and _mirror.status() == PlayState.PLAYING:
			if _undo("after a %s" % kind):
				_undone_after[kind] = int(_undone_after[kind]) + 1
				_tap(s)
	return done


## Taps (screw ids) that end in a loss, found on a copy of the rules by random play; empty if
## none turns up in 300 tries.
func _find_loss(level: LevelData) -> PackedInt32Array:
	for seed_value: int in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + seed_value
		var st := PlayState.start(level)
		var taps := PackedInt32Array()
		for step: int in 200:
			if st.status() == PlayState.LOST:
				return taps
			if st.status() != PlayState.PLAYING:
				break
			var free: Array[int] = []
			for s: int in level.screw_count():
				if st.is_on_board(s) and st.is_free(s) and st.destination(s).x != PlayState.NONE:
					free.append(s)
			if free.is_empty():
				break
			var pick := free[rng.randi() % free.size()]
			if not st.tap(pick).ok:
				break
			taps.append(pick)
	return PackedInt32Array()


## Loses (by a sequence found in advance), then takes the loss back (R29), and goes on undoing to
## the start of the attempt (R28). With `extra_first` the Extra slot is used to clear the loss
## instead (R37), and the Undos come after.
func _lose_and_unwind(extra_first: bool = false) -> void:
	var taps := _find_loss(_mirror.level())
	# A tutorial level cannot be lost by random play (the tray is roomy and the board is small).
	var tutorial := _mirror.level().kind == LevelData.TUTORIAL
	check(tutorial or not taps.is_empty(), "%s: a loss was found to play" % _label)
	for s: int in taps:
		_tap(s)
	if not taps.is_empty():
		check_eq(_mirror.status(), PlayState.LOST, "%s: the replayed taps end in a loss" % _label)
	if _mirror.status() == PlayState.LOST:
		_moment("lost", true)
		if extra_first:
			if _extra():
				check_eq(_mirror.status(), PlayState.PLAYING, "%s: the Extra slot cleared the loss" % _label)
				check_eq(_sc.get_state().status(), PlayState.PLAYING, "%s: and the scene's state left LOST too" % _label)
				_undone_after["loss"] = int(_undone_after["loss"]) + 1
		elif _undo("after a loss"):
			_undone_after["loss"] = int(_undone_after["loss"]) + 1
	while _mirror.can_undo():
		_undo("back to the start")
	check_eq(_tr.closed, 0, "%s: undone to the start, nothing is closed" % _label)
	_moment("back at the start", true)


## The whole walk for one level: every kind of moment in the 13f list.
func _walk(g: GeneratedLevel, label: String, need_covered: bool = false) -> void:
	var level := g.level
	var sol := g.solve.solution
	var queue_before := level.queue.duplicate()
	var par_before := level.tray_par
	var par_time_before := level.par_time_s
	await _begin(level, label)
	check_eq(_tr.rest(), level.queue.slice(OPEN + PREVIEW), "%s: at the start the rest is the queue from entry 4" % label)
	var total := sol.size()
	_play(sol, maxi(1, int(total * 0.25)))
	check(_extra(), "%s: the Extra slot was used in the walk" % label)
	_play(sol, maxi(1, int(total * 0.08)))
	check(_driver(), "%s: the Screwdriver was used in the walk" % label)
	if need_covered:
		check(_driver_covered, "%s: the Screwdriver was used on a covered screw" % label)
	_play(sol, maxi(1, int(total * 0.17)))
	# Five Undos in a row, each one checked, then play to the end.
	var n := 0
	while n < 5 and _undo("one of five in a row"):
		n += 1
	check_eq(n, 5, "%s: five Undos in a row were possible" % label)
	_undone_after["five"] = int(_undone_after["five"]) + 1
	_play(sol)
	var guard := 0
	while _mirror.status() == PlayState.PLAYING and guard < 5:
		guard += 1
		_play(sol)
	_moment("end of the first game", true)
	check_eq(_mirror.status(), PlayState.WON, "%s: the first game is won" % label)
	check_eq(_sc.get_state().status(), PlayState.WON, "%s: and the scene's state says so too" % label)
	check_eq(_hud.queue_marks_drawn(), 0, "%s: won, no mark is left" % label)
	_retry("Retry after the game")
	_play(sol, 3)
	_retry("Retry in the middle of a game")
	_lose_and_unwind()
	check_eq(level.queue, queue_before, "%s: the queue itself is untouched" % label)
	check_eq(level.tray_par, par_before, "%s: tray par is untouched" % label)
	check_eq(level.par_time_s, par_time_before, "%s: par time is untouched" % label)


# == The four kinds of level ==

func test_tutorial_level_7_shows_no_marks_at_any_moment() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 7)
	check_eq(g.level.queue.size(), 4, "level 7 has 4 boxes: nothing is left after the two open and the two previewed")
	await _walk(g, "tutorial 7")
	check_eq(_hud.queue_marks_drawn(), 0, "tutorial 7: no mark at the end")


func test_numbered_level_100_marks_follow_every_moment() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 100)
	check(g.level.queue.size() > OPEN + PREVIEW, "level 100 has a rest to show (%d boxes)" % g.level.queue.size())
	await _walk(g, "numbered 100", true)
	check(int(_undone_after["loss"]) > 0, "numbered 100: an Undo after a loss was tried")
	check(int(_undone_after["close"]) > 0 and int(_undone_after["fell"]) > 0 and int(_undone_after["swung"]) > 0, "numbered 100: Undo after a close, a fall and a swing were tried")
	print("QA queue marks, level 100: %d boxes, cascades %d, undo after %s" % [g.level.queue.size(), _cascades, str(_undone_after)])


func test_daily_marks_follow_every_moment() -> void:
	var g := QaSample.level(LevelData.DAILY, 20261205)
	await _walk(g, "daily 20261205")
	check(int(_undone_after["loss"]) > 0, "daily: an Undo after a loss was tried")
	print("QA queue marks, daily: %d boxes, cascades %d, undo after %s" % [g.level.queue.size(), _cascades, str(_undone_after)])


func test_relaxed_marks_follow_every_moment_in_each_band() -> void:
	for band: String in ["easy", "medium", "hard"]:
		var g := QaSample.level(LevelData.RELAXED, 1, band)
		await _walk(g, "relaxed %s" % band)
		print("QA queue marks, relaxed %s: %d boxes, cascades %d" % [band, g.level.queue.size(), _cascades])
		_sc.queue_free()
		await frames(2)


func test_the_extra_slot_clears_a_loss_without_touching_the_marks() -> void:
	for pair: Array in [["numbered 100", QaSample.level(LevelData.NUMBERED, 100)], ["daily 20261205", QaSample.level(LevelData.DAILY, 20261205)]]:
		var g: GeneratedLevel = pair[1]
		await _begin(g.level, "extra slot after a loss (%s)" % str(pair[0]))
		_lose_and_unwind(true)


# == The model over many levels and many games ==

## Random and solver games on the model alone, with Undo, Extra slot and Screwdriver, comparing the
## rest with the rule after every action.
func _sweep_game(level: LevelData, label: String, seed_value: int, sol: PackedInt32Array, stats: Dictionary) -> void:
	var st := PlayState.start(level)
	var tr := Track.new(level.queue)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var index := 0
	for step: int in 400:
		var acted := false
		var roll := rng.randf()
		if roll < 0.14 and st.can_undo():
			var m := st.undo()
			if m.ok:
				if tr.per_action[tr.per_action.size() - 1] > 0:
					stats["undo_after_close"] += 1
				tr.undid()
				acted = true
		elif roll < 0.18:
			st.use_extra_slot()
			acted = true
		elif roll < 0.24 and st.status() != PlayState.WON:
			var cands: Array[int] = []
			for s: int in level.screw_count():
				if st.is_on_board(s) and st.destination(s).x != PlayState.NONE:
					cands.append(s)
			if not cands.is_empty():
				var m2 := st.use_screwdriver(cands[rng.randi() % cands.size()])
				if m2.ok:
					tr.took(m2)
					acted = true
		if not acted:
			var pick := -1
			if not sol.is_empty() and rng.randf() < 0.85:
				while index < sol.size() and not st.is_on_board(sol[index]):
					index += 1
				if index < sol.size():
					pick = sol[index]
			if pick < 0:
				var free: Array[int] = []
				for s: int in level.screw_count():
					if st.is_on_board(s) and st.is_free(s) and st.destination(s).x != PlayState.NONE:
						free.append(s)
				if not free.is_empty():
					pick = free[rng.randi() % free.size()]
			var done := false
			if pick >= 0:
				var t := st.tap(pick)
				if t.ok:
					done = true
					tr.took(t)
					var n := 0
					for e: LogicEvent in t.events:
						if e.kind == LogicEvent.BOX_CLOSED:
							n += 1
					if n >= 2:
						stats["cascades"] += 1
					if n >= 1:
						stats["closes"] += n
			if not done:
				if st.can_undo():
					var u := st.undo()
					if u.ok:
						tr.undid()
						stats["undo_forced"] += 1
				else:
					break
		check_eq(st.queue_rest(), tr.rest(), "%s seed %d step %d: the model's rest" % [label, seed_value, step])
		check_eq(st.preview() + st.queue_rest(), level.queue.slice(tr.next()), "%s seed %d step %d: previews then rest are the queue to come" % [label, seed_value, step])
		check(st.queue_rest().size() <= maxi(0, level.queue.size() - OPEN - PREVIEW), "%s: the rest is never longer than at the start" % label)
		if st.status() == PlayState.LOST:
			stats["lost_steps"] += 1
		if st.status() == PlayState.WON:
			stats["wins"] += 1
			check(st.queue_rest().is_empty(), "%s: won, the rest is empty" % label)
			check(tr.rest().is_empty(), "%s: won, the expected rest is empty" % label)
			break


func test_the_model_matches_the_rule_over_many_levels_and_games() -> void:
	var levels: Array = []
	for n: int in range(1, 9):
		var t := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		levels.append(["tutorial %d" % n, t])
	for n: int in [9, 12, 20, 40, 100, 150]:
		levels.append(["numbered %d" % n, QaSample.level(LevelData.NUMBERED, n)])
	for d: int in QaSample.daily_dates():
		levels.append(["daily %d" % d, QaSample.level(LevelData.DAILY, d)])
	for band: String in ["easy", "medium", "hard"]:
		for n: int in [1, 2]:
			levels.append(["relaxed %s %d" % [band, n], QaSample.level(LevelData.RELAXED, n, band)])
	var stats := {"cascades": 0, "closes": 0, "wins": 0, "lost_steps": 0, "undo_after_close": 0, "undo_forced": 0}
	var games := 0
	for pair: Array in levels:
		var g: GeneratedLevel = pair[1]
		var sol := g.solve.solution if g.solve != null else PackedInt32Array()
		for seed_value: int in 4:
			_sweep_game(g.level, str(pair[0]), 1000 + seed_value, sol if seed_value < 2 else PackedInt32Array(), stats)
			games += 1
	print("QA queue marks, model sweep: %d levels, %d games, %s" % [levels.size(), games, str(stats)])
	check(int(stats["closes"]) > 100, "the sweep closed many boxes (%d)" % int(stats["closes"]))
	check(int(stats["wins"]) > 5, "the sweep won some games (%d)" % int(stats["wins"]))
	check(int(stats["undo_after_close"]) > 5, "the sweep undid closes (%d)" % int(stats["undo_after_close"]))
	check(int(stats["cascades"]) > 0, "the sweep saw a cascade (%d)" % int(stats["cascades"]))
	check(int(stats["lost_steps"]) > 0, "the sweep spent steps in LOST (%d)" % int(stats["lost_steps"]))


## Taps (screw ids) that lead to a cascade, found on a copy of the rules by trying the solver's
## order with a little noise; empty if none turns up in 60 tries.
func _find_cascade(level: LevelData, sol: PackedInt32Array) -> PackedInt32Array:
	for seed_value: int in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7000 + seed_value
		var st := PlayState.start(level)
		var taps := PackedInt32Array()
		var index := 0
		for step: int in 200:
			if st.status() != PlayState.PLAYING:
				break
			var pick := -1
			if rng.randf() < 0.7:
				while index < sol.size() and not st.is_on_board(sol[index]):
					index += 1
				if index < sol.size():
					pick = sol[index]
			if pick < 0 or not st.is_free(pick) or st.destination(pick).x == PlayState.NONE:
				var free: Array[int] = []
				for s: int in level.screw_count():
					if st.is_on_board(s) and st.is_free(s) and st.destination(s).x != PlayState.NONE:
						free.append(s)
				if free.is_empty():
					break
				pick = free[rng.randi() % free.size()]
			var r := st.tap(pick)
			if not r.ok:
				break
			taps.append(pick)
			var n := 0
			for e: LogicEvent in r.events:
				if e.kind == LogicEvent.BOX_CLOSED:
					n += 1
			if n >= 2:
				return taps
	return PackedInt32Array()


func test_a_cascade_in_the_scene_is_one_slide_and_an_undo_takes_it_back() -> void:
	var candidates: Array = [
		["numbered 100", QaSample.level(LevelData.NUMBERED, 100)],
		["daily 20261205", QaSample.level(LevelData.DAILY, 20261205)],
		["relaxed hard", QaSample.level(LevelData.RELAXED, 1, "hard")],
		["relaxed medium", QaSample.level(LevelData.RELAXED, 1, "medium")],
		["relaxed easy", QaSample.level(LevelData.RELAXED, 1, "easy")],
		["numbered 150", QaSample.level(LevelData.NUMBERED, 150)],
		["numbered 40", QaSample.level(LevelData.NUMBERED, 40)],
	]
	var played := 0
	for pair: Array in candidates:
		var g: GeneratedLevel = pair[1]
		var taps := _find_cascade(g.level, g.solve.solution)
		if taps.is_empty():
			continue
		await _begin(g.level, "cascade (%s)" % str(pair[0]))
		for i: int in taps.size() - 1:
			_tap(taps[i])
		var rest_before := _hud.get_queue_rest().size()
		_tap(taps[taps.size() - 1], false)
		check(_closes >= 2, "cascade (%s): the last tap closed %d boxes" % [str(pair[0]), _closes])
		var start := _hud.get_queue_slide()
		print("QA queue marks, cascade case %s: %d taps, %d boxes closed, %d marks before, slide %.1f" % [str(pair[0]), taps.size(), _closes, rest_before, start])
		if rest_before > 0:
			var places := mini(_closes, rest_before)
			check_between(start, PITCH * places - EPS, PITCH * places + EPS, "cascade (%s): the cascade is one slide of %d places (%d boxes, %d marks before)" % [str(pair[0]), places, _closes, rest_before])
		for k: int in 80:
			var before := _hud.get_queue_slide()
			_sc.debug_step(0.025)
			check(_hud.get_queue_slide() <= before + EPS, "cascade (%s): the slide only goes left (step %d)" % [str(pair[0]), k])
		_moment("after the cascade", true)
		_undo("after a cascade")
		_tap(taps[taps.size() - 1])
		if rest_before > 0:
			played += 1
		if played >= 2:
			break
	print("QA queue marks: cascades replayed in the scene with marks still to slide: %d" % played)
	check(played > 0, "a cascade with marks left turned up in one of the sampled levels")


# == Other screens ==

func test_the_marks_keep_their_rule_on_small_tall_wide_and_folded_screens() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 100)
	var sol := g.solve.solution
	var at := _first_close(sol, g.level)
	for size: Vector2 in [Vector2(320.0, 568.0), Vector2(360.0, 800.0), Vector2(412.0, 915.0), Vector2(600.0, 960.0), Vector2(840.0, 720.0)]:
		_size = size
		await _begin(g.level, "screen %dx%d" % [int(size.x), int(size.y)])
		check_eq(_hud.queue_marks_drawn(), mini(g.level.queue.size() - OPEN - PREVIEW, MAX_MARKS), "%s: 7 marks or the most that fit" % _label)
		for k: int in _hud.queue_marks_drawn():
			var r := _hud.queue_mark_rect(k)
			check(Rect2(Vector2.ZERO, size).encloses(r), "%s: mark %d %s is on the screen" % [_label, k, str(r)])
		for i: int in at + 1:
			_tap(sol[i])
		_sc.queue_free()
		await frames(2)
	_size = Vector2(360.0, 640.0)


# == The edges ==

## The index in the solution of the first tap that closes a box, found on a copy of the rules.
func _first_close(sol: PackedInt32Array, level: LevelData) -> int:
	var st := PlayState.start(level)
	for i: int in sol.size():
		var r := st.tap(sol[i])
		for e: LogicEvent in r.events:
			if e.kind == LogicEvent.BOX_CLOSED:
				return i
	return -1


## Steps the scene in small bits until the marks are part of the way through the slide; returns
## whether that happened.
func _step_to_mid_slide() -> bool:
	for i: int in 200:
		var s := _hud.get_queue_slide()
		if s > EPS and s < PITCH - EPS:
			return true
		_sc.debug_step(0.01)
	return false


func test_undo_in_the_middle_of_the_slide() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 100)
	var sol := g.solve.solution
	var at := _first_close(sol, g.level)
	check(at >= 0, "level 100 has a box that closes")
	await _begin(g.level, "undo mid slide")
	# 1. Undo right after the close, before the slide starts.
	for i: int in at:
		_tap(sol[i])
	_tap(sol[at], false)
	check_between(_hud.get_queue_slide(), PITCH - EPS, PITCH + EPS, "undo mid slide: the close starts the marks 16 right")
	_undo("before the slide began", false)
	check_between(_hud.get_queue_slide(), -EPS, EPS, "undo mid slide: an Undo before the slide puts the marks at rest at once")
	_sc.debug_step(2.0)
	_moment("1 s after that Undo", true)
	# 2. Undo while the slide is under way.
	_tap(sol[at], false)
	var mid := _step_to_mid_slide()
	check(mid, "undo mid slide: the slide gets part way (it is 300 ms, not instant)")
	_moment("in the middle of the slide", false)
	_undo("in the middle of the slide", false)
	check_between(_hud.get_queue_slide(), -EPS, EPS, "undo mid slide: an Undo in the middle puts the marks at rest at once")
	for i: int in 30:
		_sc.debug_step(0.05)
		check_between(_hud.get_queue_slide(), -EPS, EPS, "undo mid slide: the old slide does not come back (step %d)" % i)
	_moment("after the Undo in the middle", true)
	# 3. The same box closes again and the play goes on to the end.
	_tap(sol[at])
	_play(sol)
	_moment("play on after the Undo in the middle", true)
	# 4. Undo in the middle of a slide, then Undo again to the start.
	_retry("retry")
	for i: int in at:
		_tap(sol[i])
	_tap(sol[at], false)
	check(_step_to_mid_slide(), "undo mid slide: the slide is under way before the run of Undos")
	while _mirror.can_undo():
		_undo("a run of Undos from the middle of a slide", false)
	_sc.debug_step(2.0)
	_moment("all undone from the middle of a slide", true)


func test_pause_in_the_middle_of_the_slide_then_resume() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 100)
	var sol := g.solve.solution
	var at := _first_close(sol, g.level)
	await _begin(g.level, "pause in slide")
	for i: int in at:
		_tap(sol[i])
	_tap(sol[at], false)
	check(_step_to_mid_slide(), "pause in slide: the slide is under way")
	var frozen := _hud.get_queue_slide()
	_sc.pause()
	_sc.debug_step(1.0)
	check_between(_hud.get_queue_slide(), frozen - EPS, frozen + EPS, "pause in slide: the marks wait while paused")
	check_eq(_sc.debug_snapshot()["queue_rest"], _tr.rest(), "pause in slide: and they still show the rest")
	_sc.resume()
	_sc.debug_step(2.0)
	_moment("after resume", true)


func test_a_tap_during_the_slide() -> void:
	var g := QaSample.level(LevelData.NUMBERED, 100)
	var sol := g.solve.solution
	var at := _first_close(sol, g.level)
	await _begin(g.level, "tap in slide")
	for i: int in at:
		_tap(sol[i])
	_tap(sol[at], false)
	check(_step_to_mid_slide(), "tap in slide: the slide is under way")
	# a. A tap on the marks does nothing: no toast, no note, no change to the rules or the slide.
	var state_before := var_to_str(_sc.get_state().snapshot())
	var slide_before := _hud.get_queue_slide()
	var rect := _hud.queue_mark_rect(0)
	check(rect.size.x > 0.0, "tap in slide: there is a first mark to tap")
	_sc.tap_at(rect.get_center())
	_sc.tap_at(_hud.queue_mark_rect(_hud.queue_marks_drawn() - 1).get_center())
	check_eq(var_to_str(_sc.get_state().snapshot()), state_before, "tap in slide: a tap on the marks changes no rule")
	check_eq(str(_sc.debug_snapshot()["toast"]), "", "tap in slide: a tap on the marks says nothing")
	check_between(_hud.get_queue_slide(), slide_before - EPS, slide_before + EPS, "tap in slide: a tap on the marks does not move the slide")
	# b. A tap on a screw that closes nothing: the slide goes on, never jumping up.
	var last := _hud.get_queue_slide()
	var i := at + 1
	while i < sol.size() and not _mirror.is_on_board(sol[i]):
		i += 1
	if i < sol.size():
		var marks_left := _hud.get_queue_rest().size()
		_tap(sol[i], false)
		if _closes == 0:
			check(_hud.get_queue_slide() <= last + EPS, "tap in slide: a tap that closes nothing does not push the marks back right")
		else:
			var places := mini(_closes, marks_left)
			check_between(_hud.get_queue_slide(), last + PITCH * places - EPS, last + PITCH * places + EPS, "tap in slide: a tap that closes %d box(es) adds %d places to the slide in progress" % [_closes, places])
	for k: int in 40:
		var before := _hud.get_queue_slide()
		_sc.debug_step(0.025)
		check(_hud.get_queue_slide() <= before + EPS, "tap in slide: the slide only ever goes left (step %d)" % k)
		check(_hud.get_queue_slide() >= -EPS, "tap in slide: no bounce past rest (step %d)" % k)
	_moment("after a tap in the slide", true)
	# c. The slide: 300 ms, measured on a fresh close.
	_retry("retry before timing")
	for j: int in at:
		_tap(sol[j])
	_tap(sol[at], false)
	var t := 0.0
	var t_drop := -1.0
	var t_zero := -1.0
	var previous := _hud.get_queue_slide()
	for k: int in 200:
		_sc.debug_step(0.01)
		t += 0.01
		var now := _hud.get_queue_slide()
		if t_drop < 0.0 and now < previous - 0.001:
			t_drop = t
		if t_zero < 0.0 and now <= EPS:
			t_zero = t
			break
		previous = now
	check(t_drop >= 0.0 and t_zero >= 0.0, "tap in slide: the slide began (%f) and ended (%f)" % [t_drop, t_zero])
	if t_drop >= 0.0 and t_zero >= 0.0:
		check_between(t_zero - t_drop, 0.26, 0.34, "tap in slide: the slide takes about 300 ms (took %f s)" % (t_zero - t_drop))
	print("QA queue marks: the slide began %.2f s after the tap and took %.2f s" % [t_drop, t_zero - t_drop])


## A pair of taps in a row that each close a box, in some level's solution: the level, the index.
func _two_in_a_row(level: LevelData, sol: PackedInt32Array) -> int:
	var st := PlayState.start(level)
	var last_closed := false
	for i: int in sol.size():
		var r := st.tap(sol[i])
		var closed := false
		for e: LogicEvent in r.events:
			if e.kind == LogicEvent.BOX_CLOSED:
				closed = true
		if closed and last_closed:
			return i - 1
		last_closed = closed
	return -1


func test_a_close_during_the_slide_adds_to_it() -> void:
	var candidates: Array = [
		["numbered 100", QaSample.level(LevelData.NUMBERED, 100)],
		["daily 20261205", QaSample.level(LevelData.DAILY, 20261205)],
		["relaxed easy", QaSample.level(LevelData.RELAXED, 1, "easy")],
		["relaxed medium", QaSample.level(LevelData.RELAXED, 1, "medium")],
		["relaxed hard", QaSample.level(LevelData.RELAXED, 1, "hard")],
		["numbered 150", QaSample.level(LevelData.NUMBERED, 150)],
		["numbered 40", QaSample.level(LevelData.NUMBERED, 40)],
	]
	var found := false
	for pair: Array in candidates:
		var g: GeneratedLevel = pair[1]
		var at := _two_in_a_row(g.level, g.solve.solution)
		if at < 0:
			continue
		found = true
		var sol := g.solve.solution
		await _begin(g.level, "close in slide (%s)" % str(pair[0]))
		for i: int in at:
			_tap(sol[i])
		_tap(sol[at], false)
		var mid := _step_to_mid_slide()
		check(mid, "close in slide (%s): the first slide is under way" % str(pair[0]))
		var now := _hud.get_queue_slide()
		var marks_left := _hud.get_queue_rest().size()
		_tap(sol[at + 1], false)
		check(_closes >= 1, "close in slide (%s): the second tap closed a box" % str(pair[0]))
		var after := _hud.get_queue_slide()
		var places := mini(_closes, marks_left)
		check_between(after, now + PITCH * places - EPS, now + PITCH * places + EPS, "close in slide: the second close adds %d to the slide in progress (%f then %f, %d marks left)" % [int(PITCH) * places, now, after, marks_left])
		for k: int in 60:
			var before := _hud.get_queue_slide()
			_sc.debug_step(0.025)
			check(_hud.get_queue_slide() <= before + EPS and _hud.get_queue_slide() >= -EPS, "close in slide: only left, never past rest (step %d)" % k)
		_moment("after two closes in a row", true)
		break
	check(found, "two closes in a row turned up in the solution of one of the sampled levels")


func test_a_new_level_in_the_same_scene_after_a_win_never_shows_the_old_colors() -> void:
	var big := QaSample.level(LevelData.NUMBERED, 100)
	var tutorial := QaSample.level(LevelData.NUMBERED, 7)
	var daily := QaSample.level(LevelData.DAILY, 20261205)
	var relaxed := QaSample.level(LevelData.RELAXED, 1, "hard")
	await _begin(big.level, "win then new level")
	_play(big.solve.solution)
	var guard := 0
	while _mirror.status() == PlayState.PLAYING and guard < 5:
		guard += 1
		_play(big.solve.solution)
	check_eq(_mirror.status(), PlayState.WON, "win then new level: level 100 is won")
	check_eq(_hud.queue_marks_drawn(), 0, "win then new level: nothing left at the win")
	# 1. A tutorial level next, in the same scene: no mark, none of 100's colors.
	_sc.play(tutorial.level, false)
	_restart_tracking(tutorial.level)
	_label = "tutorial after a win"
	_moment("right after play()", false)
	_settle("tutorial after a win")
	check_eq(_hud.queue_marks_drawn(), 0, "tutorial after a win: no mark")
	# 2. Level 100 again, from the tutorial, the same scene: the full rest.
	_sc.play(big.level, false)
	_restart_tracking(big.level)
	_label = "level 100 after a tutorial"
	_moment("right after play()", false)
	_settle("level 100 after a tutorial")
	# 3. In the middle of a slide, a new level (the Daily): the slide of 100 must not carry over.
	var at := _first_close(big.solve.solution, big.level)
	for i: int in at:
		_tap(big.solve.solution[i])
	_tap(big.solve.solution[at], false)
	check(_step_to_mid_slide(), "new level in a slide: a slide is under way")
	_sc.play(daily.level, false)
	_restart_tracking(daily.level)
	_label = "daily in the middle of 100's slide"
	_moment("right after play()", false)
	check_between(_hud.get_queue_slide(), -EPS, EPS, "new level in a slide: the new level's marks start at rest")
	for k: int in 30:
		_sc.debug_step(0.05)
		check_between(_hud.get_queue_slide(), -EPS, EPS, "new level in a slide: the old slide does not move the new marks (step %d)" % k)
	_moment("1.5 s after play()", true)
	# 4. Retry in the middle of a slide.
	var dsol := daily.solve.solution
	var dat := _first_close(dsol, daily.level)
	check(dat >= 0, "retry in a slide: the Daily has a box that closes")
	if dat >= 0:
		for i: int in dat:
			_tap(dsol[i])
		_tap(dsol[dat], false)
		check(_step_to_mid_slide(), "retry in a slide: the slide is under way")
		_retry("retry in the middle of a slide")
		for k: int in 30:
			_sc.debug_step(0.05)
			check_between(_hud.get_queue_slide(), -EPS, EPS, "retry in a slide: the slide does not come back (step %d)" % k)
	# 5. A Relaxed level, then the numbered level again after it.
	_sc.play(relaxed.level, false)
	_restart_tracking(relaxed.level)
	_label = "relaxed after a daily"
	_moment("right after play()", false)
	_settle("relaxed after a daily")


# == Through the app flow: a win, then another level in the same scene ==

func test_through_the_app_a_win_then_another_level_shows_that_level_only() -> void:
	start_real_at(99)
	await level_on()
	flow.play_number(100)
	var ready := await until(func() -> bool: return flow.state == AppFlow.State.LEVEL and scene() != null and scene().get_level() != null and scene().get_level().number == 100, 40000)
	check(ready, "flow: level 100 is on the screen")
	if not ready:
		return
	_sc = scene()
	_sc.set_instant(true)
	_instant = true
	await frames(3)
	_hud = nodes_of(_sc, "LevelHud")[0] as LevelHud
	var level := _sc.get_level()
	_label = "flow level 100"
	_restart_tracking(level)
	_moment("start", true)
	var sol := solution()
	for s: int in sol:
		if _mirror.status() != PlayState.PLAYING:
			break
		if _mirror.is_on_board(s):
			_tap(s)
	check_eq(_mirror.status(), PlayState.WON, "flow: level 100 is won by the solver's taps")
	check_eq(_hud.queue_marks_drawn(), 0, "flow: no mark left at the win")
	# The next thing the player does: a tutorial level, then level 100 again (a replay).
	flow.play_number(7)
	var seven := await until(func() -> bool: return flow.state == AppFlow.State.LEVEL and scene() != null and scene().get_level() != null and scene().get_level().number == 7, 20000)
	check(seven, "flow: level 7 is on the screen")
	if seven:
		_sc = scene()
		_sc.set_instant(true)
		await frames(3)
		_hud = nodes_of(_sc, "LevelHud")[0] as LevelHud
		_label = "flow level 7 after 100"
		_restart_tracking(_sc.get_level())
		_moment("start", true)
		check_eq(_hud.queue_marks_drawn(), 0, "flow: level 7 after 100 shows no mark")
		check_eq(_hud.get_queue_rest().size(), 0, "flow: and the HUD holds none of level 100's colors")
	flow.play_number(100)
	var again := await until(func() -> bool: return flow.state == AppFlow.State.LEVEL and scene() != null and scene().get_level() != null and scene().get_level().number == 100, 20000)
	check(again, "flow: level 100 again")
	if again:
		_sc = scene()
		_sc.set_instant(true)
		await frames(3)
		_hud = nodes_of(_sc, "LevelHud")[0] as LevelHud
		_label = "flow level 100 again"
		_restart_tracking(_sc.get_level())
		_moment("start", true)
		_sc.retry()
		_restart_tracking(_sc.get_level())
		_moment("Retry from the screen", true)
