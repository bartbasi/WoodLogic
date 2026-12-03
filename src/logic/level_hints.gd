# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name LevelHints
extends RefCounted
## The hints table (generator version 8): for numbered levels and dailies, the index of the first
## attempt Generator.attempt keeps, found offline with a far larger budget than a phone has
## (tools/levels --hints). Generator.make then makes that one attempt and judges it in full,
## exactly as a search would. Read-only once parsed.
##
## The file is compact JSON with these keys, in this order:
##   generator_version  the GENERATOR_VERSION the hints were found with
##   fingerprint        LevelCatalog.data_fingerprint() of the tuning and blueprints they were
##                      found with (an attempt depends on nothing else but the code, which the
##                      version covers)
##   attempts           the offline budget per level (for reports)
##   numbered_from      the first numbered level with a hint
##   numbered           one hint per level from numbered_from on
##   daily_from         the first daily's date as yyyymmdd
##   daily              one hint per day from daily_from on
## A hint is the attempt index (0 or more), NOT_FOUND (-1: no attempt within the budget was
## kept, so the level is the stored one), or NONE (-2: no hint, the level is searched for as if
## there were no table; for a tier without waves).

const NONE := -2
const NOT_FOUND := -1
## Hints above this are taken as a broken file.
const MAX_HINT := 1000000

var generator_version: int = 0
var fingerprint: String = ""
var attempts: int = 0
var numbered_from: int = 0
var numbered := PackedInt32Array()
var daily_from: int = 0
var daily := PackedInt32Array()


## The hint this table holds for (kind, number), NONE if it holds none. number is the level
## number or the date as yyyymmdd. Says nothing about whether the table matches the data (see
## LevelCatalog.hint_for).
func hint(kind: int, number: int) -> int:
	if kind == LevelData.NUMBERED:
		var i := number - numbered_from
		return numbered[i] if i >= 0 and i < numbered.size() else NONE
	if kind == LevelData.DAILY and daily_from > 0 and not daily.is_empty():
		@warning_ignore("integer_division")
		var i := Seeds.day_number(number / 10000, (number / 100) % 100, number % 100) - _day(daily_from)
		return daily[i] if i >= 0 and i < daily.size() else NONE
	return NONE


## The table as the compact JSON text of the file (keys in the order above, no spaces).
func to_json() -> String:
	return "{\"generator_version\":%d,\"fingerprint\":\"%s\",\"attempts\":%d,\"numbered_from\":%d,\"numbered\":[%s],\"daily_from\":%d,\"daily\":[%s]}\n" % [generator_version, fingerprint, attempts, numbered_from, _join(numbered), daily_from, _join(daily)]


## Reads a table from its file's text, or null (with the reasons in errors) if it is broken. It
## does not check the version or the fingerprint (see LevelCatalog.hint_for).
static func parse(text: String, errors: PackedStringArray) -> LevelHints:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		errors.append("the hints file is not a JSON object")
		return null
	var d: Dictionary = json.data
	var keys: Array[String] = ["generator_version", "fingerprint", "attempts", "numbered_from", "numbered", "daily_from", "daily"]
	for k: String in keys:
		if not d.has(k):
			errors.append("the hints file has no \"%s\"" % k)
	for k: Variant in d:
		if not keys.has(str(k)):
			errors.append("the hints file has an unknown key \"%s\"" % str(k))
	if not errors.is_empty():
		return null
	var t := LevelHints.new()
	t.generator_version = _whole(d["generator_version"], 0, MAX_HINT, "generator_version", errors)
	t.attempts = _whole(d["attempts"], 0, MAX_HINT, "attempts", errors)
	t.numbered_from = _whole(d["numbered_from"], 0, MAX_HINT, "numbered_from", errors)
	t.daily_from = _whole(d["daily_from"], 0, 99991231, "daily_from", errors)
	if d["fingerprint"] is String:
		t.fingerprint = d["fingerprint"]
	else:
		errors.append("the hints file's fingerprint is not text")
	t.numbered = _hints(d["numbered"], "numbered", errors)
	t.daily = _hints(d["daily"], "daily", errors)
	@warning_ignore("integer_division")
	var month := (t.daily_from / 100) % 100
	if t.daily_from > 0 and (t.daily_from % 100 < 1 or t.daily_from % 100 > 31 or month < 1 or month > 12):
		errors.append("the hints file's daily_from is not a date")
	return t if errors.is_empty() else null


static func _whole(v: Variant, low: int, high: int, what: String, errors: PackedStringArray) -> int:
	if not (v is float or v is int) or float(v) != floorf(float(v)) or float(v) < low or float(v) > high:
		errors.append("the hints file's %s is not a whole number from %d to %d" % [what, low, high])
		return 0
	return int(v)


static func _hints(v: Variant, what: String, errors: PackedStringArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not v is Array:
		errors.append("the hints file's %s is not a list" % what)
		return out
	for h: Variant in v as Array:
		out.append(_whole(h, NONE, MAX_HINT, what + " hint", errors))
	return out


static func _day(date: int) -> int:
	@warning_ignore("integer_division")
	return Seeds.day_number(date / 10000, (date / 100) % 100, date % 100)


static func _join(values: PackedInt32Array) -> String:
	var parts := PackedStringArray()
	for v: int in values:
		parts.append(str(v))
	return ",".join(parts)
