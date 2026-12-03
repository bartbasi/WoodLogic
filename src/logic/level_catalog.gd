# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name LevelCatalog
extends RefCounted
## Everything levels are made from (docs/ARCHITECTURE.md 4.4): the tuning numbers, the
## blueprints, the tutorial levels and the fallback levels. load_all() reads them once, on the
## main thread at startup; after that they are read-only, so worker threads may read them
## freely. get_level() is what the app flow (through LevelPrefetcher) asks for.

const BLUEPRINT_DIR := "res://data/blueprints"
const TUTORIAL_DIR := "res://data/tutorial"
const FALLBACK_DIR := "res://src/logic/fallback"
## The hints table (see LevelHints and hint_for). A missing file is no error: every level is then
## searched for on the phone.
const HINTS_PATH := "res://src/logic/hints.json"
## See suits_tier.
const COVER_PER_TRAY_USE := 2
## States for solving a tutorial level (they are tiny).
const TUTORIAL_STATES := 100000

static var _loaded := false
## What the first load_all() returned; later calls return it again.
static var _load_ok := false
## Blueprints sorted by id.
static var blueprints: Array[LevelData] = []
## Tutorial level n at index n - 1.
static var tutorials: Array[LevelData] = []
## Per tier (index tier - 1): the blueprints (indices) that suit it as authored, by id.
static var suits: Array[PackedInt32Array] = []
## The numbered levels' schedule of blueprints (Generator.numbered_schedule): [first level,
## first level of the repeating part, blueprints].
static var numbered_schedule: Array = []
## The daily's blueprints: those that suit the daily tier, topped up (if there are fewer than
## Tuning.recent_blueprints_excluded + 1, which G7 needs for a one a day cycle) with the
## most covered blueprints whose screws and layers suit the tier.
static var daily_pool := PackedInt32Array()
## Per Relaxed band: its schedule of [blueprints, tiers] (Generator.relaxed_schedule).
static var relaxed_schedule := {}
## Per tier (index tier - 1): stored fallback levels, each with its stored solve, made with
## the tier's tray.
static var fallback: Array[Array] = []
## Per tier (index tier - 1): stored fallback levels made with Relaxed's tray, for Relaxed levels
## of a tier whose own tray is another (see Generator.stored_pool). Empty for the other tiers.
static var relaxed_fallback: Array[Array] = []
## The MD5 of the blueprints' data, by file name in order (see data_fingerprint).
static var blueprint_hash: String = ""
## The hints table, or null (see hint_for), and what became of the last load_hints.
static var hints: LevelHints = null
static var hints_status: String = "none"


static func is_loaded() -> bool:
	return _loaded


## Reads tuning, blueprints, tutorial levels and fallback levels. Main thread only, once at
## startup; later calls do nothing and return the first call's answer. Logs and returns false
## if anything is broken; what did load stays usable. tuning_path is for tools/levels (a
## tuning file to try out); the game and the tests load data/tuning.json.
static func load_all(tuning_path: String = Tuning.PATH) -> bool:
	if _loaded:
		return _load_ok
	var ok := Tuning.load_file(tuning_path)
	blueprints.clear()
	var hashes := PackedStringArray()
	for path: String in json_files(BLUEPRINT_DIR):
		var text := read_text(path)
		hashes.append("%s:%s" % [path.get_file(), Tuning.canonical_md5(JSON.parse_string(text))])
		var level := LevelData.from_json(text)
		if level == null or level.kind != LevelData.BLUEPRINT:
			push_error("blueprint %s could not be read" % path)
			ok = false
			continue
		blueprints.append(level)
	tutorials.clear()
	for n: int in range(1, Tuning.tutorial_levels + 1):
		var path := TUTORIAL_DIR.path_join("tutorial-%d.json" % n)
		var level := LevelData.from_json(read_text(path))
		if level == null or level.kind != LevelData.TUTORIAL:
			push_error("tutorial level %s could not be read" % path)
			ok = false
			continue
		tutorials.append(level)
	blueprint_hash = "\n".join(hashes).md5_text()
	if not reload_fallback():
		ok = false
	load_hints()
	_sort_blueprints()
	numbered_schedule = Generator.numbered_schedule()
	if (numbered_schedule[2] as PackedInt32Array).is_empty():
		push_error("no schedule for the numbered levels (too few blueprints for G7)")
		ok = false
	relaxed_schedule.clear()
	for band: String in Tuning.BANDS:
		relaxed_schedule[band] = Generator.relaxed_schedule(band)
		if (relaxed_schedule[band][0] as PackedInt32Array).is_empty():
			push_error("no Relaxed schedule for the %s band (too few blueprints for G7)" % band)
			ok = false
	_loaded = true
	_load_ok = ok
	return ok


## The level for (kind, number, band): the tutorial file for numbered levels 1 to
## Tuning.tutorial_levels, otherwise the generator. Safe on a worker thread after load_all().
## stop: see Generator.make; a level asked to stop before it starts comes back stopped at once.
static func get_level(kind: int, number: int, band: String, stop: GenerationStop = null) -> GeneratedLevel:
	if not _loaded:
		push_error("LevelCatalog.get_level before load_all")
		return null
	if stop != null and stop.is_requested():
		var stopped := GeneratedLevel.new()
		stopped.stopped = true
		return stopped
	if kind == LevelData.NUMBERED and number >= 1 and number <= tutorials.size():
		var started := Time.get_ticks_usec()
		var out := GeneratedLevel.new()
		out.level = tutorials[number - 1]
		out.solve = Solver.solve(out.level, TUTORIAL_STATES)
		out.attempts = 1
		@warning_ignore("integer_division")
		out.gen_ms = (Time.get_ticks_usec() - started) / 1000
		return out
	return Generator.make(kind, number, band, stop)


## Reads the hints table from path (tools/levels and the tests may load another; null clears
## it). Main thread only, with no level being made. A table that is missing or broken is not
## used; one made with another version or other data is kept but never used (see hint_for).
## Returns hints_status: "none", "loaded", "stale: ..." or "broken: ...". Quiet: a stale or
## broken table only costs time, never a level.
static func load_hints(path: String = HINTS_PATH) -> String:
	hints = null
	var text := read_text(path) if path != "" else ""
	if text == "":
		hints_status = "none"
		return hints_status
	var errors := PackedStringArray()
	hints = LevelHints.parse(text, errors)
	if hints == null:
		hints_status = "broken: " + "; ".join(errors)
		return hints_status
	hints_status = _hints_check(hints)
	return hints_status


## "loaded" if a table matches this generator and the data loaded now, else why not.
static func _hints_check(t: LevelHints) -> String:
	if t.generator_version != Generator.GENERATOR_VERSION:
		return "stale: made for generator version %d, this is %d" % [t.generator_version, Generator.GENERATOR_VERSION]
	if t.fingerprint != data_fingerprint():
		return "stale: made with other tuning or blueprint data"
	return "loaded"


## What every attempt depends on besides the code (which GENERATOR_VERSION covers): the tuning
## loaded now and the blueprints, as one MD5. Safe on a worker thread.
static func data_fingerprint() -> String:
	return (Tuning.data_hash + ":" + blueprint_hash).md5_text()


## The hint for a numbered level or a daily (see LevelHints), or LevelHints.NONE when there is no
## table, the table was made for another version or other data (checked on every call, so a test
## that loads another tuning file never meets a stale hint), or it holds none for this level.
## Safe on a worker thread.
static func hint_for(kind: int, number: int) -> int:
	var t := hints
	if t == null or t.generator_version != Generator.GENERATOR_VERSION or t.fingerprint != data_fingerprint():
		return LevelHints.NONE
	return t.hint(kind, number)


## The index of a blueprint by id, or -1.
static func blueprint_index(id: String) -> int:
	for i: int in blueprints.size():
		if blueprints[i].id == id:
			return i
	return -1


## The .json files in a folder, sorted by name. In an exported build a file can show up as
## name.json.remap; it is listed under its own name.
static func json_files(dir: String) -> PackedStringArray:
	var names := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return names
	for file: String in DirAccess.get_files_at(dir):
		var name := file.trim_suffix(".remap")
		if name.ends_with(".json") and not names.has(name):
			names.append(name)
	names.sort()
	var out := PackedStringArray()
	for name: String in names:
		out.append(dir.path_join(name))
	return out


## The text of a data file. If an export turned it into a JSON resource, its data as text.
static func read_text(path: String) -> String:
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	if ResourceLoader.exists(path):
		var res := load(path) as JSON
		if res != null:
			return JSON.stringify(res.data)
	return ""


## Reads the fallback files again (for tools/levels after it writes them). Main thread only,
## with no level being made. False (and logged) if a file is broken.
static func reload_fallback(dir: String = FALLBACK_DIR) -> bool:
	var errors := PackedStringArray()
	var ok := read_fallback(dir, errors)
	for e: String in errors:
		push_error(e)
	return ok


## Fallback files: src/logic/fallback/tier-<t>.json (into fallback) and relaxed-<t>.json (into
## relaxed_fallback), each
## {"format": 1, "tier": t, "levels": [{"level": {...}, "solve": {...}}, ...]}, where solve
## holds fewest, states, novice_won, novice_taps, last_tray_use, peak_tray, trap, solution and
## variation, and from version 8 one_ahead and digger when measured (see SolveResult). Each
## level carries its own tray. Replaces the
## loaded fallback levels with the folder's. False if any file is broken (its problems go in
## errors, quietly); the good files still load.
static func read_fallback(dir: String, errors: PackedStringArray) -> bool:
	var ok := true
	fallback.clear()
	relaxed_fallback.clear()
	for t: int in Tuning.tiers.size():
		fallback.append([])
		relaxed_fallback.append([])
	for path: String in json_files(dir):
		var file_errors := PackedStringArray()
		var list := parse_fallback(read_text(path), file_errors)
		for g: GeneratedLevel in list:
			if g.level.tier < 1 or g.level.tier > fallback.size():
				file_errors.append("%s has tier %d" % [g.level.id, g.level.tier])
		if not file_errors.is_empty():
			errors.append("fallback file %s: %s" % [path, "; ".join(file_errors)])
			ok = false
			continue
		var into := relaxed_fallback if path.get_file().begins_with("relaxed-") else fallback
		for g: GeneratedLevel in list:
			into[g.level.tier - 1].append(g)
	return ok


## Reads a fallback file. Quiet: problems go in errors.
static func parse_fallback(text: String, errors: PackedStringArray) -> Array[GeneratedLevel]:
	var out: Array[GeneratedLevel] = []
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		errors.append("not a JSON object")
		return out
	var d: Dictionary = json.data
	var levels: Variant = d.get("levels")
	if not (d.get("format") is float and float(d.get("format")) == 1.0 and levels is Array and d.get("tier") is float):
		errors.append("format 1 with a tier and a list of levels expected")
		return out
	var file_tier := int(d["tier"])
	for item: Variant in levels:
		if not (item is Dictionary and (item as Dictionary).get("level") is Dictionary and (item as Dictionary).get("solve") is Dictionary):
			errors.append("each entry needs level and solve")
			return out
		var level := LevelData.from_dict((item as Dictionary)["level"], errors)
		var s: Dictionary = (item as Dictionary)["solve"]
		if level == null:
			return out
		var r := SolveResult.new()
		r.solved = true
		r.complete = true
		r.fewest_tray_uses = PlankData.read_int(s, "fewest", 0, 20, "solve", errors)
		r.states = PlankData.read_int(s, "states", 0, 100000000, "solve", errors)
		r.novice_won = s.get("novice_won") == true
		r.novice_taps = PlankData.read_int(s, "novice_taps", 0, BoardGeometry.MAX_SCREWS, "solve", errors)
		r.last_tray_use = PlankData.read_int(s, "last_tray_use", 0, BoardGeometry.MAX_SCREWS, "solve", errors)
		r.peak_tray = PlankData.read_int(s, "peak_tray", 0, LevelData.MAX_TRAY, "solve", errors)
		r.trap = float(s.get("trap", 0.0)) if (s.get("trap") is float or s.get("trap") is int) else 0.0
		# The test players' shares (version 8), -1 when not stored.
		r.one_ahead = _share(s.get("one_ahead", -1.0))
		r.digger = _share(s.get("digger", -1.0))
		var solution: Variant = s.get("solution")
		if solution is Array:
			for v: Variant in solution:
				r.solution.append(int(v) if (v is float or v is int) else -1)
		if r.solution.size() != level.screw_count():
			errors.append("the stored solution must have one tap per screw")
		if not errors.is_empty():
			return out
		if level.tier != file_tier:
			errors.append("%s has tier %d in a tier %d file" % [level.id, level.tier, file_tier])
			return out
		var g := GeneratedLevel.new()
		g.level = level
		g.solve = r
		g.variation = str(s.get("variation", ""))
		out.append(g)
	return out


## A stored share from 0 to 1, or -1.0 (not measured) for anything else.
static func _share(v: Variant) -> float:
	if (v is float or v is int) and float(v) >= 0.0 and float(v) <= 1.0:
		return float(v)
	return -1.0


## Which blueprints suit which tier, and the daily's pool. Deterministic: it depends only on
## the blueprints (sorted by id) and the tuning.
static func _sort_blueprints() -> void:
	blueprints.sort_custom(func(a: LevelData, b: LevelData) -> bool: return a.id < b.id)
	suits.clear()
	for t: Tuning.TierSpec in Tuning.tiers:
		var list := PackedInt32Array()
		for i: int in blueprints.size():
			if suits_tier(blueprints[i], t):
				list.append(i)
		suits.append(list)
	daily_pool = suits[Tuning.daily_tier - 1].duplicate()
	var extra: Array[int] = []
	var spec := Tuning.tier(Tuning.daily_tier)
	for i: int in blueprints.size():
		var bp := blueprints[i]
		var n := bp.screw_count()
		if not daily_pool.has(i) and n >= spec.screws.x and n <= spec.screws.y and bp.layer_count() >= spec.layers.x and bp.layer_count() <= spec.layers.y and not spec.skip.has(bp.id):
			extra.append(i)
	extra.sort_custom(func(a: int, b: int) -> bool:
		var ca := covered_at_start(blueprints[a])
		var cb := covered_at_start(blueprints[b])
		return ca > cb if ca != cb else a < b)
	for i: int in extra:
		if daily_pool.size() <= Tuning.recent_blueprints_excluded:
			daily_pool.append(i)
	daily_pool.sort()


## A blueprint suits a tier when the tier does not skip it (its "skip" list in the tuning),
## its screws and layers as authored are in the tier's ranges, and, for a tier that needs tray
## uses, enough of its screws are covered at the start to make them: at least
## COVER_PER_TRAY_USE times the tier's fewest tray uses, plus one. (A board with nothing covered
## never needs the tray, whatever its colors: every screw can be taken in queue order.)
static func suits_tier(bp: LevelData, t: Tuning.TierSpec) -> bool:
	var n := bp.screw_count()
	var layers := bp.layer_count()
	if n < t.screws.x or n > t.screws.y or layers < t.layers.x or layers > t.layers.y or t.skip.has(bp.id):
		return false
	return t.tray_uses.x == 0 or covered_at_start(bp) >= COVER_PER_TRAY_USE * t.tray_uses.x + 1


## How many screws are covered at the start.
static func covered_at_start(bp: LevelData) -> int:
	var all := (1 << bp.screw_count()) - 1
	var covered := bp.geometry.covered(all)
	var count := 0
	for s: int in bp.screw_count():
		if covered & (1 << s):
			count += 1
	return count
