# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Generates levels headless and writes a report (docs/ARCHITECTURE.md 4.5). From the project
## folder:
##   godot --headless --path . -s res://tools/levels/levels.gd -- --from=9 --to=100
## Options:
##   --from=N --to=M      numbered levels N to M (default 1 to 100)
##   --daily=YYYY-MM-DD   dailies from this date (with --days=K, default 1)
##   --relaxed=K          the first K levels of each Relaxed band
##   --out=DIR            where report.md and the PNGs go (default build/levels)
##   --no-png             skip the pictures
##   --repeat             make every level twice and check both are the same
##   --fallback=K         also build K fallback levels per tier into src/logic/fallback/
##                        (at least 11 for the daily's tier, see _write_fallback), and K
##                        more with Relaxed's tray for each tier that needs them
##                        (Generator.needs_relaxed_pool)
##   --fallback-pools=P   which pools --fallback builds: all (the default), tier or relaxed
##   --golden             write tests/logic/golden_levels.json (only with a new
##                        GENERATOR_VERSION)
##   --probe              also measure each level with Solver.probe (report only, slow):
##                        mistake tolerance and novice traps (see ProbeResult)
##   --probe-trials=N     random sets of wrong taps per point and count (default 8)
##   --probe-states=N     state budget of each probe search (default 200000)
##   --tuning=PATH        load this tuning file instead of data/tuning.json (to try data out)
##   --fallback-dir=DIR   where --fallback writes and reads the stored levels (default
##                        src/logic/fallback; use a folder under build/ with --tuning)
##   --capability=K       instead of levels: for every tier and every blueprint that fits it
##                        (also those its "skip" list leaves out), K levels with the blueprint
##                        forced, into capability.md (how many are kept, attempts, time)
##   --hints              instead of levels: the hints table's offline search (LevelHints) for
##                        numbered levels --from to --to (from the first after the tutorial)
##                        and --days dailies from --daily, trying up to --attempts=N attempts
##                        each (default 1500). Several processes can share the work with
##                        --part=P --parts=Q (P from 0): this one takes every Q-th level from
##                        the P-th. Each level found goes as one line into
##                        DIR/hints-P-of-Q.jsonl under --out as soon as it is found; levels any
##                        file in DIR already answers for this version, data and budget are
##                        skipped, so a stopped run picks up where it left off, under any split
##   --hints-merge        with the same levels and --attempts: reads every .jsonl in --out and
##                        writes the table to --hints-file (default src/logic/hints.json), with
##                        a summary in DIR/hints.md; fails if a level is missing. The table
##                        depends only on the levels, never on how the work was split
##   --hints-file=PATH    the table --hints-merge writes, and the one the report loads instead
##                        of the shipped one
## report.md says how each level came (by hint, by search or from the stored pool) and has a
## table per tier, the daily and each Relaxed band (tray, the peak floor and ceiling asked, the
## solution's own and the least peak, W, timing, attempts, fallbacks, tray uses, the novice's
## taps and G9a, the last tray use and G9b, trap, pressure), the test players' win shares
## against each tier's bands (G11) with the games each share is over and how many levels took
## a second look (G11b), the share of attempts each rule turned down, a table per range of GDD
## 6.8, the slowest levels, and a row per level. A share a level was not measured for (no band
## asked, or a Relaxed level) is measured for the report. With the probe option, the
## forgiveness tables and the wrong taps against each level's W (the tray less its least peak).
## Exits with 1 if any level was not solved with a complete search, or a repeat differed.

const GOLDEN_PATH := "res://tests/logic/golden_levels.json"
const FALLBACK_DIR := "res://src/logic/fallback"
const FALLBACK_ATTEMPTS := 160
## The golden set (see golden_requests): three dailies, two Relaxed levels per band and the
## stored levels of GOLDEN_STORED, besides numbered levels.
const GOLDEN_DAILIES := [20261019, 20261020, 20270101]
const GOLDEN_RELAXED := 2
## Stored levels the golden set pins (see golden_requests): two numbered levels on different
## tiers' pools, a daily and a Relaxed level on a Relaxed pool. Their keys start with
## STORED_PREFIX.
const GOLDEN_STORED := [[LevelData.NUMBERED, 52, ""], [LevelData.NUMBERED, 104, ""], [LevelData.DAILY, 20270101, ""], [LevelData.RELAXED, 1, "hard"]]
const STORED_PREFIX := "stored:"
## Pixels per grid unit in the pictures.
const SCALE := 2
## How many of the slowest levels the report names.
const SLOWEST := 10
## Solver.probe's defaults (see the probe option) and its seed stream.
const PROBE_TRIALS := 8
const PROBE_STATES := 200000
const PROBE_SEED := 0x70726F62
## Plain colors for the pictures: the palette is the renderer's, so the report draws its own.
## The capability table's seed stream (Generator.CAPABILITY_STREAM) and its default size.
const CAPABILITY_K := 4
## The hints table's offline budget per level, in attempts (see --hints).
const HINT_ATTEMPTS := 1500
const SCREW_COLORS := [Color("d1453b"), Color("e8b931"), Color("5ab4e5"), Color("2f5fb8"), Color("4caf50"), Color("9c5fc4"), Color("f08a3c"), Color("7a4e2d")]
const WOOD := [Color("e3c08f"), Color("cfa671"), Color("b98d58"), Color("a37645"), Color("8b6236")]


func _initialize() -> void:
	var code := _main(OS.get_cmdline_user_args())
	quit(code)


func _main(args: PackedStringArray) -> int:
	var opt := _options(args)
	if not LevelCatalog.load_all(opt["tuning"]):
		print("The catalog did not load cleanly (errors above).")
	if opt["fallback-dir"] != FALLBACK_DIR and opt["fallback"] == 0 and not LevelCatalog.reload_fallback(opt["fallback-dir"]):
		print("The stored levels in %s did not load." % opt["fallback-dir"])
	if opt["hints"]:
		return _hints(opt)
	if opt["hints-merge"]:
		return _hints_merge(opt)
	if opt["hints-file"] != "":
		LevelCatalog.load_hints(opt["hints-file"])
	print("Hints table: %s" % LevelCatalog.hints_status)
	var out_dir: String = opt["out"]
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("png"))
	if opt["capability"] > 0:
		return _capability(opt["capability"], out_dir)
	var failed := 0
	if opt["fallback"] > 0:
		failed += _write_fallback(opt["fallback"], opt["fallback-dir"], opt["fallback-pools"])
		if not LevelCatalog.reload_fallback(opt["fallback-dir"]):
			failed += 1
	if opt["golden"] and not _write_golden():
		failed += 1
	var requests := _requests(opt)
	var rows: Array[Dictionary] = []
	var started := Time.get_ticks_msec()
	for req: Array in requests:
		var g := LevelCatalog.get_level(req[0], req[1], req[2])
		var row := _row(req, g)
		if opt["probe"]:
			_probe_row(row, g, opt)
		if opt["repeat"]:
			var again := LevelCatalog.get_level(req[0], req[1], req[2])
			row["repeat_ok"] = again.level.fingerprint() == g.level.fingerprint()
			if not row["repeat_ok"]:
				failed += 1
		if not (g.solve.solved and g.solve.complete):
			failed += 1
		if opt["png"]:
			_draw(g.level).save_png(out_dir.path_join("png").path_join(str(row["key"]).replace(":", "-") + ".png"))
		rows.append(row)
		print("%s tier %d %s: %d ms, %d attempts, novice %d of %d taps%s%s" % [row["key"], row["tier"], row["blueprint"], row["gen_ms"], row["attempts"], row["novice_taps"], row["screws"], " (fallback)" if row["fell_back"] else "", (", probe %s in %d ms" % [row["probe_text"], row["probe_ms"]]) if opt["probe"] else ""])
	var report := _report(rows, opt, Time.get_ticks_msec() - started)
	var file := FileAccess.open(out_dir.path_join("report.md"), FileAccess.WRITE)
	file.store_string(report)
	file.close()
	print("\nWrote %s with %d levels; %d problems." % [out_dir.path_join("report.md"), rows.size(), failed])
	return 1 if failed > 0 else 0


func _options(args: PackedStringArray) -> Dictionary:
	var opt := {"from": 1, "to": 100, "daily": "", "days": 1, "relaxed": 0, "out": "res://build/levels", "png": true, "repeat": false, "fallback": 0, "golden": false, "probe": false, "probe-trials": PROBE_TRIALS, "probe-states": PROBE_STATES, "tuning": Tuning.PATH, "fallback-dir": FALLBACK_DIR, "fallback-pools": "all", "capability": 0, "hints": false, "hints-merge": false, "attempts": HINT_ATTEMPTS, "part": 0, "parts": 1, "hints-file": ""}
	for a: String in args:
		var kv := a.trim_prefix("--").split("=", true, 1)
		var key := kv[0]
		var value := kv[1] if kv.size() > 1 else ""
		match key:
			"from", "to", "days", "relaxed", "fallback", "probe-trials", "probe-states", "attempts", "part", "parts":
				opt[key] = value.to_int()
			"capability":
				opt[key] = value.to_int() if value != "" else CAPABILITY_K
			"daily", "out", "tuning", "fallback-dir", "fallback-pools", "hints-file":
				opt[key] = value
			"no-png":
				opt["png"] = false
			"repeat", "golden", "probe", "hints", "hints-merge":
				opt[key] = true
			_:
				print("Unknown option ", a)
	for k: String in ["out", "tuning", "fallback-dir", "hints-file"]:
		var path: String = opt[k]
		if path != "" and not path.begins_with("res://") and not path.is_absolute_path():
			opt[k] = "res://" + path
	return opt


## [kind, number, band] for every level asked for.
func _requests(opt: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	for n: int in range(opt["from"], int(opt["to"]) + 1):
		out.append([LevelData.NUMBERED, n, ""])
	var daily: String = opt["daily"]
	if daily != "":
		var parts := daily.split("-")
		var y := parts[0].to_int()
		var m := parts[1].to_int()
		var d := parts[2].to_int()
		for _i: int in opt["days"]:
			out.append([LevelData.DAILY, y * 10000 + m * 100 + d, ""])
			var next := _next_day(y, m, d)
			y = next[0]
			m = next[1]
			d = next[2]
	for band: String in Tuning.BANDS:
		for i: int in opt["relaxed"]:
			out.append([LevelData.RELAXED, i, band])
	return out


func _next_day(y: int, m: int, d: int) -> Array[int]:
	var lengths := [31, 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	d += 1
	if d > lengths[m - 1]:
		d = 1
		m += 1
		if m > 12:
			m = 1
			y += 1
	return [y, m, d]


func _row(req: Array, g: GeneratedLevel) -> Dictionary:
	var level := g.level
	var all := (1 << level.screw_count()) - 1
	var covered := level.geometry.covered(all)
	var covered_count := 0
	for s: int in level.screw_count():
		if covered & (1 << s):
			covered_count += 1
	# A fallback's time went into the blueprint it planned, so the report names both.
	var shown := level.blueprint_id
	var plan := Generator.plan_for(req[0], req[1], req[2])
	if g.fell_back:
		if plan.blueprint >= 0 and LevelCatalog.blueprints[plan.blueprint].id != shown:
			shown += " (planned %s)" % LevelCatalog.blueprints[plan.blueprint].id
	# The peak G10 asked for, and the least peak over every solution (a search per tray size
	# from there up to the solution's own peak; G10 already proved it is at least the peak asked
	# for on a generated level).
	var asked := 0 if level.kind == LevelData.TUTORIAL else plan.peak
	var budget: int = Generator.MAX_STATES[clampi(level.tier, 1, 10) - 1] * 2
	var least := Generator.least_peak(level, g.solve, asked if not g.fell_back else 0, budget)
	var shares := _player_shares(g)
	var games := _player_games(g, shares)
	var ceiling := Tuning.tier(clampi(level.tier, 1, Tuning.tiers.size())).peak_max if plan.bands and level.kind != LevelData.TUTORIAL else -1
	var group := "tier %d" % level.tier
	if level.kind == LevelData.DAILY:
		group = "daily"
	elif level.kind == LevelData.RELAXED:
		group = "relaxed %s" % level.band
	elif level.kind == LevelData.TUTORIAL:
		group = "tutorial"
	return {
		"key": LevelPrefetcher.key_for(req[0], req[1], req[2]),
		"kind": LevelData.KIND_NAMES[level.kind],
		"tier": level.tier,
		"blueprint": shown,
		"variation": g.variation,
		"screws": level.screw_count(),
		"colors": level.color_count(),
		"layers": level.layer_count(),
		"covered": int(round(100.0 * covered_count / level.screw_count())),
		"fewest": g.solve.fewest_tray_uses,
		"tray_par": level.tray_par,
		"novice": "win" if g.solve.novice_won else "lose",
		"novice_taps": g.solve.novice_taps,
		"need": Generator.survival_needed(level.screw_count()),
		"g9a": Generator.survives(level, g.solve),
		"last_tray": g.solve.last_tray_use,
		"g9b": Generator.late_tray(level, g.solve),
		"trap": g.solve.trap,
		"careless": shares[Solver.CARELESS],
		"one_ahead": shares[Solver.ONE_AHEAD],
		"digger": shares[Solver.DIGGER],
		"games": games,
		"in_bands": _in_bands(level, shares),
		"attempts": g.attempts,
		"attempt": g.attempt,
		"waves": g.waves,
		"reasons": g.reason_counts(),
		"fell_back": g.fell_back,
		"source": "stored" if g.fell_back else ("hint" if g.by_hint else "search"),
		"hint": g.hint,
		"gen_ms": g.gen_ms,
		"solve_ms": g.solve.ms,
		"states": g.solve.states,
		"total_states": g.total_states,
		"solved": g.solve.solved and g.solve.complete,
		"repeat_ok": true,
		"fingerprint": level.fingerprint(),
		"rejections": g.rejections(),
		"pressure": g.pressure,
		"g5": _first_tap_fits(level),
		"tray": level.tray_size,
		"peak": asked,
		"ceiling": ceiling,
		"sol_peak": g.solve.peak_tray,
		"least_peak": least,
		"w": level.tray_size - (least if least >= 0 else g.solve.peak_tray),
		"group": group,
		"number": int(req[1]),
		"numbered": level.kind == LevelData.NUMBERED or level.kind == LevelData.TUTORIAL,
	}


func _report(rows: Array[Dictionary], opt: Dictionary, total_ms: int) -> String:
	var lines := PackedStringArray()
	lines.append("# Level report")
	lines.append("")
	lines.append("Generator version %d. Numbered %d to %d%s%s. Made on %s in %d s. Times are this PC's; a phone is several times slower." % [Generator.GENERATOR_VERSION, opt["from"], opt["to"], (", %d dailies from %s" % [opt["days"], opt["daily"]]) if opt["daily"] != "" else "", (", %d Relaxed levels per band" % opt["relaxed"]) if opt["relaxed"] > 0 else "", Time.get_datetime_string_from_system(), total_ms / 1000])
	lines.append("")
	lines.append("## Timing and acceptance per tier")
	lines.append("")
	lines.append_array(_waves_table())
	lines.append("G9 (GDD 6.4.1) is required on tiers %s for G9a (novice taps at least ceil(screws / %d)) and %s for G9b (last tray use after the first third); elsewhere it is only measured." % [_tier_list(Generator.SURVIVAL_TIERS), Generator.SURVIVAL_DIVISOR, _tier_list(Generator.LATE_TRAY_TIERS)])
	lines.append("")
	lines.append("G10 (GDD 6.8): each tier's tray and least peak tray load. Peak: the floor asked for (G10) / the ceiling (G10c, the tier's peak_max; \"none\" without one) / the solution's own (median) / the least over every solution (median, range). W, the wrong taps the tray can take at its tightest moment: the tray less the least peak.")
	lines.append("")
	lines.append("| Tier | Levels | Tray | Peak floor / ceiling / solution / least | W (median, range) | Generation ms (median / 95th / worst) | Solve ms (worst) | States (median / worst) | States, all tries (worst) | Attempts (median / worst) | Fell back | Fewest tray uses | Novice loses | Novice taps (median / least) | Hold G9a | Last tray use (median / latest) | Hold G9b | Trap (mean) | Pressure kept |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	var labels: Array[String] = ["tutorial"]
	for t: int in range(1, 11):
		labels.append("tier %d" % t)
	labels.append("daily")
	for band: String in Tuning.BANDS:
		labels.append("relaxed %s" % band)
	for label: String in labels:
		var group: Array[Dictionary] = []
		for r: Dictionary in rows:
			if r["group"] == label:
				group.append(r)
		if group.is_empty():
			continue
		var gen := _values(group, "gen_ms")
		var solve := _values(group, "solve_ms")
		var states := _values(group, "states")
		var all_states := _values(group, "total_states")
		var attempts := _values(group, "attempts")
		var taps := _values(group, "novice_taps")
		var last_tray := _values(group, "last_tray")
		var fell := 0
		var lose := 0
		var g9a := 0
		var g9b := 0
		var trap := 0.0
		var fewest := {}
		var pressures := {}
		for r: Dictionary in group:
			if int(r["pressure"]) >= 0:
				pressures[r["pressure"]] = int(pressures.get(r["pressure"], 0)) + 1
			fell += 1 if r["fell_back"] else 0
			lose += 1 if r["novice"] == "lose" else 0
			g9a += 1 if r["g9a"] else 0
			g9b += 1 if r["g9b"] else 0
			trap += float(r["trap"])
			fewest[r["fewest"]] = int(fewest.get(r["fewest"], 0)) + 1
		var fewest_keys := fewest.keys()
		fewest_keys.sort()
		var fewest_text := PackedStringArray()
		for k: Variant in fewest_keys:
			fewest_text.append("%s: %d" % [str(k), fewest[k]])
		var pressure_keys := pressures.keys()
		pressure_keys.sort()
		var pressure_text := PackedStringArray()
		for k: Variant in pressure_keys:
			pressure_text.append("%s: %d" % [str(k), pressures[k]])
		var trays := _values(group, "tray")
		var asked := _values(group, "peak")
		var sol_peaks := _values(group, "sol_peak")
		var leasts := _values(group, "least_peak")
		var ws := _values(group, "w")
		var tray_text := str(trays[0]) if trays[0] == trays[-1] else "%d to %d" % [trays[0], trays[-1]]
		var ceilings := _values(group, "ceiling")
		var peak_text := "%s / %s / %d / %d (%d to %d)" % [str(asked[0]) if asked[0] == asked[-1] else "%d to %d" % [asked[0], asked[-1]], _ceiling_text(ceilings), _median(sol_peaks), _median(leasts), leasts[0], leasts[-1]]
		lines.append("| %s | %d | %s | %s | %d (%d to %d) | %d / %d / %d | %d | %d / %d | %d | %d / %d | %d (%d%%) | %s | %d | %d / %d | %d | %d / %d | %d | %.2f | %s |" % [label, group.size(), tray_text, peak_text, _median(ws), ws[0], ws[-1], _median(gen), _pct(gen, 0.95), gen[-1], solve[-1], _median(states), states[-1], all_states[-1], _median(attempts), attempts[-1], fell, int(round(100.0 * fell / group.size())), ", ".join(fewest_text), lose, _median(taps), taps[0], g9a, _median(last_tray), last_tray[-1], g9b, trap / group.size(), ", ".join(pressure_text)])
	lines.append("")
	lines.append_array(_players_table(rows, labels))
	lines.append_array(_reasons_table(rows, labels))
	lines.append_array(_range_table(rows))
	var gen_all := _values(rows, "gen_ms")
	lines.append("")
	if not gen_all.is_empty():
		lines.append("All %d levels: generation median %d ms, 95th percentile %d ms, worst %d ms." % [rows.size(), _median(gen_all), _pct(gen_all, 0.95), gen_all[-1]])
		lines.append("")
		lines.append("Hints table: %s." % LevelCatalog.hints_status)
		lines.append("")
		for source: String in ["hint", "search", "stored"]:
			var those: Array[Dictionary] = []
			for r: Dictionary in rows:
				if r["source"] == source:
					those.append(r)
			if not those.is_empty():
				var ms := _values(those, "gen_ms")
				lines.append("- Levels %s: %d, generation median %d ms, 95th percentile %d ms, worst %d ms." % [{"hint": "by hint", "search": "by search", "stored": "from the stored pool"}[source], those.size(), _median(ms), _pct(ms, 0.95), ms[-1]])
		lines.append("")
		var slow := rows.duplicate()
		slow.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["gen_ms"]) > int(b["gen_ms"]) if a["gen_ms"] != b["gen_ms"] else str(a["key"]) < str(b["key"]))
		var slow_text := PackedStringArray()
		for r: Dictionary in slow.slice(0, SLOWEST):
			slow_text.append("%s (tier %d, %s, %d ms, %d attempts%s)" % [r["key"], r["tier"], r["blueprint"], r["gen_ms"], r["attempts"], ", fell back" if r["fell_back"] else ""])
		lines.append("Slowest: %s." % ", ".join(slow_text))
	var unsolved := 0
	var repeats := 0
	for r: Dictionary in rows:
		unsolved += 0 if r["solved"] else 1
		repeats += 0 if r["repeat_ok"] else 1
	var g5_missing := 0
	for r: Dictionary in rows:
		g5_missing += 0 if r["g5"] else 1
	lines.append("Solved with a complete search: %d of %d.%s First tap fits a box (G5): %d of %d." % [rows.size() - unsolved, rows.size(), (" Made twice: %d differed." % repeats) if opt["repeat"] else "", rows.size() - g5_missing, rows.size()])
	lines.append("")
	if opt["probe"]:
		lines.append_array(_probe_tiers(rows, opt))
	lines.append("## Levels")
	lines.append("")
	lines.append("Novice taps: the taps the novice makes before the level is lost (all of them when it wins), with G9a's need in brackets. Last tray use: the tap number of the solution's last tray use, of the screws (0: none).")
	lines.append("")
	lines.append("Careless, one ahead, digger: the test players' win shares (G11), with \"out\" where a share is outside the tier's band. Games: the games each share is over (careless / one ahead / digger; more than the first look's after a second look, ? where a stored level does not say). Least peak: \"over\" when above the ceiling. Attempt: the index of the attempt kept (version 8). Waves: the plan and what the walk built. Came: by hint (the hints table's attempt, made alone), by search, or stored (the fallback pool); a hint that was not kept says so.")
	lines.append("")
	lines.append("| Level | Kind | Tier | Blueprint | Variation | Screws | Colors | Layers | Covered % | First tap fits a box (G5) | Fewest tray uses | Tray par | Tray | Peak floor / ceiling / solution / least | W | Novice | Novice taps (need) | Last tray use | Trap | Careless | One ahead | Digger | Games | Attempts | Attempt kept | Waves | Came | Fallback | Generation ms | Solve ms | States | Turned down | Picture |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	for r: Dictionary in rows:
		var tier_spec := Tuning.tier(clampi(int(r["tier"]), 1, Tuning.tiers.size()))
		var share_cells := PackedStringArray()
		for p: int in Solver.PLAYER_NAMES.size():
			var share: float = r[["careless", "one_ahead", "digger"][p]]
			share_cells.append(_share_text(share) + ("" if _share_in(share, tier_spec.band(p)) or r["kind"] == "relaxed" else " out"))
		var least_cell := str(r["least_peak"]) if int(r["least_peak"]) >= 0 else "not proven"
		if int(r["ceiling"]) > 0 and int(r["least_peak"]) > int(r["ceiling"]):
			least_cell += " over"
		lines.append("| %s | %s | %d | %s | %s | %d | %d | %d | %d | %s | %d | %d | %d | %d / %s / %d / %s | %d | %s | %d (%d)%s | %d of %d%s | %.2f | %s | %s | %d | %s | %s | %s | %s | %d | %d | %d | %s | %s |" % [r["key"], r["kind"], r["tier"], r["blueprint"], r["variation"], r["screws"], r["colors"], r["layers"], r["covered"], "yes" if r["g5"] else "NO", r["fewest"], r["tray_par"], r["tray"], r["peak"], str(r["ceiling"]) if int(r["ceiling"]) > 0 else "none", r["sol_peak"], least_cell, r["w"], r["novice"], r["novice_taps"], r["need"], "" if r["g9a"] else " short", r["last_tray"], r["screws"], "" if r["g9b"] else " early", r["trap"], " | ".join(share_cells), _games_text(r["games"]), r["attempts"], str(r["attempt"]) if int(r["attempt"]) >= 0 else "", str(r["waves"]).replace("|", "/"), _came_text(r), "yes" if r["fell_back"] else "", r["gen_ms"], r["solve_ms"], r["states"], r["rejections"], "png/%s.png" % str(r["key"]).replace(":", "-")])
	if opt["probe"]:
		lines.append_array(_probe_levels(rows))
	return "\n".join(lines) + "\n"


## Solver.probe for one level, into its row (report only; see ProbeResult).
func _probe_row(row: Dictionary, g: GeneratedLevel, opt: Dictionary) -> void:
	var started := Time.get_ticks_msec()
	var plan := Generator.plan_for(g.level.kind, g.level.number, g.level.band)
	var p := Solver.probe(g.level, g.solve.solution, opt["probe-trials"], opt["probe-states"], Seeds.mix(PROBE_SEED, plan.seed_value))
	var tolerance := PackedStringArray()
	var unknown := 0
	var skipped := 0
	var trials := 0
	for k: int in range(1, ProbeResult.MAX_MISTAKES + 1):
		row["tol%d" % k] = p.tolerance(k)
		tolerance.append(_share_text(p.tolerance(k)))
		unknown += p.count(p.unknown, k)
		skipped += p.count(p.skipped, k)
		trials += p.count(p.won, k) + p.count(p.lost, k) + p.count(p.unknown, k) + p.count(p.skipped, k)
	var by_point := PackedStringArray()
	for point: int in ProbeResult.POINTS:
		var parts := PackedStringArray()
		for k: int in range(1, ProbeResult.MAX_MISTAKES + 1):
			parts.append(_share_text(p.tolerance_at(point, k)))
		by_point.append("/".join(parts))
	var delays := p.trap_delays.duplicate()
	delays.sort()
	row["probe_unknown"] = unknown + p.greedy_unknown
	row["probe_skipped"] = skipped
	row["probe_trials"] = trials
	row["traps"] = p.greedy_fatal
	row["trap_states"] = p.greedy_states
	row["trap_differs"] = p.greedy_differs
	row["trap_share"] = p.trap_share()
	row["trap_delays"] = delays
	row["probe_ms"] = p.ms
	row["probe_searches"] = p.searches
	row["probe_points"] = " ; ".join(by_point)
	row["no_return"] = p.no_return
	row["no_return_unknown"] = p.no_return_unknown
	row["hidden"] = p.hidden
	row["peak_tray"] = p.peak_tray
	row["probe_text"] = "%s, %d traps" % ["/".join(tolerance), p.greedy_fatal]
	# Against the level's W: W and W + 1 wrong taps in a row from the start, just before the
	# solution's tray first reaches its peak, and two thirds in; and the second half's tray.
	var loads := Solver.tray_loads(g.level, g.solve.solution)
	var peak_at := 0
	for i: int in loads.size():
		if loads[i] == g.solve.peak_tray:
			peak_at = i
			break
	var w: int = row["w"]
	var counts := PackedInt32Array()
	for point: int in [0, peak_at, g.level.screw_count() * 2 / 3]:
		for k: int in [w, w + 1]:
			var c := Solver.mistakes_at(g.level, g.solve.solution, point, k, opt["probe-trials"], opt["probe-states"], Seeds.mix(PROBE_SEED + 1, plan.seed_value)) if k >= 1 else Vector4i(0, 0, 0, 0)
			counts.append_array([c.x, c.y])
	row["w_counts"] = counts
	var half := PackedInt32Array()
	for i: int in range(loads.size() / 2, loads.size()):
		half.append(loads[i])
	half.sort()
	row["half_load"] = half[half.size() / 2] if not half.is_empty() else 0
	row["probe_ms"] = Time.get_ticks_msec() - started


## won of won + lost as a whole percent, with the trials in brackets, or "-".
func _won_text(won: int, lost: int) -> String:
	return "%d%% (%d)" % [int(round(100.0 * won / (won + lost))), won + lost] if won + lost > 0 else "-"


## Numbered levels per range of GDD 6.8: fallbacks, generation time, tray, peak and W.
func _range_table(rows: Array[Dictionary]) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("Numbered levels per range (GDD 6.8):")
	lines.append("")
	lines.append("| Levels | Levels made | By hint / search / stored | Fell back | Generation ms (median / 95th / worst) | Tray | Peak asked | Ceiling | Least peak (median, range) | Over the ceiling | W (median, range) | Careless wins % (median [25th to 75th]) | One ahead wins % | Digger wins % | Second looks (careless / one ahead / digger) | Inside every band |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	for span: Vector2i in _ranges():
		var group: Array[Dictionary] = []
		for r: Dictionary in rows:
			if r["numbered"] and int(r["number"]) >= span.x and int(r["number"]) <= span.y:
				group.append(r)
		if group.is_empty():
			continue
		var fell := 0
		var came := {"hint": 0, "search": 0, "stored": 0}
		for r: Dictionary in group:
			fell += 1 if r["fell_back"] else 0
			came[r["source"]] = int(came[r["source"]]) + 1
		var gen := _values(group, "gen_ms")
		var trays := _values(group, "tray")
		var asked := _values(group, "peak")
		var leasts := _values(group, "least_peak")
		var ws := _values(group, "w")
		var inside := 0
		for r: Dictionary in group:
			inside += 1 if r["in_bands"] else 0
		lines.append("| %s | %d | %d / %d / %d | %d (%d%%) | %d / %d / %d | %s | %s | %s | %d (%d to %d) | %d | %d (%d to %d) | %s | %s | %s | %s | %d of %d |" % ["%d on" % span.x if span.y > 100000 else "%d to %d" % [span.x, span.y], group.size(), came["hint"], came["search"], came["stored"], fell, int(round(100.0 * fell / group.size())), _median(gen), _pct(gen, 0.95), gen[-1], _span_text(trays), _span_text(asked), _ceiling_text(_values(group, "ceiling")), _median(leasts), leasts[0], leasts[-1], _over_ceiling(group), _median(ws), ws[0], ws[-1], _spread_text(_floats(group, "careless")), _spread_text(_floats(group, "one_ahead")), _spread_text(_floats(group, "digger")), _second_looks(group), inside, group.size()])
	lines.append("")
	return lines


## The ranges of numbered levels the range table groups: the tutorial, then the schedule's
## ranges (Tuning.sawtooth_ranges) or, in the steps and bases form, its bases.
func _ranges() -> Array[Vector2i]:
	var out: Array[Vector2i] = [Vector2i(1, Tuning.tutorial_levels)]
	var starts := PackedInt32Array()
	for entry: Array in Tuning.sawtooth_ranges:
		starts.append(int(entry[0]))
	if starts.is_empty():
		for base: Vector2i in Tuning.sawtooth_bases:
			starts.append(base.x)
	for i: int in starts.size():
		out.append(Vector2i(starts[i], starts[i + 1] - 1 if i + 1 < starts.size() else 1 << 30))
	return out


## The test players' win shares in a level (Solver.CARELESS and the others): the ones its
## generation measured, and the rest measured here (report only).
func _player_shares(g: GeneratedLevel) -> Array[float]:
	var out: Array[float] = [1.0 - g.solve.trap if g.solve.trap >= 0.0 else -1.0, g.solve.one_ahead, g.solve.digger]
	var solver: Solver = null
	for p: int in out.size():
		if out[p] < 0.0:
			if solver == null:
				solver = Solver.prepared(g.level)
			out[p] = solver.share(p) if solver != null else -1.0
	return out


## The games each share of a level is over: what its generation recorded (SolveResult.games), the
## first look's for a share measured here, and -1 where a stored level's file does not say.
func _player_games(g: GeneratedLevel, shares: Array[float]) -> PackedInt32Array:
	var out := PackedInt32Array([-1, -1, -1])
	for p: int in 3:
		if g.solve.games[p] > 0:
			out[p] = g.solve.games[p]
		elif shares[p] >= 0.0 and not g.fell_back:
			out[p] = Solver.PLAYER_GAMES[p]
	return out


func _games_text(games: PackedInt32Array) -> String:
	var parts := PackedStringArray()
	for n: int in games:
		parts.append(str(n) if n >= 0 else "?")
	return " / ".join(parts)


## Per player, how many of the rows had a share judged on more games than the first look's.
func _second_looks(group: Array[Dictionary]) -> String:
	var counts := PackedInt32Array([0, 0, 0])
	for r: Dictionary in group:
		var games: PackedInt32Array = r["games"]
		for p: int in 3:
			if games[p] > Solver.PLAYER_GAMES[p]:
				counts[p] += 1
	return "%d / %d / %d" % [counts[0], counts[1], counts[2]]


## The ceilings (G10c) of a group's rows, sorted: "none", one number, or a range.
func _ceiling_text(ceilings: PackedInt32Array) -> String:
	if ceilings.is_empty() or ceilings[-1] <= 0:
		return "none"
	if ceilings[0] == ceilings[-1]:
		return str(ceilings[0])
	return "%s to %d" % [str(ceilings[0]) if ceilings[0] > 0 else "none", ceilings[-1]]


## How many rows have a least peak above their ceiling (none should, for a kept level).
func _over_ceiling(group: Array[Dictionary]) -> int:
	var n := 0
	for r: Dictionary in group:
		if int(r["ceiling"]) > 0 and int(r["least_peak"]) > int(r["ceiling"]):
			n += 1
	return n


## True if every share a level's tier has a band for is inside it (G11); Relaxed levels and
## tutorials have none.
func _in_bands(level: LevelData, shares: Array[float]) -> bool:
	if level.kind == LevelData.RELAXED or level.kind == LevelData.TUTORIAL:
		return true
	var spec := Tuning.tier(clampi(level.tier, 1, Tuning.tiers.size()))
	for p: int in shares.size():
		if not _share_in(shares[p], spec.band(p)):
			return false
	return true


## A share against a band in whole percents, as G11 checks it (no band: inside).
func _share_in(share: float, band: Vector2i) -> bool:
	if band.x < 0:
		return true
	var percent := share * 100.0
	return percent >= band.x - 0.001 and percent <= band.y + 0.001


func _floats(rows: Array[Dictionary], key: String) -> Array[float]:
	var out: Array[float] = []
	for r: Dictionary in rows:
		out.append(float(r[key]))
	return out


## Per tier, the daily and each Relaxed band: the test players' win shares beside the trap, and
## each tier's bands (G11).
func _players_table(rows: Array[Dictionary], labels: Array[String]) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("Test players (G11): each player's win share, median [25th to 75th percentile] in percent, and the tier's band. Careless is 1 less the trap. Inside: levels with every share in its band. Second looks (G11b): levels whose share was judged on more games, per player; %s." % (("a share within %d points of a band edge (not 0 or 100) plays %d / %d / %d more games (careless / one ahead / digger) after the first %d / %d / %d" % [Tuning.second_look_margin, Tuning.second_look_games[0], Tuning.second_look_games[1], Tuning.second_look_games[2], Solver.PLAYER_GAMES[0], Solver.PLAYER_GAMES[1], Solver.PLAYER_GAMES[2]]) if Tuning.second_look_margin > 0 else "the tuning has no second look"))
	lines.append("")
	lines.append("| Group | Levels | Careless band | Careless wins | One ahead band | One ahead wins | Digger band | Digger wins | Trap (mean) | Second looks (careless / one ahead / digger) | Inside every band |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|")
	for label: String in labels:
		var group: Array[Dictionary] = []
		for r: Dictionary in rows:
			if r["group"] == label:
				group.append(r)
		if group.is_empty():
			continue
		var spec := Tuning.tier(clampi(int(group[0]["tier"]), 1, Tuning.tiers.size()))
		var relaxed := label.begins_with("relaxed")
		var inside := 0
		var trap := 0.0
		for r: Dictionary in group:
			inside += 1 if r["in_bands"] else 0
			trap += float(r["trap"])
		var bands := PackedStringArray()
		for p: int in 3:
			var band := spec.band(p)
			bands.append("none" if band.x < 0 or relaxed else "%d to %d" % [band.x, band.y])
		lines.append("| %s | %d | %s | %s | %s | %s | %s | %s | %.2f | %s | %d of %d |" % [label, group.size(), bands[0], _spread_text(_floats(group, "careless")), bands[1], _spread_text(_floats(group, "one_ahead")), bands[2], _spread_text(_floats(group, "digger")), trap / group.size(), _second_looks(group), inside, group.size()])
	lines.append("")
	return lines


## Per tier, the daily and each Relaxed band: of all attempts, the share each rule turned down
## (GeneratedLevel.REASONS), in percent; reasons that turned none down are left out.
func _reasons_table(rows: Array[Dictionary], labels: Array[String]) -> PackedStringArray:
	var lines := PackedStringArray()
	var used := PackedInt32Array()
	used.resize(GeneratedLevel.REASONS.size())
	for r: Dictionary in rows:
		var counts: PackedInt32Array = r["reasons"]
		for i: int in counts.size():
			used[i] += counts[i]
	var columns := PackedInt32Array()
	for i: int in used.size():
		if used[i] > 0:
			columns.append(i)
	lines.append("Attempts turned down, per rule: the share of all attempts in percent (an attempt counts once, for the first rule it failed).")
	lines.append("")
	var head := PackedStringArray(["Group", "Attempts", "Kept"])
	for i: int in columns:
		head.append(GeneratedLevel.REASONS[i])
	lines.append("| " + " | ".join(head) + " |")
	lines.append("|" + "-|".repeat(head.size()))
	for label: String in labels:
		var attempts := 0
		var kept := 0
		var sums := PackedInt32Array()
		sums.resize(GeneratedLevel.REASONS.size())
		var any := false
		for r: Dictionary in rows:
			if r["group"] != label:
				continue
			any = true
			attempts += int(r["attempts"])
			kept += 0 if r["fell_back"] else 1
			var counts: PackedInt32Array = r["reasons"]
			for i: int in counts.size():
				sums[i] += counts[i]
		if not any:
			continue
		var cells := PackedStringArray([label, str(attempts), "%d%%" % int(round(100.0 * kept / maxi(attempts, 1)))])
		for i: int in columns:
			cells.append("%d%%" % int(round(100.0 * sums[i] / maxi(attempts, 1))))
		lines.append("| " + " | ".join(cells) + " |")
	lines.append("")
	return lines


## The capability table: for every tier and every blueprint that fits the tier's screws, layers
## and cover (also those its skip list leaves out), k levels with that blueprint forced, from
## Generator.CAPABILITY_STREAM. Writes capability.md into out_dir; returns 0.
func _capability(k: int, out_dir: String) -> int:
	var started := Time.get_ticks_msec()
	var lines := PackedStringArray()
	lines.append("# Capability")
	lines.append("")
	lines.append("Generator version %d. For every tier and every blueprint that fits it, %d levels with the blueprint forced (seeds from Generator.CAPABILITY_STREAM), each with the tier's attempt budget. Kept: levels kept of %d. Attempts: the median attempt number of the levels kept. Times are this PC's." % [Generator.GENERATOR_VERSION, k, k])
	lines.append("")
	var summary := PackedStringArray()
	for t: int in range(1, Tuning.tiers.size() + 1):
		var spec := Tuning.tier(t)
		var open := spec.copy()
		open.skip = PackedStringArray()
		lines.append("## Tier %d" % t)
		lines.append("")
		lines.append("| Blueprint | Skipped now | Kept | Attempts (median) | ms (median / worst) | Turned down most by |")
		lines.append("|-|-|-|-|-|-|")
		var never := PackedStringArray()
		var kept_all := 0
		var made_all := 0
		var ms_all := PackedInt32Array()
		for b: int in LevelCatalog.blueprints.size():
			var bp := LevelCatalog.blueprints[b]
			if not LevelCatalog.suits_tier(bp, open):
				continue
			var kept := 0
			var attempts := PackedInt32Array()
			var ms := PackedInt32Array()
			var sums := PackedInt32Array()
			sums.resize(GeneratedLevel.REASONS.size())
			for i: int in k:
				var g := Generator.make_forced(t, b, Seeds.derive(Generator.CAPABILITY_STREAM, t * 1000 + b, i))
				ms.append(g.gen_ms)
				ms_all.append(g.gen_ms)
				if g.level != null:
					kept += 1
					attempts.append(g.attempt + 1)
				var counts := g.reason_counts()
				for j: int in counts.size():
					sums[j] += counts[j]
			attempts.sort()
			ms.sort()
			kept_all += kept
			made_all += k
			if kept == 0:
				never.append(bp.id)
			var top := PackedStringArray()
			for round_i: int in 2:
				var best := -1
				for j: int in sums.size():
					if sums[j] > 0 and (best < 0 or sums[j] > sums[best]):
						best = j
				if best >= 0:
					top.append("%s %d" % [GeneratedLevel.REASONS[best], sums[best]])
					sums[best] = 0
			lines.append("| %s | %s | %d of %d | %s | %d / %d | %s |" % [bp.id, "yes" if spec.skip.has(bp.id) else "", kept, k, str(_median(attempts)) if not attempts.is_empty() else "-", _median(ms), ms[-1], ", ".join(top)])
			print("capability tier %d %s: %d of %d kept, ms median %d" % [t, bp.id, kept, k, _median(ms)])
		ms_all.sort()
		lines.append("")
		lines.append("Tier %d: %d of %d kept; ms median %d, 95th %d, worst %d. Kept none: %s." % [t, kept_all, made_all, _median(ms_all), _pct(ms_all, 0.95), ms_all[-1] if not ms_all.is_empty() else 0, ", ".join(never) if not never.is_empty() else "none"])
		lines.append("")
		summary.append("| %d | %d of %d | %d / %d / %d | %s | %s |" % [t, kept_all, made_all, _median(ms_all), _pct(ms_all, 0.95), ms_all[-1] if not ms_all.is_empty() else 0, ", ".join(never) if not never.is_empty() else "none", ", ".join(spec.skip) if not spec.skip.is_empty() else "none"])
	lines.append("## Summary")
	lines.append("")
	lines.append("| Tier | Kept | ms (median / 95th / worst) | Blueprints that kept none | Skip list now |")
	lines.append("|-|-|-|-|-|")
	lines.append_array(summary)
	lines.append("")
	lines.append("Made in %d s." % ((Time.get_ticks_msec() - started) / 1000))
	var file := FileAccess.open(out_dir.path_join("capability.md"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote %s." % out_dir.path_join("capability.md"))
	return 0


## "3", or "3 to 5" for sorted values that differ.
func _span_text(sorted: PackedInt32Array) -> String:
	return str(sorted[0]) if sorted[0] == sorted[-1] else "%d to %d" % [sorted[0], sorted[-1]]


## A share as a whole percent, or "n/a" for -1 (nothing proven).
func _share_text(share: float) -> String:
	return "%d%%" % int(round(100.0 * share)) if share >= 0.0 else "n/a"


## The median and the 25th to 75th percentile of some shares, as percents, leaving out -1.
func _spread_text(values: Array[float]) -> String:
	var list: Array[float] = []
	for v: float in values:
		if v >= 0.0:
			list.append(v)
	if list.is_empty():
		return "n/a"
	list.sort()
	var parts := PackedStringArray()
	for q: float in [0.5, 0.25, 0.75]:
		parts.append(str(int(round(100.0 * list[mini(list.size() - 1, int(list.size() * q))]))))
	return "%s [%s to %s]" % [parts[0], parts[1], parts[2]]


## The median and the 25th to 75th percentile of sorted whole numbers, or "none".
func _int_spread(sorted: PackedInt32Array) -> String:
	if sorted.is_empty():
		return "none"
	return "%d [%d to %d]" % [_median(sorted), _pct(sorted, 0.25), _pct(sorted, 0.75)]


## The per tier forgiveness table (with the probe option).
func _probe_tiers(rows: Array[Dictionary], opt: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("## Forgiveness and lookahead per tier (Solver.probe, report only)")
	lines.append("")
	lines.append("Winnable after k wrong taps: from the start, a third and two thirds of the way along the level's solution, k wrong taps in a row (a free screw that goes to the tray while another free screw fits a box), %d random sets per point and k, then a search (%d states at most): the share of trials after which the level can still be won, among those proven either way. Per tier: the median level and, in brackets, the 25th to 75th percentile. Novice trap states: states along the solution where the novice's move (the topmost free screw that fits a box) leaves no win, in percent of the states; the delay is how many more taps the novice makes before it is stuck. Random win: the share of careless playouts that win (1 minus trap)." % [opt["probe-trials"], opt["probe-states"]])
	lines.append("")
	lines.append("Novice's point of no return: following the novice from the start, the tap after which no win is left, and the hidden stretch, the taps it makes after that before it is stuck (levels it wins have neither). Peak tray load: the most screws in the tray at once along the level's solution (the tray holds %d)." % Tuning.tray_size)
	lines.append("")
	lines.append("| Tier | Levels | Winnable after 1 wrong tap (%) | After 2 (%) | After 3 (%) | Levels winnable after every single wrong tap tried | Trials not proven / skipped / all | Novice trap states (%) | Levels with a trap | Trap delay in taps (median / most) | Novice wins | Novice taps (median) | Novice's point of no return, tap (median [25th to 75th]) | Hidden stretch, taps (median [25th to 75th]) | Peak tray load (median [least to most]) | Random win (mean) | Probe ms (median / worst) |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	for t: int in range(1, 11):
		var group: Array[Dictionary] = []
		for r: Dictionary in rows:
			if r["tier"] == t and r.has("tol1"):
				group.append(r)
		if group.is_empty():
			continue
		var cols := PackedStringArray()
		for k: int in range(1, ProbeResult.MAX_MISTAKES + 1):
			var values: Array[float] = []
			for r: Dictionary in group:
				values.append(float(r["tol%d" % k]))
			cols.append(_spread_text(values))
		var all_one := 0
		var unknown := 0
		var skipped := 0
		var trials := 0
		var trap_values: Array[float] = []
		var with_trap := 0
		var delays := PackedInt32Array()
		var novice := 0
		var random_win := 0.0
		for r: Dictionary in group:
			all_one += 1 if float(r["tol1"]) >= 1.0 else 0
			unknown += int(r["probe_unknown"])
			skipped += int(r["probe_skipped"])
			trials += int(r["probe_trials"])
			trap_values.append(float(r["trap_share"]))
			with_trap += 1 if int(r["traps"]) > 0 else 0
			delays.append_array(r["trap_delays"])
			novice += 1 if r["novice"] == "win" else 0
			random_win += 1.0 - float(r["trap"])
		delays.sort()
		var taps := _values(group, "novice_taps")
		var ms := _values(group, "probe_ms")
		var peak := _values(group, "peak_tray")
		var no_return := PackedInt32Array()
		var hidden := PackedInt32Array()
		for r: Dictionary in group:
			if int(r["no_return"]) >= 0:
				no_return.append(int(r["no_return"]))
				hidden.append(int(r["hidden"]))
		no_return.sort()
		hidden.sort()
		var delay_text := ("%d / %d" % [delays[delays.size() >> 1], delays[-1]]) if not delays.is_empty() else "none"
		lines.append("| %d | %d | %s | %s | %s | %d | %d / %d / %d | %s | %d | %s | %d (%d%%) | %d | %s | %s | %d [%d to %d] | %.2f | %d / %d |" % [t, group.size(), cols[0], cols[1], cols[2], all_one, unknown, skipped, trials, _spread_text(trap_values), with_trap, delay_text, novice, int(round(100.0 * novice / group.size())), _median(taps), _int_spread(no_return), _int_spread(hidden), _median(peak), peak[0], peak[-1], random_win / group.size(), _median(ms), ms[-1]])
	var ms_all := _values(rows, "probe_ms")
	lines.append("")
	lines.append("Probe time per level on this PC: median %d ms, 95th percentile %d ms, worst %d ms." % [_median(ms_all), _pct(ms_all, 0.95), ms_all[-1]])
	lines.append("")
	lines.append("### Wrong taps against each level's W")
	lines.append("")
	lines.append("W is the tray less the least peak. k wrong taps in a row, then a search, from the start, just before the solution's tray first reaches its peak, and two thirds in: the share of trials still winnable, over the tier's levels (trials proven either way in brackets). Second-half tray: the median of each level's median tray load over its second half.")
	lines.append("")
	lines.append("| Tier | Levels | W (median) | Start: after W / W + 1 | At the peak: after W / W + 1 | Two thirds in: after W / W + 1 | Second-half tray (median) |")
	lines.append("|-|-|-|-|-|-|-|")
	var labels: Array[String] = []
	for t: int in range(1, 11):
		labels.append("tier %d" % t)
	labels.append("daily")
	for band: String in Tuning.BANDS:
		labels.append("relaxed %s" % band)
	for label: String in labels:
		var group: Array[Dictionary] = []
		for r: Dictionary in rows:
			if r["group"] == label and r.has("w_counts"):
				group.append(r)
		if group.is_empty():
			continue
		var sums := PackedInt32Array()
		sums.resize(12)
		for r: Dictionary in group:
			var c: PackedInt32Array = r["w_counts"]
			for i: int in 12:
				sums[i] += c[i]
		var cells := PackedStringArray()
		for point: int in 3:
			cells.append("%s / %s" % [_won_text(sums[point * 4], sums[point * 4 + 1]), _won_text(sums[point * 4 + 2], sums[point * 4 + 3])])
		lines.append("| %s | %d | %d | %s | %s | %s | %d |" % [label, group.size(), _median(_values(group, "w")), cells[0], cells[1], cells[2], _median(_values(group, "half_load"))])
	lines.append("")
	return lines


## The per level forgiveness table (with the probe option).
func _probe_levels(rows: Array[Dictionary]) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("")
	lines.append("## Forgiveness and lookahead per level")
	lines.append("")
	lines.append("Winnable after 1, 2 and 3 wrong taps, over all points, then per point (start ; a third in ; two thirds in). Novice traps: fatal novice moves / novice moves that differ from the solution / states looked at.")
	lines.append("")
	lines.append("| Level | Tier | Blueprint | Winnable after 1 / 2 / 3 wrong taps | Per point | Not proven / skipped / trials | Novice traps | Trap delays | Novice | No return after tap (hidden stretch) | Peak tray load | W | After W / W + 1 wrong taps: start ; peak ; two thirds | Second-half tray | Searches | Probe ms |")
	lines.append("|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|-|")
	for r: Dictionary in rows:
		if not r.has("tol1"):
			continue
		var delays := PackedStringArray()
		for d: int in r["trap_delays"]:
			delays.append(str(d))
		var no_return := ("%d (%d)%s" % [r["no_return"], r["hidden"], " or sooner" if r["no_return_unknown"] else ""]) if int(r["no_return"]) >= 0 else "none"
		var wc: PackedInt32Array = r["w_counts"]
		var w_text := PackedStringArray()
		for point: int in 3:
			w_text.append("%s / %s" % [_won_text(wc[point * 4], wc[point * 4 + 1]), _won_text(wc[point * 4 + 2], wc[point * 4 + 3])])
		lines.append("| %s | %d | %s | %s / %s / %s | %s | %d / %d / %d | %d / %d / %d | %s | %s %d of %d | %s | %d | %d | %s | %d | %d | %d |" % [r["key"], r["tier"], r["blueprint"], _share_text(r["tol1"]), _share_text(r["tol2"]), _share_text(r["tol3"]), r["probe_points"], r["probe_unknown"], r["probe_skipped"], r["probe_trials"], r["traps"], r["trap_differs"], r["trap_states"], ", ".join(delays) if not delays.is_empty() else "none", r["novice"], r["novice_taps"], r["screws"], no_return, r["peak_tray"], r["w"], " ; ".join(w_text), r["half_load"], r["probe_searches"], r["probe_ms"]])
	return lines


func _tier_list(tiers: Array[int]) -> String:
	if tiers.is_empty():
		return "none"
	var parts := PackedStringArray()
	for t: int in tiers:
		parts.append(str(t))
	return ", ".join(parts)


func _values(rows: Array[Dictionary], key: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for r: Dictionary in rows:
		out.append(int(r[key]))
	out.sort()
	return out


func _median(sorted: PackedInt32Array) -> int:
	return sorted[sorted.size() >> 1] if not sorted.is_empty() else 0


func _pct(sorted: PackedInt32Array, p: float) -> int:
	return sorted[mini(sorted.size() - 1, int(sorted.size() * p))] if not sorted.is_empty() else 0


## G5: at the start some free screw fits an open box.
func _first_tap_fits(level: LevelData) -> bool:
	var state := PlayState.start(level)
	for s: int in level.screw_count():
		if state.is_free(s) and state.destination(s).x == PlayState.BOX:
			return true
	return false


## A small picture of the level as it starts: planks back to front, then the screws (covered
## ones paler, with a dark ring).
func _draw(level: LevelData) -> Image:
	var w := LevelData.BOARD_W * SCALE
	var h := LevelData.BOARD_H * SCALE
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("f4ead8"))
	for layer: int in range(4, -1, -1):
		for p: PlankData in level.planks:
			if p.layer == layer:
				_fill(img, [p.outline_xy, p.inner_xy], WOOD[layer])
				_edge(img, p.outline_xy, Color(0.25, 0.15, 0.08))
				if not p.inner_xy.is_empty():
					_edge(img, p.inner_xy, Color(0.25, 0.15, 0.08))
	var all := (1 << level.screw_count()) - 1
	var covered := level.geometry.covered(all)
	for s: int in level.screw_count():
		var c: Color = SCREW_COLORS[level.screw_colors[s] % SCREW_COLORS.size()] if level.has_colors() else Color.GRAY
		var center := level.screw_center(s) * SCALE
		if covered & (1 << s):
			_disc(img, center, 3.5 * SCALE, Color(0.2, 0.2, 0.2))
			_disc(img, center, 2.5 * SCALE, c.lerp(Color.WHITE, 0.55))
		else:
			_disc(img, center, 3.5 * SCALE, Color(0.1, 0.1, 0.1))
			_disc(img, center, 3.0 * SCALE, c)
	return img


## Even-odd scanline fill of a plank (its outline and a ring's hole).
func _fill(img: Image, loops: Array, color: Color) -> void:
	var lo := INF
	var hi := -INF
	for loop: PackedFloat64Array in loops:
		for i: int in loop.size() >> 1:
			lo = minf(lo, loop[2 * i + 1])
			hi = maxf(hi, loop[2 * i + 1])
	for py: int in range(maxi(0, int(lo * SCALE)), mini(img.get_height(), int(hi * SCALE) + 1)):
		var y := (py + 0.5) / SCALE
		var xs := PackedFloat64Array()
		for loop: PackedFloat64Array in loops:
			var n := loop.size() >> 1
			for i: int in n:
				var j := (i + 1) % n
				var y1 := loop[2 * i + 1]
				var y2 := loop[2 * j + 1]
				if (y1 > y) != (y2 > y):
					xs.append(loop[2 * i] + (y - y1) * (loop[2 * j] - loop[2 * i]) / (y2 - y1))
		xs.sort()
		for k: int in range(0, xs.size() - 1, 2):
			for px: int in range(maxi(0, int(xs[k] * SCALE + 0.5)), mini(img.get_width(), int(xs[k + 1] * SCALE + 0.5))):
				img.set_pixel(px, py, color)


func _edge(img: Image, loop: PackedFloat64Array, color: Color) -> void:
	var n := loop.size() >> 1
	for i: int in n:
		var j := (i + 1) % n
		var a := Vector2(loop[2 * i], loop[2 * i + 1]) * SCALE
		var b := Vector2(loop[2 * j], loop[2 * j + 1]) * SCALE
		var steps := int(maxf(1.0, a.distance_to(b)))
		for k: int in steps + 1:
			var p := a.lerp(b, float(k) / steps)
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
				img.set_pixel(int(p.x), int(p.y), color)


func _disc(img: Image, center: Vector2, r: float, color: Color) -> void:
	for py: int in range(maxi(0, int(center.y - r)), mini(img.get_height(), int(center.y + r) + 1)):
		for px: int in range(maxi(0, int(center.x - r)), mini(img.get_width(), int(center.x + r) + 1)):
			if Vector2(px + 0.5, py + 0.5).distance_to(center) <= r:
				img.set_pixel(px, py, color)


## Builds `count` fallback levels per tier and writes src/logic/fallback/tier-NN.json, and as
## many with Relaxed's tray for each tier that needs them, in relaxed-NN.json (a stale
## relaxed-NN.json of a tier that no longer needs one is removed). pools: "all", "tier" or
## "relaxed", which of the two to build. Returns how many pools got no level.
func _write_fallback(count: int, dir: String, pools: String) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	var missing := 0
	for t: int in range(1, Tuning.tiers.size() + 1):
		if pools != "relaxed":
			# Every day draws on the daily tier's pool, so a day can have 2R lower ranked neighbors
			# on it (Generator.stored_pick): with 2R + 1 stored levels one is always left for it.
			var r := maxi(Tuning.recent_blueprints_excluded, 1)
			missing += _write_pool(t, maxi(count, 2 * r + 1) if t == Tuning.daily_tier else count, false, dir.path_join("tier-%02d.json" % t))
		if pools != "tier":
			var path := dir.path_join("relaxed-%02d.json" % t)
			if Generator.needs_relaxed_pool(t):
				missing += _write_pool(t, count, true, path)
			elif FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	return missing


## Builds one pool (Generator.build_fallback) and writes it to path. 1 if it got no level.
func _write_pool(t: int, count: int, relaxed: bool, path: String) -> int:
	var started := Time.get_ticks_msec()
	var list := Generator.build_fallback(t, count, FALLBACK_ATTEMPTS, relaxed)
	var levels := []
	for g: GeneratedLevel in list:
		levels.append({
			"level": g.level.to_dict(),
			"solve": {
				"fewest": g.solve.fewest_tray_uses,
				"states": g.solve.states,
				"novice_won": g.solve.novice_won,
				"novice_taps": g.solve.novice_taps,
				"last_tray_use": g.solve.last_tray_use,
				"peak_tray": g.solve.peak_tray,
				"trap": g.solve.trap,
				"one_ahead": g.solve.one_ahead,
				"digger": g.solve.digger,
				"solution": Array(g.solve.solution),
				"variation": g.variation,
			},
		})
	# One level per line: small, and a changed level shows as one changed line.
	var lines := PackedStringArray()
	for entry: Variant in levels:
		lines.append(JSON.stringify(entry))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"format": 1, "tier": %d, "levels": [\n%s\n]}\n' % [t, ",\n".join(lines)])
	file.close()
	print("fallback tier %d%s: %d levels in %d ms" % [t, " (Relaxed)" if relaxed else "", list.size(), Time.get_ticks_msec() - started])
	return 1 if list.is_empty() else 0


## Writes the golden fingerprints. Refuses if the file already holds this GENERATOR_VERSION:
## changed fingerprints at the same version mean levels changed without a new version.
func _write_golden() -> bool:
	var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_PATH)) if FileAccess.file_exists(GOLDEN_PATH) else null
	if existing is Dictionary and int((existing as Dictionary).get("generator_version", 0)) == Generator.GENERATOR_VERSION:
		print("Not writing %s: it already holds GENERATOR_VERSION %d. Raise the version first if the levels are meant to change." % [GOLDEN_PATH, Generator.GENERATOR_VERSION])
		return false
	var levels := []
	for req: Array in golden_requests():
		var key := LevelPrefetcher.key_for(req[0], req[1], req[2])
		var g: GeneratedLevel
		if req.size() > 3 and req[3] == true:
			# The stored level the request would hand out if it fell back (the pools and the pick).
			g = GeneratedLevel.new()
			Generator._fall_back(Generator.plan_for(req[0], req[1], req[2]), g)
			key = STORED_PREFIX + key
		else:
			g = LevelCatalog.get_level(req[0], req[1], req[2])
		levels.append({"key": key, "fingerprint": g.level.fingerprint(), "tier": g.level.tier, "fell_back": g.fell_back, "pressure": g.pressure})
	var file := FileAccess.open(GOLDEN_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"generator_version": Generator.GENERATOR_VERSION, "levels": levels}, "  ") + "\n")
	file.close()
	print("Wrote %s (%d levels)." % [GOLDEN_PATH, levels.size()])
	return true


## Numbered 9 to 40, a spread of 50 to 160 (five fixed levels, and the first level from 50 of
## each of tiers 7 to 10 they leave out), three dailies, two Relaxed levels per band, and the
## stored levels a few requests would hand out if they fell back (GOLDEN_STORED; marked with a
## fourth entry, true). Since the hints table, no numbered level up to its end falls back, so
## the stored levels are pinned directly.
func golden_requests() -> Array[Array]:
	var out: Array[Array] = []
	for n: int in range(9, 41):
		out.append([LevelData.NUMBERED, n, ""])
	var picked := PackedInt32Array([52, 54, 101, 104, 155])
	for t: int in range(7, 11):
		var covered := false
		for n: int in picked:
			covered = covered or Tuning.tier_for_level(n) == t
		for n: int in range(50, 161):
			if not covered and Tuning.tier_for_level(n) == t:
				picked.append(n)
				covered = true
	picked.sort()
	for n: int in picked:
		out.append([LevelData.NUMBERED, n, ""])
	for d: int in GOLDEN_DAILIES:
		out.append([LevelData.DAILY, d, ""])
	for band: String in ["easy", "medium", "hard"]:
		for i: int in GOLDEN_RELAXED:
			out.append([LevelData.RELAXED, i, band])
	for req: Array in GOLDEN_STORED:
		out.append([req[0], req[1], req[2], true])
	return out


## Each tier's waves coloring settings from the tuning: its plans (dig depths per wave), when
## the first wave may fire, and how often the tray colors come from far down the queue.
func _waves_table() -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("Waves per tier (version 8). First wave: the screws taken before the first wave may fire; \"rule\" is the designer's (at least %d, and a single wave not before a third of the screws)." % Generator.FIRST_WAVE)
	lines.append("")
	lines.append("| Tier | Plans | First wave | Far | Peak floor / ceiling |")
	lines.append("|-|-|-|-|-|")
	for t: int in range(1, Tuning.tiers.size() + 1):
		var spec := Tuning.tier(t)
		var plans := PackedStringArray()
		for depths: PackedInt32Array in spec.waves:
			plans.append(str(Array(depths)))
		lines.append("| %d | %s | %s | %d%% | %d / %s |" % [t, " ".join(plans) if not plans.is_empty() else "none (version 7)", str(spec.first_wave) if spec.first_wave > 0 else "rule", spec.far, spec.peak.x, str(spec.peak_max) if spec.peak_max > 0 else "none"])
	lines.append("")
	return lines


## How a level came, for the per level table.
func _came_text(r: Dictionary) -> String:
	var hint: int = r["hint"]
	match str(r["source"]):
		"hint":
			return "by hint"
		"search":
			return "by search (hint %d not kept)" % hint if hint >= 0 else "by search"
	return "stored (hint: none found)" if hint == LevelHints.NOT_FOUND else "stored"


## [kind, number] for every level the hints table covers: numbered --from (at least the first
## after the tutorial) to --to, then --days dailies from --daily.
func _hint_requests(opt: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	for n: int in range(maxi(int(opt["from"]), Tuning.tutorial_levels + 1), int(opt["to"]) + 1):
		out.append([LevelData.NUMBERED, n])
	var daily: String = opt["daily"]
	if daily != "":
		var parts := daily.split("-")
		var y := parts[0].to_int()
		var m := parts[1].to_int()
		var d := parts[2].to_int()
		for _i: int in opt["days"]:
			out.append([LevelData.DAILY, y * 10000 + m * 100 + d])
			var next := _next_day(y, m, d)
			y = next[0]
			m = next[1]
			d = next[2]
	return out


## --hints: this part's share of the offline search (see the options at the top).
func _hints(opt: Dictionary) -> int:
	var dir: String = opt["out"]
	DirAccess.make_dir_recursive_absolute(dir)
	var budget: int = opt["attempts"]
	var parts: int = maxi(1, int(opt["parts"]))
	var part: int = opt["part"]
	if part < 0 or part >= parts or budget < 1:
		print("--part must be from 0 to --parts - 1, and --attempts at least 1")
		return 1
	var fingerprint := LevelCatalog.data_fingerprint()
	var known: Dictionary = _hint_lines(dir, budget, fingerprint)[0]
	var work := _hint_requests(opt)
	var path := dir.path_join("hints-%d-of-%d.jsonl" % [part, parts])
	var file := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		print("Could not write %s" % path)
		return 1
	file.seek_end()
	var made := 0
	var skipped := 0
	var started := Time.get_ticks_msec()
	for k: int in work.size():
		if k % parts != part:
			continue
		var req: Array = work[k]
		var key := LevelPrefetcher.key_for(req[0], req[1], "")
		if known.has(key):
			skipped += 1
			continue
		var t0 := Time.get_ticks_msec()
		var plan := Generator.plan_for(req[0], req[1], "")
		var hint := Generator.first_kept(plan, budget)
		var ms := Time.get_ticks_msec() - t0
		file.store_line(JSON.stringify({"key": key, "hint": hint, "attempts": budget, "ms": ms, "tier": plan.tier, "generator_version": Generator.GENERATOR_VERSION, "fingerprint": fingerprint}, "", true))
		file.flush()
		made += 1
		print("%s tier %d: %s in %d ms" % [key, plan.tier, "attempt %d" % hint if hint >= 0 else ("none of %d" % budget if hint == LevelHints.NOT_FOUND else "no hint"), ms])
	file.close()
	print("Part %d of %d: %d levels searched, %d already known, in %d s." % [part, parts, made, skipped, (Time.get_ticks_msec() - started) / 1000])
	return 0


## The lines of every .jsonl in dir that hold for this version, data and budget: [key to line,
## problems]. A found hint holds for any budget above it; NOT_FOUND only for a budget at most the
## one it was searched with. A line cut short (a run stopped while writing) is skipped. Two
## lines that hold but disagree are a problem (it should never happen: an attempt is a pure
## function).
func _hint_lines(dir: String, budget: int, fingerprint: String) -> Array:
	var out := {}
	var problems := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return [out, problems]
	var names := Array(DirAccess.get_files_at(dir))
	names.sort()
	for name: String in names:
		if not name.ends_with(".jsonl"):
			continue
		for text: String in FileAccess.get_file_as_string(dir.path_join(name)).split("\n", false):
			var v: Variant = JSON.parse_string(text)
			if not v is Dictionary:
				continue
			var line: Dictionary = v
			if int(line.get("generator_version", -1)) != Generator.GENERATOR_VERSION or str(line.get("fingerprint", "")) != fingerprint:
				continue
			var hint := int(line.get("hint", LevelHints.NONE - 1))
			var searched := int(line.get("attempts", 0))
			if not ((hint >= 0 and hint < budget) or (hint == LevelHints.NOT_FOUND and searched >= budget) or hint == LevelHints.NONE):
				continue
			var key := str(line.get("key", ""))
			if out.has(key) and int((out[key] as Dictionary)["hint"]) != hint:
				problems.append("%s: hints %d and %d" % [key, int((out[key] as Dictionary)["hint"]), hint])
			out[key] = line
	return [out, problems]


## --hints-merge: the table from the parts' lines, and a summary.
func _hints_merge(opt: Dictionary) -> int:
	var dir: String = opt["out"]
	var budget: int = opt["attempts"]
	var fingerprint := LevelCatalog.data_fingerprint()
	var got := _hint_lines(dir, budget, fingerprint)
	var lines: Dictionary = got[0]
	var problems: PackedStringArray = got[1]
	var table := LevelHints.new()
	table.generator_version = Generator.GENERATOR_VERSION
	table.fingerprint = fingerprint
	table.attempts = budget
	var used: Array[Dictionary] = []
	for req: Array in _hint_requests(opt):
		var key := LevelPrefetcher.key_for(req[0], req[1], "")
		if not lines.has(key):
			problems.append("%s: not searched yet" % key)
			continue
		var line: Dictionary = lines[key]
		used.append(line)
		var hint := int(line["hint"])
		if req[0] == LevelData.NUMBERED:
			if table.numbered.is_empty():
				table.numbered_from = req[1]
			table.numbered.append(hint)
		else:
			if table.daily.is_empty():
				table.daily_from = req[1]
			table.daily.append(hint)
	if not problems.is_empty():
		for p: String in problems.slice(0, 20):
			print(p)
		print("%d problems; no table written." % problems.size())
		return 1
	var path: String = opt["hints-file"] if opt["hints-file"] != "" else LevelCatalog.HINTS_PATH
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		print("Could not write %s" % path)
		return 1
	file.store_string(table.to_json())
	file.close()
	var summary := _hints_summary(used, budget)
	var md := FileAccess.open(dir.path_join("hints.md"), FileAccess.WRITE)
	md.store_string("\n".join(summary) + "\n")
	md.close()
	for s: String in summary:
		print(s)
	print("Wrote %s: %d numbered levels from %d, %d dailies from %d." % [path, table.numbered.size(), table.numbered_from, table.daily.size(), table.daily_from])
	return 0


## Tiers in order, then the dailies.
func _group_rank(group: String) -> int:
	return group.trim_prefix("tier ").to_int() if group.begins_with("tier ") else 1000


## Per group (each tier, and the dailies) and in all: levels, attempts the first kept one took
## (the hint plus one; median, 90th percentile, worst), levels with none found within the budget,
## and the seconds each level took to search.
func _hints_summary(used: Array[Dictionary], budget: int) -> PackedStringArray:
	var out := PackedStringArray()
	out.append("# Hints table")
	out.append("")
	out.append("Generator version %d, up to %d attempts per level. Attempts: how many the first kept one took (its index plus one). Seconds: the search per level on this PC, with the other parts running at the same time." % [Generator.GENERATOR_VERSION, budget])
	out.append("")
	out.append("| Group | Levels | Attempts (median / 90th / worst) | None found | Seconds per level (median / 90th / worst) | Seconds in all |")
	out.append("|-|-|-|-|-|-|")
	var groups: Array[String] = []
	for line: Dictionary in used:
		var g := "daily" if str(line["key"]).begins_with("daily") else "tier %d" % int(line.get("tier", 0))
		if not groups.has(g):
			groups.append(g)
	groups.sort_custom(func(a: String, b: String) -> bool: return _group_rank(a) < _group_rank(b))
	groups.append("all")
	for g: String in groups:
		var needed := PackedInt32Array()
		var ms := PackedInt32Array()
		var none := 0
		var count := 0
		for line: Dictionary in used:
			var lg := "daily" if str(line["key"]).begins_with("daily") else "tier %d" % int(line.get("tier", 0))
			if g != "all" and lg != g:
				continue
			count += 1
			ms.append(int(line["ms"]))
			var hint := int(line["hint"])
			if hint >= 0:
				needed.append(hint + 1)
			elif hint == LevelHints.NOT_FOUND:
				none += 1
		needed.sort()
		ms.sort()
		var total := 0
		for m: int in ms:
			total += m
		out.append("| %s | %d | %s | %d | %s | %d |" % [g, count, "%d / %d / %d" % [_median(needed), _pct(needed, 0.9), needed[-1]] if not needed.is_empty() else "-", none, "%.1f / %.1f / %.1f" % [_median(ms) / 1000.0, _pct(ms, 0.9) / 1000.0, ms[-1] / 1000.0] if not ms.is_empty() else "-", total / 1000])
	return out
