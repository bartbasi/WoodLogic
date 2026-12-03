# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CarelessBot
extends Bot
## The careless test player of GDD 6.9.1, played through the public API only: a random free
## screw that fits an open box if there is one, otherwise a random free screw, which goes to the
## tray. The game ends when it wins or when R23 holds (the tray is full and nothing fits).

var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 1) -> void:
	bot_name = "careless"
	tap_ms = 1500
	rng.seed = seed_value


func pick(session: BotSession) -> int:
	var free := Bot.free_screws(session)
	if free.is_empty():
		return -1
	var fits := fitting(session.state, free)
	var from := fits if not fits.is_empty() else free
	return from[rng.randi_range(0, from.size() - 1)]


## The screws among `free` that fit an open box with room (R12).
static func fitting(state: PlayState, free: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for s: int in free:
		if state.destination(s).x == PlayState.BOX:
			out.append(s)
	return out
