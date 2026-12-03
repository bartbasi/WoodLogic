# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## GDD 12 item 22j report: per tier, the median tap where the last wave fired as a share of the
## level's screws, and the share of kept levels whose last wave fired after half the screws were
## taken; plus 22e's planned wave plan and leaks. Numbered levels A to B (default 9 to 150), every
## Nth. Read through the public GeneratedLevel fields only.
##
##   godot --headless --path . -s res://tests/bots/qa7_waves.gd -- [--levels=9-150] [--step=1]

var _from := 9
var _to := 150
var _step := 1


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts[0] == "--levels" and parts.size() > 1:
			var span := parts[1].split("-")
			_from = span[0].to_int()
			_to = span[1].to_int()
		elif parts[0] == "--step" and parts.size() > 1:
			_step = maxi(1, parts[1].to_int())
	if not LevelCatalog.load_all():
		print("load_all failed")
		return 2
	var by_tier: Dictionary = {}
	var leaks := 0
	var total := 0
	var n := _from
	while n <= _to:
		var g := LevelCatalog.get_level(LevelData.NUMBERED, n, "")
		n += _step
		if g == null or g.level == null or g.fell_back:
			continue
		total += 1
		var at := g.waves.rfind("leaks ")
		if at >= 0 and g.waves.substr(at + 6).to_int() > 0:
			leaks += 1
		var t := g.level.tier
		if not by_tier.has(t):
			by_tier[t] = []
		var share := float(g.last_wave_at) / maxf(g.level.screw_count(), 1.0)
		by_tier[t].append([share, g.last_wave_at, g.level.screw_count(), g.waves])
	print("tier,levels,median_last_wave_share,share_after_half,example_waves_text")
	var tiers: Array = by_tier.keys()
	tiers.sort()
	for t: int in tiers:
		var rows: Array = by_tier[t]
		var shares: Array[float] = []
		var late := 0
		for r: Array in rows:
			shares.append(float(r[0]))
			if int(r[1]) >= 0 and float(r[0]) > 0.5:
				late += 1
		shares.sort()
		print("%d,%d,%.2f,%.2f,%s" % [t, rows.size(), shares[shares.size() / 2], float(late) / rows.size(), str(rows[0][3]).replace(",", ";")])
	print("kept levels %d, with a leak text %d" % [total, leaks])
	return 0
