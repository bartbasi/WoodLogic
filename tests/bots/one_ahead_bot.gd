# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name OneAheadBot
extends Bot
## The one ahead test player of GDD 6.9.1, played through the public API only: a random fitting
## screw if there is one; otherwise the tray tap after which the most free screws fit an open
## box (ties: the most screws newly free, then random). It looks ahead on a private copy of the
## game, rebuilt from the taps it has made (tap, look, undo), so the game it plays is never touched.

var rng := RandomNumberGenerator.new()
var _history := PackedInt32Array()


func _init(seed_value: int = 1) -> void:
	bot_name = "one ahead"
	tap_ms = 2000
	rng.seed = seed_value


func pick(session: BotSession) -> int:
	var free := Bot.free_screws(session)
	if free.is_empty():
		return -1
	var fits := CarelessBot.fitting(session.state, free)
	var choice := -1
	if not fits.is_empty():
		choice = fits[rng.randi_range(0, fits.size() - 1)]
	else:
		choice = _best_tray_tap(session, free)
	if choice >= 0:
		_history.append(choice)
	return choice


## The free screw whose tap to the tray leaves the most free screws that fit an open box.
func _best_tray_tap(session: BotSession, free: PackedInt32Array) -> int:
	var sim := PlayState.start(session.level)
	for s: int in _history:
		sim.tap(s)
	var was_free := {}
	for s: int in free:
		was_free[s] = true
	var best := PackedInt32Array()
	var best_key := Vector2i(-1, -1)
	for s: int in free:
		if not sim.tap(s).ok:
			continue
		var fit_count := 0
		var newly := 0
		for t: int in session.level.screw_count():
			if not sim.is_free(t):
				continue
			if not was_free.has(t):
				newly += 1
			if sim.destination(t).x == PlayState.BOX:
				fit_count += 1
		sim.undo()
		var key := Vector2i(fit_count, newly)
		if key.x > best_key.x or (key.x == best_key.x and key.y > best_key.y):
			best_key = key
			best = PackedInt32Array([s])
		elif key == best_key:
			best.append(s)
	if best.is_empty():
		return free[rng.randi_range(0, free.size() - 1)]
	return best[rng.randi_range(0, best.size() - 1)]
