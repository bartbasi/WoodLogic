# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The queue marks (docs/UX.md 3.2.2 "Queue marks", GDD R4): one small mark in its color for every
## box after the two previewed ones, under the previews. Where they go in every arrangement, that
## nothing that was in the boxes row has moved, that they always equal the model's queue_rest(),
## and how they slide when boxes close.

const Kit := preload("res://tests/level/kit.gd")

## UX 3.2.2: the marks are 13 x 7, 16 apart, and the row is 64 tall.
const ROW_H := 64.0


func _layout(width: float, height: float, dpu: float, top: float = 24.0, bottom: float = 16.0) -> LevelLayout:
	return LevelLayout.compute(Rect2(0.0, top, width, height - top - bottom), dpu)


## The boxes row as a rectangle: the open boxes' left edge, the row's top, and its width.
func _row(l: LevelLayout) -> Rect2:
	var bs := l.box_scale
	return Rect2(l.open_pos[0].x, l.open_pos[0].y - 6.0 * bs, LevelLayout.row_width(2, 2) * bs, ROW_H * bs)


## The stored level with the longest queue among tiers 9 and 10.
func _long_level() -> GeneratedLevel:
	var best: GeneratedLevel = null
	for tier: int in [9, 10]:
		for g: GeneratedLevel in LevelCatalog.fallback[tier - 1]:
			if best == null or g.level.queue.size() > best.level.queue.size():
				best = g
	return best


# == layout ==

func test_the_stacked_row_keeps_every_number_it_had_on_the_base_phone() -> void:
	var l := _layout(360.0, 640.0, 1.0)
	check_eq(l.top_bar, Rect2(0.0, 24.0, 360.0, 44.0), "top bar")
	check_eq(l.boxes_bar, Rect2(0.0, 72.0, 360.0, 64.0), "boxes row")
	check_eq(l.tray_bar, Rect2(0.0, 140.0, 360.0, 52.0), "tray")
	check_eq(l.panel, Rect2(8.0, 200.0, 344.0, 360.0), "board panel")
	check_eq(l.helper_bar, Rect2(0.0, 568.0, 360.0, 56.0), "helper bar")
	check_eq(l.open_pos[0], Vector2(12.0, 78.0), "first open box")
	check_eq(l.open_pos[1], Vector2(112.0, 78.0), "second open box")
	check_eq(l.preview_pos[0], Vector2(216.0, 82.0), "first preview")
	check_eq(l.preview_pos[1], Vector2(286.0, 82.0), "second preview")
	check_eq(l.tray_center, Vector2(180.0, 166.0), "tray center")
	check_eq(l.mark_rect(0), Rect2(216.0, 128.0, 13.0, 7.0), "the first mark: the first preview's top left plus (0, 46)")
	check_eq(l.mark_rect(3), Rect2(264.0, 128.0, 13.0, 7.0), "the fourth mark, 16 on each")


func test_the_stacked_row_keeps_every_number_it_had_on_a_tall_phone() -> void:
	var l := _layout(360.0, 800.0, 1.0)
	check_between(l.f, 1.167, 1.167, "furniture scale")
	check_between(l.box_scale, 1.0, 1.0, "the row is full, so boxes stay at 1")
	check_between(l.boxes_bar.position.y, 80.01, 80.02, "boxes row top")
	check_between(l.boxes_bar.size.y, 74.68, 74.70, "boxes row height")
	check_between(l.open_pos[0].x, 12.0, 12.0, "first open box x")
	check_between(l.open_pos[0].y, 91.35, 91.37, "first open box y")
	check_between(l.preview_pos[0].x, 216.0, 216.0, "first preview x")
	check_between(l.preview_pos[0].y, 95.35, 95.37, "first preview y")
	check_between(l.preview_pos[1].x, 286.0, 286.0, "second preview x")
	var tray_top := 80.016 + (64.0 + 4.0) * 1.167
	check_between(l.tray_bar.position.y, tray_top - 0.01, tray_top + 0.01, "tray top")
	var panel_top := 80.016 + (64.0 + 4.0 + 52.0 + 8.0) * 1.167
	check_between(l.panel.position.y, panel_top - 0.01, panel_top + 0.01, "board panel top")
	check_between(l.mark_rect(0).position.y, 141.35, 141.37, "the marks keep their place under the previews: 46 below")
	check_eq(l.mark_rect(0).size, Vector2(13.0, 7.0), "13 by 7")


func test_eight_marks_end_inside_the_row_under_the_previews_on_every_stacked_screen() -> void:
	for size: Vector3 in [Vector3(360, 640, 1.0), Vector3(360, 800, 1.0), Vector3(412, 915, 1.0), Vector3(320, 568, 1.0), Vector3(400, 640, 2.14), Vector3(480, 640, 1.6)]:
		var l := _layout(size.x, size.y, size.z)
		var what := "%dx%d" % [size.x, size.y]
		if l.split:
			continue
		var row := _row(l)
		var bs := l.box_scale
		var first := l.preview_pos[0]
		var right_edge := l.preview_pos[1].x + LevelLayout.PREVIEW_W * bs
		for k: int in LevelLayout.MARK_MAX:
			var r := l.mark_rect(k)
			check(row.encloses(r), "%s: mark %d %s is inside the row %s" % [what, k, str(r), str(row)])
			check_between(r.position.y - (first.y + LevelLayout.PREVIEW_H * bs), 2.0 * bs - 0.001, 2.0 * bs + 0.001, "%s: mark %d is 2 units under the previews" % [what, k])
			check(r.end.x <= right_edge + 0.001, "%s: mark %d does not pass the second preview's right edge" % [what, k])
			check_between(r.size.x, 13.0 * bs - 0.001, 13.0 * bs + 0.001, "%s: mark %d is 13 wide" % [what, k])
			# UX says "never smaller than 9 x 5" for box scale 0.7, where 7 x 0.7 is 4.9.
			check(r.size.x >= 9.0 - 0.001 and r.size.y >= 4.9 - 0.001, "%s: mark %d is at least 9 by 4.9" % [what, k])
			if k > 0:
				check_between(r.position.x - l.mark_rect(k - 1).end.x, 3.0 * bs - 0.001, 3.0 * bs + 0.001, "%s: a gap of 3 before mark %d" % [what, k])
		check(row.end.y - l.mark_rect(0).end.y >= 0.99 * bs, "%s: at least 1 unit left under the marks" % what)
		check(l.mark_rect(0).end.y <= l.tray_bar.position.y, "%s: the marks end above the tray" % what)


func test_the_split_rail_gives_the_previews_a_row_of_58_and_moves_nothing_else() -> void:
	var l := _layout(840.0, 720.0, 1.25)
	check(l.split, "an unfolded foldable is split")
	var f := l.f
	var body_y := l.rail.position.y
	var body_h := l.rail.size.y
	# The rail as it was: previews' row 52 f. The previews now sit 2 f higher and the tray 2 f lower.
	var gap_old := (body_h - (64.0 + 44.0 + 8.0 + 52.0 + 56.0) * f) / 3.0
	var prev_old := body_y + 64.0 * f + gap_old
	var tray_old := prev_old + 52.0 * f + gap_old
	var helper_old := tray_old + 52.0 * f + gap_old
	check_between(l.boxes_bar.position.y, body_y - 0.001, body_y + 0.001, "the open boxes stay at the top of the rail")
	check_between(l.open_pos[0].y, body_y + 6.0 * f - 0.001, body_y + 6.0 * f + 0.001, "the open boxes do not move")
	check_between(l.preview_pos[0].y, prev_old + 4.0 * f - 2.0 * f - 0.001, prev_old + 4.0 * f - 2.0 * f + 0.001, "the previews moved up 2 f")
	check_between(l.tray_bar.position.y, tray_old + 2.0 * f - 0.001, tray_old + 2.0 * f + 0.001, "the tray moved down 2 f")
	check_between(l.helper_bar.position.y, helper_old - 0.001, helper_old + 0.001, "the helper bar did not move")
	check_between(l.tray_center.y, tray_old + 2.0 * f + 26.0 * f - 0.001, tray_old + 2.0 * f + 26.0 * f + 0.001, "the tray's center moved with it")
	var prev_row_end := l.preview_pos[0].y - 4.0 * f + 58.0 * f
	check_between(l.tray_bar.position.y - prev_row_end, gap_old - 2.0 * f - 0.001, gap_old - 2.0 * f + 0.001, "the free space is shared evenly: the gap above the tray shrank by 2 f")
	var right_edge := l.preview_pos[1].x + 62.0 * f
	for k: int in LevelLayout.MARK_MAX:
		var r := l.mark_rect(k)
		check(l.rail.encloses(r), "mark %d is inside the rail" % k)
		check(r.position.y >= l.preview_pos[0].y + 44.0 * f + 2.0 * f - 0.001, "mark %d is 2 f under the previews" % k)
		check(r.end.y <= prev_row_end + 0.001, "mark %d ends inside the previews' row" % k)
		check(r.end.x <= right_edge + 0.001, "mark %d does not pass the second preview" % k)
		check(not r.intersects(Rect2(l.preview_pos[0], Vector2(62.0, 44.0) * f)), "mark %d does not touch the first preview" % k)
		check(not r.intersects(Rect2(l.preview_pos[1], Vector2(62.0, 44.0) * f)), "mark %d does not touch the second preview" % k)
		check(not r.intersects(l.tray_bar), "mark %d does not touch the tray" % k)
		check(not r.intersects(l.boxes_bar), "mark %d does not touch the open boxes" % k)
	check_between(l.mark_rect(0).position.x, l.preview_pos[0].x, l.preview_pos[0].x, "the line is left aligned with the first preview")
	# The smallest split the rule allows still leaves room.
	var small := _layout(840.0, 464.0, 1.25)
	if small.split:
		check(small.tray_bar.position.y >= small.preview_pos[0].y - 4.0 * small.f + 58.0 * small.f - 0.001, "the smallest split: the tray is under the previews' row")
		check(small.helper_bar.position.y >= small.tray_bar.end.y - 0.001, "and the helper bar under the tray")


func test_the_marks_are_outlined_in_the_ink_that_contrasts_with_the_wood_behind_the_row() -> void:
	var edge := LevelHud.rest_edge_color()
	check(edge == Palette.INK_DARK or edge == Palette.INK_LIGHT, "black or white, the symbol ink")
	check(Palette.contrast(edge, Tokens.PEGBOARD) >= 3.0, "at least 3 to 1 against the pegboard")
	check(Palette.contrast(edge, Tokens.PEGBOARD_HOLE) >= 3.0, "and against its holes")


# == the marks follow the model ==

func _check_marks(scene: LevelScene, what: String) -> void:
	var rest := scene.get_state().queue_rest()
	var snap := scene.debug_snapshot()
	check_eq(snap["queue_rest"], rest, "%s: the marks equal queue_rest()" % what)
	check((snap["queue_rest"] as PackedInt32Array).size() <= LevelLayout.MARK_MAX, "%s: at most 8" % what)
	var hud: LevelHud = scene.get("_hud")
	check_eq(hud.queue_marks_drawn(), rest.size(), "%s: one mark is drawn for each" % what)


func test_the_marks_equal_queue_rest_after_every_tap_of_a_solved_long_level_with_an_undo_and_a_retry() -> void:
	var g := _long_level()
	check(g != null and g.solve.solved, "a stored tier 9 or 10 level with a solution")
	if g == null:
		return
	var level := g.level
	var taps := g.solve.solution
	var scene := Kit.make_scene(self, level, true)
	var first_rest := scene.get_state().queue_rest()
	check(first_rest.size() >= 4, "the level has a long queue: %d marks at the start" % first_rest.size())
	check(first_rest.size() <= 8, "and never more than 8")
	_check_marks(scene, "at the start")
	var closes := 0
	var undone := false
	for i: int in taps.size():
		var before := scene.get_state().queue_rest().size()
		scene.tap_screw(taps[i])
		_check_marks(scene, "after tap %d" % i)
		check_eq(Kit.mismatches(scene).size(), 0, "after tap %d the picture agrees" % i)
		var after := scene.get_state().queue_rest().size()
		if after < before:
			closes += 1
			if not undone and after > 0 and scene.get_state().status() == PlayState.PLAYING:
				# Undo the tap that closed a box: the box and its mark come back.
				var shrunk := scene.get_state().queue_rest()
				check(scene.debug_undo().ok, "undo of tap %d works" % i)
				check_eq(scene.get_state().queue_rest().size(), before, "undo gave the box back to the rest")
				_check_marks(scene, "after the undo of tap %d" % i)
				check_eq((scene.debug_snapshot()["queue_rest"] as PackedInt32Array).size(), before, "the mark is back")
				scene.tap_screw(taps[i])
				check_eq(scene.get_state().queue_rest(), shrunk, "tapping again closes it again")
				_check_marks(scene, "after the same tap again")
				undone = true
	check(closes >= 3, "the game closed %d boxes with marks left" % closes)
	check(undone, "one undo of a closing tap was tried")
	check_eq(scene.get_state().status(), PlayState.WON, "the solution wins")
	_check_marks(scene, "at the end")
	scene.retry()
	_check_marks(scene, "after Retry")
	check_eq(scene.debug_snapshot()["queue_rest"], first_rest, "Retry shows the first marks again")


func test_a_new_level_in_the_same_scene_never_shows_the_last_levels_marks() -> void:
	var g := _long_level()
	var scene := Kit.make_scene(self, g.level, false)
	var hud: LevelHud = scene.get("_hud")
	check(hud.queue_marks_drawn() >= 4, "the long level has marks")
	var other := Kit.numbered(7)
	scene.play(other.level, false)
	check_eq(hud.queue_marks_drawn(), 0, "tutorial 7 has none, in the same call that started it")
	check_eq(hud.get_queue_rest(), PackedInt32Array(), "and none of the last level's colors are kept")
	check_eq(hud.get_queue_slide(), 0.0, "at rest")
	scene.play(g.level, false)
	_check_marks(scene, "the long level again")
	check_eq(hud.get_queue_slide(), 0.0, "set at once, with no slide")


func test_tutorial_7_and_every_stored_level_stay_within_eight_marks() -> void:
	var seven := Kit.make_scene(self, Kit.numbered(7).level, true)
	check_eq(seven.get_state().queue_rest().size(), 0, "tutorial 7: a queue of 4 leaves no rest")
	_check_marks(seven, "tutorial 7")
	var hud: LevelHud = seven.get("_hud")
	check_eq(hud.queue_marks_drawn(), 0, "tutorial 7 draws no mark")
	var most := 0
	for tier: int in 10:
		for g: GeneratedLevel in LevelCatalog.fallback[tier]:
			most = maxi(most, PlayState.start(g.level).queue_rest().size())
	check(most <= LevelLayout.MARK_MAX, "no stored level has more than 8 marks (most: %d)" % most)
	hud.set_queue_rest(PackedInt32Array([0, 1, 2, 3, 4, 5, 6, 7, 8, 0]))
	check_eq(hud.queue_marks_drawn(), 8, "even if more were given, only the first 8 are drawn")


func test_a_touch_on_the_marks_does_nothing() -> void:
	var scene := Kit.make_scene(self, _long_level().level, true)
	var hud: LevelHud = scene.get("_hud")
	for k: int in hud.queue_marks_drawn():
		check_eq(hud.hit(hud.queue_mark_rect(k).get_center()), "", "mark %d is not a control" % k)


func test_the_slide_runs_300_ms_to_rest_and_the_marks_end_at_their_rest_places() -> void:
	var g := _long_level()
	var scene := Kit.make_scene(self, g.level, false)
	var hud: LevelHud = scene.get("_hud")
	var layout := scene.get_layout()
	var slid := 0
	var peak := 0.0
	for i: int in g.solve.solution.size():
		var before := scene.get_state().queue_rest().size()
		scene.tap_screw(g.solve.solution[i])
		var after := scene.get_state().queue_rest().size()
		_check_marks(scene, "tap %d" % i)
		if after < before:
			slid += 1
			var slide := hud.get_queue_slide()
			peak = maxf(peak, slide)
			check_between(slide, 16.0 * (before - after) - 0.001, 16.0 * (before - after) + 0.001, "tap %d: the marks start the slide at 16 per box closed" % i)
			if after > 0:
				check_between(hud.queue_mark_rect(0).position.x - layout.mark_rect(0).position.x, slide * layout.box_scale - 0.001, slide * layout.box_scale + 0.001, "tap %d: the first mark is that far right of rest" % i)
		var last := hud.get_queue_slide()
		for step: int in 40:
			scene.debug_step(0.05)
			var now := hud.get_queue_slide()
			check(now <= last + 0.0001, "tap %d: the slide only goes one way" % i)
			last = now
	scene.debug_step(3.0)
	check(slid >= 3, "%d closes slid the marks" % slid)
	check(peak >= 16.0, "the slide began at 16 units or more")
	check_eq(hud.get_queue_slide(), 0.0, "the slide ended at offset 0")
	for k: int in hud.queue_marks_drawn():
		check_eq(hud.queue_mark_rect(k), layout.mark_rect(k), "mark %d is at its rest place" % k)
	check_eq(Kit.mismatches(scene).size(), 0, "and the whole picture agrees")


func test_two_closes_in_a_row_make_one_slide_of_both() -> void:
	var g := _long_level()
	var scene := Kit.make_scene(self, g.level, false)
	var hud: LevelHud = scene.get("_hud")
	var rest := scene.get_state().queue_rest().size()
	var closes := 0
	var i := 0
	# Tap with no time between taps until two boxes have closed, then look at the slide.
	while closes < 2 and i < g.solve.solution.size():
		var before := scene.get_state().queue_rest().size()
		scene.tap_screw(g.solve.solution[i])
		i += 1
		if scene.get_state().queue_rest().size() < before:
			closes += 1
			var gone := rest - scene.get_state().queue_rest().size()
			check_between(hud.get_queue_slide(), 16.0 * gone - 0.001, 16.0 * gone + 0.001, "after %d closes with no time between, the slide is 16 x %d" % [closes, gone])
	check_eq(closes, 2, "two boxes closed")
	check(scene.get_state().queue_rest().size() <= rest - 2, "the rest lost two")
	scene.debug_step(3.0)
	check_eq(hud.get_queue_slide(), 0.0, "one slide, and it ends at rest")


func test_undo_and_retry_set_the_marks_at_once_even_in_the_middle_of_a_slide() -> void:
	var g := _long_level()
	var scene := Kit.make_scene(self, g.level, false)
	var hud: LevelHud = scene.get("_hud")
	var i := 0
	while i < g.solve.solution.size():
		var before := scene.get_state().queue_rest().size()
		scene.tap_screw(g.solve.solution[i])
		i += 1
		if scene.get_state().queue_rest().size() < before:
			break
	check(hud.get_queue_slide() > 0.0, "a slide is running")
	var r := scene.debug_undo()
	check(r.ok, "the undo works")
	check_eq(hud.get_queue_slide(), 0.0, "the slide ended at once")
	_check_marks(scene, "after the undo")
	scene.debug_step(1.0)
	check_eq(hud.get_queue_slide(), 0.0, "and it does not start again")
	i = 0
	while i < g.solve.solution.size():
		var before := scene.get_state().queue_rest().size()
		scene.tap_screw(g.solve.solution[i])
		i += 1
		if scene.get_state().queue_rest().size() < before:
			break
	check(hud.get_queue_slide() > 0.0, "a slide is running again")
	scene.retry()
	check_eq(hud.get_queue_slide(), 0.0, "Retry set the marks at once")
	_check_marks(scene, "after Retry")
	scene.debug_step(1.0)
	check_eq(hud.get_queue_slide(), 0.0, "and nothing slides later")


func test_random_games_with_extra_slot_and_undo_keep_the_marks_equal_to_the_model() -> void:
	var g := _long_level()
	for seed_value: int in 3:
		var game := Kit.random_game(g.level, 900 + seed_value)
		var scene := Kit.make_scene(self, g.level, seed_value != 1)
		scene.set_helpers({"undo": 9, "extra_slot": 9, "screwdriver": 9}, PackedStringArray(["undo", "extra_slot", "screwdriver"]))
		var n := 0
		for s: int in game["taps"]:
			if not scene.get_state().is_free(s):
				continue
			scene.tap_screw(s)
			scene.debug_step(0.02)
			_check_marks(scene, "seed %d tap %d" % [seed_value, n])
			n += 1
			if n % 7 == 0:
				scene.debug_undo()
				_check_marks(scene, "seed %d undo after tap %d" % [seed_value, n])
			if n == 5:
				scene.use_helper("extra_slot")
				_check_marks(scene, "seed %d extra slot" % seed_value)
			if scene.get_state().status() != PlayState.PLAYING:
				break
		scene.debug_step(3.0)
		_check_marks(scene, "seed %d at the end" % seed_value)
		check_eq(scene.debug_snapshot()["queue_slide"], 0.0, "seed %d: at rest at the end" % seed_value)
		scene.queue_free()
		await frames(1)
