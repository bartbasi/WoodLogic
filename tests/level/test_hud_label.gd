# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends TestCase
## The level label in the top bar (docs/UX.md 3.2.2): "Level {n}" is drawn whole at the size the
## spec names (18 with the coffee cup, 20 without) when it fits its plaque, and one size smaller
## at a time, to a floor of 13, when it does not. No character is ever clipped.

## Content rect (width, height, dp per unit): the base phone, a tablet and a split foldable.
const SCREENS := [
	[360.0, 640.0, 1.0],
	[400.0, 640.0, 2.14],
	[840.0, 720.0, 1.25],
]


func _hud(label: String, cup: bool, screen: Array) -> LevelHud:
	var layout := LevelLayout.compute(Rect2(0.0, 24.0, screen[0], screen[1] - 40.0), screen[2])
	var hud := add_node(LevelHud.new()) as LevelHud
	hud.configure(layout, label, true, "")
	hud.set_cup(cup)
	return hud


func _item_scale(hud: LevelHud) -> float:
	var l := hud.get("_layout") as LevelLayout
	return minf(l.f, l.content.size.x / 360.0)


func test_the_whole_label_fits_its_plaque_at_every_number_with_and_without_the_cup() -> void:
	var bold := RenderFonts.bold()
	for screen: Array in SCREENS:
		for cup: bool in [false, true]:
			for n: int in [9, 99, 100, 999, 1000, 3000]:
				var label := "Level %d" % n
				var hud := _hud(label, cup, screen)
				var f := _item_scale(hud)
				var size := hud.label_font_size()
				var what := "%s, %dx%d, cup %s" % [label, screen[0], screen[1], str(cup)]
				var wide := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
				check(wide <= hud.label_room() + 0.001, "%s: %.1f wide at size %d, room %.1f" % [what, wide, size, hud.label_room()])
				check(size >= int(round(13.0 * f)), "%s: size %d is not under 13 units" % [what, size])
				var nominal := int(round((18.0 if cup else 20.0) * f))
				check(size <= nominal, "%s: never bigger than the spec size" % what)
				if n <= 99:
					check_eq(size, nominal, "%s: keeps the spec size" % what)


func test_level_100_shrinks_with_and_without_the_cup_and_9_and_99_do_not() -> void:
	for cup: bool in [false, true]:
		var nine := _hud("Level 9", cup, SCREENS[0])
		var ninety_nine := _hud("Level 99", cup, SCREENS[0])
		var hundred := _hud("Level 100", cup, SCREENS[0])
		var nominal := 18 if cup else 20
		check_eq(nine.label_font_size(), nominal, "Level 9, cup %s" % str(cup))
		check_eq(ninety_nine.label_font_size(), nominal, "Level 99, cup %s" % str(cup))
		check(hundred.label_font_size() < nominal, "Level 100 had to shrink, cup %s (size %d)" % [str(cup), hundred.label_font_size()])
		print("      Level 100, cup %s: size %d of %d" % [str(cup), hundred.label_font_size(), nominal])


func test_daily_and_relaxed_fit_at_the_spec_size() -> void:
	for screen: Array in SCREENS:
		for cup: bool in [false, true]:
			for label: String in ["Daily", "Relaxed"]:
				var hud := _hud(label, cup, screen)
				var nominal := int(round((18.0 if cup else 20.0) * _item_scale(hud)))
				check_eq(hud.label_font_size(), nominal, "%s, %dx%d, cup %s" % [label, screen[0], screen[1], str(cup)])

