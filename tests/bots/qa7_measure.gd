# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## The Phase 8 measure (QA 7): fresh games by independent players on real levels, through the
## public logic API only (PlayState via BotSession), beside what the generator reported.
##
##   godot --headless --path . -s res://tests/bots/qa7_measure.gd -- --kind=numbered --levels=9-150
##         [--step=N] [--games=200] [--one-games=100] [--out=C:/path/file.csv] [--nohints]
##   --nohints: ignore the hints table, so every level is made by the phone's own search
##   --kind: numbered (levels A-B, every Nth), daily (the next B days from A, default 20261203 and
##           30 days; --levels=0-29 means offsets) or relaxed (--band=easy|medium|hard, levels A-B)
##
## One line per level (CSV): level, tier, board, screws, colors, tray, fewest tray uses, by hint,
## fell back, attempts, generation ms, random, careless and one ahead shares (fresh, 0 to 1),
## the generator's careless, one ahead and digger shares, whether the perfect bot won and the
## rule violations it hit. Everything is seeded: the same command gives the same numbers.

const SEED := 20261203

var _kind := "numbered"
var _band := ""
var _from := 9
var _to := 150
var _step := 1
var _games := 200
var _one_games := 100
var _out := ""
var _no_hints := false


func _initialize() -> void:
	quit(_run())


func _parse() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		var value := parts[1] if parts.size() > 1 else ""
		match parts[0]:
			"--kind":
				_kind = value
			"--band":
				_band = value
			"--levels":
				var span := value.split("-")
				if span.size() != 2 or not span[0].is_valid_int() or not span[1].is_valid_int():
					print("--levels needs a range like 9-150")
					return false
				_from = span[0].to_int()
				_to = span[1].to_int()
			"--step":
				_step = maxi(1, value.to_int())
			"--games":
				_games = clampi(value.to_int(), 1, 5000)
			"--one-games":
				_one_games = clampi(value.to_int(), 0, 5000)
			"--out":
				_out = value
			"--nohints":
				_no_hints = true
			_:
				print("unknown option %s" % arg)
				return false
	return _kind in ["numbered", "daily", "relaxed"]


func _run() -> int:
	if not _parse():
		return 2
	if not LevelCatalog.load_all():
		print("LevelCatalog.load_all failed")
		return 2
	if _no_hints:
		LevelCatalog.hints = null
	var lines := PackedStringArray()
	lines.append("kind,level,tier,board,screws,colors,tray,fewest,by_hint,fell_back,attempts,gen_ms,random,careless,one_ahead,gen_careless,gen_one_ahead,gen_digger,perfect_won,violations,hints_status")
	var n := _from
	while n <= _to:
		var number := n
		if _kind == "daily":
			number = Seeds.date_of_day(Seeds.day_number(2026, 12, 3) + n)
		lines.append(_measure(number))
		n += _step
	var text := "\n".join(lines) + "\n"
	if _out == "":
		print(text)
	else:
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f == null:
			print("cannot write %s" % _out)
			return 2
		f.store_string(text)
		f.close()
	return 0


func _share(entry: BotEntry, player: int, games: int, number: int) -> float:
	if games <= 0:
		return -1.0
	var won := 0
	for i: int in games:
		var bot: Bot
		match player:
			0:
				bot = RandomBot.new(SEED + i * 7919 + number)
			1:
				bot = CarelessBot.new(7000 + i * 31 + number)
			_:
				bot = OneAheadBot.new(8000 + i * 37 + number)
		var r := BotRunner.play(entry, bot, false)
		if r != null and r.won:
			won += 1
	return float(won) / games


func _measure(number: int) -> String:
	var kind := LevelData.NUMBERED
	if _kind == "daily":
		kind = LevelData.DAILY
	elif _kind == "relaxed":
		kind = LevelData.RELAXED
	var t0 := Time.get_ticks_msec()
	var g := LevelCatalog.get_level(kind, number, _band)
	var wall := Time.get_ticks_msec() - t0
	if g == null or g.level == null:
		return "%s,%d,,,,,,,,,,%d,,,,,,,,,%s" % [_kind, number, wall, LevelCatalog.hints_status]
	var entry := BotEntry.new()
	entry.level = g.level
	entry.solve = g.solve
	entry.label = "%s:%d" % [_kind, number]
	var perfect := BotRunner.play(entry, PerfectBot.new(g.solve.solution))
	var random := _share(entry, 0, _games, number)
	var careless := _share(entry, 1, _games, number)
	var one := _share(entry, 2, _one_games, number)
	return "%s,%d,%d,%s,%d,%d,%d,%d,%d,%d,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%d,%d,%s" % [
		_kind if _band == "" else _kind + "-" + _band, number, g.level.tier, g.level.blueprint_id,
		g.level.screw_count(), g.level.color_count(), g.level.tray_size, g.solve.fewest_tray_uses,
		1 if g.by_hint else 0, 1 if g.fell_back else 0, g.attempts, wall,
		random, careless, one, 1.0 - g.solve.trap, g.solve.one_ahead, g.solve.digger,
		1 if (perfect != null and perfect.won) else 0, perfect.violation_count if perfect != null else -1,
		LevelCatalog.hints_status]
