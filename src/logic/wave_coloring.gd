# WoodLogic. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name WaveColoring
extends RefCounted
## The waves coloring (generator version 8). It walks one way of taking every screw off the
## board, from the first tap to the last, and gives each screw its color as the walk takes it,
## keeping the boxes, the queue and the tray exactly as the rules do (R12, R18 to R21). So the
## walk is a solution of the level it colors: the level is solvable by construction, and the
## solver still proves it and measures it. Every color count is a multiple of the box size
## (each color fills its boxes), the queue is the one given (G6 is the queue's), and the first
## tap fits an open box (G5): no wave may fire before one screw is taken.
##
## Most taps are flow: a free screw gets the color of an open box. A wave is a squeeze at a
## chosen moment, a dig of a chosen depth d: a set of d screws, each free when taken, goes to the
## tray with colors of boxes still in the queue, and only the screws that set uncovers (its
## targets) may take the open boxes' colors. Every other screw that is free at that moment is
## barred from those colors for good, and so is every screw that a smaller set, or another set
## of d screws, would uncover. So at that moment nothing fits, the player must send the right
## d screws to the tray to find a fit, and every other tray tap wastes a slot. Bars hold for
## the color a screw gets later, in a box or in the tray (unless every tray color left is barred).
##
## When a wave fires. A plan lists the depths, one per wave; wave w may fire once starts[w]
## screws are taken (the generator spreads them through the level). From then on it waits for a
## moment that bites: with F free screws, a dig of d and R tray slots left, a player who sends
## random free screws to the tray finds the dig with a chance of about
## R (R - 1) ... (R - d + 1) / (F (F - 1) ... (F - d + 1)) (bite_permille). The wave fires once
## that chance is at most `aim` (per mille), and at the latest at its deadline (the next wave's
## start, near the end, or when the queue is down to its last box, after which no dig has a
## color to go to the tray with). Only then does the walk search for a dig, so a wave costs one
## search or a few. Before it fires, the walk takes flow taps from free screws outside the dig
## (one whose tap uncovers nothing, if there is one): to fill the fullest open box until the
## targets would close it, and, while the open colors still need more screws than the covered
## screws could give them after the bars (_supplied), to bring an open box closer to full.
##
## When nothing fits outside a wave (every free screw is barred from the open colors), the walk
## digs the shallowest dig it can find (an extra squeeze); if there is none, one free screw waits
## in the tray (a slip); and if the tray is full too, a free screw takes an open color after all
## (a leak): the one that hollows the fewest waves (see hollow), then the one with the fewest
## bars. The generator's measures decide whether the level is wanted.
##
## Every choice comes from the RandomNumberGenerator passed in, every decision is made in whole
## numbers, and screws are walked in id order, so the same inputs give the same colors on every
## phone. Covering is looked up in a table per plank, as the solver does.

## Per size, the most sets of screws a dig search looks at (a count, so the same everywhere).
const MAX_SETS := 2048
## Planks with more holes than this use a slower path for covering (as in the solver).
const TABLE_HOLES := 12
## The last wave's deadline leaves this many screws on the board.
const LAST_DEADLINE_LEFT := 2

## The colors, one per screw, or empty if the walk got stuck (stuck says why).
var colors := PackedInt32Array()
var stuck := ""
## The depth of each planned wave as built, in order (0 for a wave that could not be built).
var built := PackedInt32Array()
## The walk itself: the screws in the order it takes them, a solution of the level (empty if
## stuck). With fired_at, the position where each wave starts (for checks that replay the walk
## to a wave and play from there).
var order := PackedInt32Array()
## The tap (screws taken before it) at which each built wave fired, and its bite in per mille.
var fired_at := PackedInt32Array()
var bites := PackedInt32Array()
## Digs built outside a wave, slips and leaks (see above).
var extra := 0
var slips := 0
var leaks := 0
## Built waves that a leak made hollow: some screw free when the wave fired took one of the
## colors open then, so a player could find a fit there without digging.
var hollow := 0

# The board and its covering tables.
var _g: BoardGeometry
var _n: int
var _small := PackedInt32Array()
var _big := PackedInt32Array()
var _first := PackedInt32Array()
var _low := PackedInt64Array()
var _off := PackedInt32Array()
var _tab := PackedInt64Array()
var _bit_index := {}
# The walk.
var _rng: RandomNumberGenerator
var _queue := PackedInt32Array()
var _slots: int
var _tray: int
var _far: bool
var _on: int
var _q: int
var _taken: int
var _open_color := PackedInt32Array()
var _open_count := PackedInt32Array()
var _total := PackedInt32Array()
var _assigned := PackedInt32Array()
var _tray_count := PackedInt32Array()
var _tray_total: int
var _forbid := PackedInt32Array()
# The last dig search's pick.
var _dig_depth: int
var _dig_set: int
var _dig_targets: int
var _dig_bar: int
var _dig_order := PackedInt32Array()
# Per built wave: the free screws and the open colors when it fired.
var _fire_loose := PackedInt64Array()
var _fire_open := PackedInt64Array()


## Colors a board. queue: the boxes' colors (no color twice in a row). tray: its slots.
## depths and starts: the wave plan and, per wave, the screws taken before it may fire. far:
## tray colors come from boxes late in the queue instead of the next ones. aim: the chance, per
## mille, that a careless player gets through one wave, at or below which a wave fires (1000
## fires each wave as soon as it may).
static func color(g: BoardGeometry, queue: PackedInt32Array, tray: int, depths: PackedInt32Array, starts: PackedInt32Array, far: bool, rng: RandomNumberGenerator, aim: int = 1000) -> WaveColoring:
	var w := WaveColoring.new()
	w._setup(g, queue, tray, far, rng)
	w._walk(depths, starts, aim)
	return w


## The chance, in per mille rounded down, that sending random free screws to the tray finds a
## dig of `depth` screws among `free` free screws with `room` slots: room! / (room - depth)!
## over free! / (free - depth)!, at most 1000. Whole numbers only.
static func bite_permille(free_count: int, depth: int, room: int) -> int:
	if depth > room or depth < 1:
		return 0 if depth > room else 1000
	var top := 1
	var bottom := 1
	for i: int in depth:
		if free_count - i <= 0:
			return 1000
		top *= room - i
		bottom *= free_count - i
	@warning_ignore("integer_division")
	return mini(1000, top * 1000 / bottom)


func _setup(g: BoardGeometry, queue: PackedInt32Array, tray: int, far: bool, rng: RandomNumberGenerator) -> void:
	_g = g
	_n = g.screw_count
	_queue = queue
	_tray = tray
	_far = far
	_rng = rng
	_slots = Tuning.box_slots
	_first.resize(g.plank_count)
	_low.resize(g.plank_count)
	_off.resize(g.plank_count)
	for p: int in g.plank_count:
		var holes := g.plank_holes[p]
		_first[p] = g.plank_first[p]
		if holes > TABLE_HOLES:
			_big.append(p)
			_off[p] = -1
			continue
		_small.append(p)
		_off[p] = _tab.size()
		_low[p] = (1 << holes) - 1
		for m: int in (1 << holes):
			_tab.append(g.pose_cover(p, m << _first[p]))
	for t: int in _n:
		_bit_index[1 << t] = t


func _walk(depths: PackedInt32Array, starts: PackedInt32Array, aim: int) -> void:
	var n := _n
	var boxes := _queue.size()
	var color_count := 0
	for c: int in _queue:
		color_count = maxi(color_count, c + 1)
	_total.resize(color_count)
	_total.fill(0)
	for c: int in _queue:
		_total[c] += _slots
	_assigned.resize(color_count)
	_assigned.fill(0)
	_tray_count.resize(color_count)
	_tray_count.fill(0)
	_tray_total = 0
	_q = 0
	for p: int in Tuning.open_boxes:
		_open_color.append(_queue[_q] if _q < boxes else -1)
		_open_count.append(0)
		_q = mini(_q + 1, boxes)
	var out := PackedInt32Array()
	out.resize(n)
	out.fill(-1)
	colors = out
	_forbid.resize(n)
	_forbid.fill(0)
	_on = (1 << n) - 1
	_taken = 0
	var waves := depths.size()
	var wave := 0
	var pending := PackedInt32Array()
	var pending_at := 0
	while _on != 0:
		var loose := _free(_on)
		# A dig in progress: its screws go to the tray one by one, in an order that can be played.
		if pending_at < pending.size():
			var s := pending[pending_at]
			pending_at += 1
			if loose & (1 << s) == 0 or not _to_tray(s):
				_fail("a dig's screw could not go to the tray")
				return
			continue
		var open_mask := _open_mask()
		if open_mask == 0:
			_fail("no open box")
			return
		var options := 0
		var rest := loose
		while rest != 0:
			var b := rest & -rest
			rest ^= b
			if open_mask & ~_forbid[_bit_index[b]] != 0:
				options |= b
		var from := options
		var fill := false
		var fill_into := -1
		while wave < waves and _taken >= maxi(starts[wave], 1):
			var want := _dig_room(depths[wave])
			if want < 1:
				built.append(0)
				wave += 1
				continue
			var deadline := starts[wave + 1] if wave + 1 < waves else n - LAST_DEADLINE_LEFT
			var bite := bite_permille(_count(loose), want, _tray - _tray_total)
			# The queue's last box is the last chance: a dig needs a box still to come.
			var last_chance := _queue.size() - _q <= 1
			if bite > aim and _taken < deadline and options != 0 and not last_chance:
				break
			if not _find_dig(loose, want, false):
				built.append(0)
				wave += 1
				continue
			var outside := options & ~_dig_set
			var pool := 0
			if _count(_dig_targets) < _need():
				# The targets would not close a box: first fill the fullest box from outside the dig.
				pool = outside
				fill = true
			elif not _supplied(loose, open_mask):
				# A wave now would be hollow (see _supplied): first bring an open box closer to full
				# from outside the dig, so it needs fewer screws; if none can be, it fires anyway.
				fill_into = _box_to_fill(outside)
				if fill_into >= 0:
					pool = _allowed(outside, _open_color[fill_into])
			if pool != 0:
				# With a screw whose tap changes nothing else on the board, if there is one.
				from = pool
				var plain := 0
				rest = pool
				while rest != 0:
					var b := rest & -rest
					rest ^= b
					if _free(_on & ~b) == loose & ~b:
						plain |= b
				if plain != 0:
					from = plain
				break
			fill = false
			_bar(loose, open_mask)
			pending = _dig_order
			pending_at = 0
			built.append(_dig_depth)
			fired_at.append(_taken)
			bites.append(bite_permille(_count(loose), _dig_depth, _tray - _tray_total))
			_fire_loose.append(loose & ~_dig_set)
			_fire_open.append(open_mask)
			wave += 1
			from = -1
			break
		if from == -1:
			continue
		if from == 0:
			# Nothing may take an open color: an extra dig, else a slip, else a leak.
			var want := _dig_room(_tray)
			if want >= 1 and _find_dig(loose, want, true):
				_bar(loose, open_mask)
				pending = _dig_order
				pending_at = 0
				extra += 1
				continue
			if _tray_total < _tray and _tray_color_exists():
				if not _to_tray(_bit_index[_random_bit(loose)]):
					_fail("a slip could not go to the tray")
					return
				slips += 1
				continue
			leaks += 1
			from = _leak(loose, open_mask)
		_flow(from, open_mask, fill, fill_into)
	while built.size() < waves:
		built.append(0)
	if _tray_total != 0:
		_fail("the tray is not empty at the end")
		return
	for c: int in color_count:
		if _assigned[c] != _total[c]:
			_fail("the color counts do not match the boxes")
			return
	for w: int in _fire_loose.size():
		var rest := _fire_loose[w]
		while rest != 0:
			var b := rest & -rest
			rest ^= b
			if _fire_open[w] & (1 << colors[_bit_index[b]]) != 0:
				hollow += 1
				break


## True if a wave fired now (with the dig _find_dig picked) can keep its bars: each open color
## still has to take more screws, and after the bars only screws that are covered now may take
## it; there must be as many of them, not barred from it, as it still needs (one screw serves one
## color). Otherwise the walk would have to lift a bar later (a leak), and a screw free now would
## fit an open box now: the wave would be hollow.
func _supplied(loose: int, open_mask: int) -> bool:
	var barred := (loose | _dig_bar) & ~_dig_set & ~_dig_targets
	var cand := _on & ~loose & ~barred
	var need_all := 0
	for c: int in _total.size():
		if open_mask & (1 << c) == 0:
			continue
		var need := _total[c] - _assigned[c]
		need_all += need
		var have := 0
		var rest := cand
		while rest != 0 and have < need:
			var b := rest & -rest
			rest ^= b
			if _forbid[_bit_index[b]] & (1 << c) == 0:
				have += 1
		if have < need:
			return false
	return need_all <= _count(cand)


## The open box to bring closer to full before a wave: one that can take another screw and still
## not be full, of a color some screw in `pool` may take; the fullest such box, the first on a
## tie. -1 if there is none.
func _box_to_fill(pool: int) -> int:
	var best := -1
	for p: int in _open_color.size():
		var c := _open_color[p]
		if c < 0 or _open_count[p] >= _slots - 1 or _allowed(pool, c) == 0:
			continue
		if best < 0 or _open_count[p] > _open_count[best]:
			best = p
	return best


## The screws of pool that may take color c.
func _allowed(pool: int, c: int) -> int:
	var out := 0
	var rest := pool
	while rest != 0:
		var b := rest & -rest
		rest ^= b
		if _forbid[_bit_index[b]] & (1 << c) == 0:
			out |= b
	return out


## Picks a leak, a free screw that takes an open color after all, and lifts its bar on one such
## color: the pair that hollows the fewest built waves (a wave is hollowed when a screw free at
## its firing takes a color open then), then the screw with the fewest bars, then at random.
## Returns the screw as a bit.
func _leak(loose: int, open_mask: int) -> int:
	var best_cost := 1 << 30
	var picks := PackedInt32Array()
	var rest := loose
	while rest != 0:
		var b := rest & -rest
		rest ^= b
		var s: int = _bit_index[b]
		for c: int in _total.size():
			if open_mask & (1 << c) == 0:
				continue
			var hit := 0
			for w: int in _fire_loose.size():
				if _fire_loose[w] & b != 0 and _fire_open[w] & (1 << c) != 0:
					hit += 1
			var cost := hit * 64 + _count(_forbid[s])
			if cost < best_cost:
				best_cost = cost
				picks.clear()
			if cost == best_cost:
				picks.append(s * 32 + c)
	var pick := picks[_rng.randi_range(0, picks.size() - 1)]
	@warning_ignore("integer_division")
	var leak := pick / 32
	_forbid[leak] &= ~(1 << (pick % 32))
	return 1 << leak


## One flow tap: of the candidate screws, one barred from the most colors (it gets a color while
## one it may take is open), at random among those; into the open box most free screws are
## barred from (it is starved), then the fuller; when filling before a dig, the fullest.
func _flow(from: int, open_mask: int, fill: bool, into: int = -1) -> void:
	var most := -1
	var picks := 0
	var rest := from
	while rest != 0:
		var b := rest & -rest
		rest ^= b
		var bars := _count(_forbid[_bit_index[b]])
		if bars > most:
			most = bars
			picks = 0
		if bars == most:
			picks |= b
	var s: int = _bit_index[_random_bit(picks)]
	var loose := _free(_on)
	var best := into
	var best_key := -1
	for p: int in _open_color.size():
		var c := _open_color[p]
		if into >= 0 or c < 0 or _forbid[s] & (1 << c) != 0:
			continue
		var key := _open_count[p]
		if not fill:
			var starved := 0
			var rest2 := loose
			while rest2 != 0:
				var b := rest2 & -rest2
				rest2 ^= b
				if _forbid[_bit_index[b]] & (1 << c) != 0:
					starved += 1
			key += starved * 8
		if key > best_key:
			best_key = key
			best = p
	var c := _open_color[best]
	# R12: the fullest open box of that color takes it.
	for p: int in _open_color.size():
		if _open_color[p] == c and _open_count[p] > _open_count[best]:
			best = p
	colors[s] = c
	order.append(s)
	_assigned[c] += 1
	_on &= ~(1 << s)
	_taken += 1
	_open_count[best] += 1
	if _open_count[best] < _slots:
		return
	# The box closes; queue boxes arrive and take their tray screws until one is not full.
	_open_color[best] = -1
	_open_count[best] = 0
	while _q < _queue.size():
		var nc := _queue[_q]
		_q += 1
		var take := mini(_tray_count[nc], _slots)
		_tray_count[nc] -= take
		_tray_total -= take
		if take < _slots:
			_open_color[best] = nc
			_open_count[best] = take
			break


## Sends screw s to the tray with a tray color. False if there is no room or no color.
func _to_tray(s: int) -> bool:
	var c := _tray_color(_forbid[s])
	if c < 0 or _tray_total >= _tray:
		return false
	colors[s] = c
	order.append(s)
	_assigned[c] += 1
	_tray_count[c] += 1
	_tray_total += 1
	_on &= ~(1 << s)
	_taken += 1
	return true


## A color for a screw sent to the tray: one with a box still in the queue to take it and no
## open box, and one the screw is not barred from (barred: the bits of `barred`) if there is
## such a color. Near: the one whose box comes soonest; far: the latest; with a one in four
## chance of each next one instead.
func _tray_color(barred: int) -> int:
	var options := PackedInt32Array()
	var allowed := PackedInt32Array()
	for j: int in range(_q, _queue.size()):
		var c := _queue[j]
		if options.has(c) or _assigned[c] >= _total[c] or _is_open(c):
			continue
		options.append(c)
		if barred & (1 << c) == 0:
			allowed.append(c)
	if options.is_empty():
		return -1
	if not allowed.is_empty():
		options = allowed
	if _far:
		options.reverse()
	var i := 0
	while i < options.size() - 1 and _rng.randi_range(0, 3) == 0:
		i += 1
	return options[i]


func _tray_color_exists() -> bool:
	for j: int in range(_q, _queue.size()):
		var c := _queue[j]
		if _assigned[c] < _total[c] and not _is_open(c):
			return true
	return false


func _is_open(c: int) -> bool:
	for p: int in _open_color.size():
		if _open_color[p] == c:
			return true
	return false


## The colors of the open boxes (each has room: a full box closes at once).
func _open_mask() -> int:
	var mask := 0
	for c: int in _open_color:
		if c >= 0:
			mask |= 1 << c
	return mask


## The screws the fullest open box still needs.
func _need() -> int:
	var need := _slots
	for p: int in _open_color.size():
		if _open_color[p] >= 0:
			need = mini(need, _slots - _open_count[p])
	return need


## How deep a dig can be now, up to depth: the tray's room, and the screws the boxes still to
## come can take from the tray in colors that are not open.
func _dig_room(depth: int) -> int:
	var room := mini(depth, _tray - _tray_total)
	var capacity := 0
	for c: int in _total.size():
		if not _is_open(c):
			capacity += _total[c] - _assigned[c]
	return mini(room, capacity)


## Bars the free screws, and those _find_dig names, from the open colors, all but the dig's own.
func _bar(loose: int, open_mask: int) -> void:
	var rest := (loose | _dig_bar) & ~_dig_set & ~_dig_targets
	while rest != 0:
		var b := rest & -rest
		rest ^= b
		var s: int = _bit_index[b]
		_forbid[s] |= open_mask


## Searches the sets of at most `want` screws that can go to the tray one after another (each
## free when taken), breadth first, each set once (the board it leaves is the key), and picks a
## dig: at the deepest size (the shallowest with shallow_first) at which some set uncovers screws
## that no smaller set uncovers (its targets), a random such set, preferring one whose targets
## would close the fullest open box. Sets the _dig fields; false if there is none. The set's order
## is rebuilt from each set's parent, so no set keeps a list of its own.
func _find_dig(loose: int, want: int, shallow_first: bool) -> bool:
	var level_masks: Array[PackedInt64Array] = []
	var level_parent: Array[PackedInt32Array] = []
	var level_screw: Array[PackedInt32Array] = []
	var level_fresh: Array[PackedInt64Array] = []
	var reach := PackedInt64Array()
	var prev_masks := PackedInt64Array([_on])
	var prev_free := PackedInt64Array([loose])
	for k: int in range(1, want + 1):
		var masks := PackedInt64Array()
		var parent := PackedInt32Array()
		var screws := PackedInt32Array()
		var fresh := PackedInt64Array()
		var frees := PackedInt64Array()
		var index := {}
		var union := 0
		for i: int in prev_masks.size():
			var f := prev_free[i]
			while f != 0 and masks.size() < MAX_SETS:
				var b := f & -f
				f ^= b
				var m := prev_masks[i] & ~b
				if index.has(m):
					continue
				index[m] = masks.size()
				var now_free := _free(m)
				masks.append(m)
				parent.append(i)
				screws.append(_bit_index[b])
				var fr := now_free & ~loose
				fresh.append(fr)
				frees.append(now_free)
				union |= fr
		if masks.is_empty():
			break
		level_masks.append(masks)
		level_parent.append(parent)
		level_screw.append(screws)
		level_fresh.append(fresh)
		reach.append(union)
		prev_masks = masks
		prev_free = frees
	var need := _need()
	var sizes := range(level_masks.size(), 0, -1)
	if shallow_first:
		sizes.reverse()
	for k: int in sizes:
		var shallow := 0
		for j: int in k - 1:
			shallow |= reach[j]
		var fresh := level_fresh[k - 1]
		var good := PackedInt32Array()
		var rich := PackedInt32Array()
		for i: int in fresh.size():
			var targets := fresh[i] & ~shallow
			if targets != 0:
				good.append(i)
				if _count(targets) >= need:
					rich.append(i)
		if good.is_empty():
			continue
		var picks := rich if not rich.is_empty() else good
		var pick := picks[_rng.randi_range(0, picks.size() - 1)]
		_dig_depth = k
		_dig_set = _on & ~level_masks[k - 1][pick]
		_dig_targets = fresh[pick] & ~shallow
		# Barred with the free screws: what a smaller set uncovers, and what another set of this
		# size uncovers (so neither a shorter nor another dig as deep opens a fit).
		_dig_bar = shallow | reach[k - 1]
		_dig_order.resize(k)
		var at := pick
		for j: int in range(k - 1, -1, -1):
			_dig_order[j] = level_screw[j][at]
			at = level_parent[j][at]
		return true
	return false


## The free screws among those on the board (R7, R10), by the covering tables.
func _free(on: int) -> int:
	var cover := 0
	for p: int in _small:
		cover |= _tab[_off[p] + ((on >> _first[p]) & _low[p])]
	for p: int in _big:
		cover |= _g.pose_cover(p, on & _g.plank_mask[p])
	return on & ~cover


## A random set bit of mask (not 0), each equally likely.
func _random_bit(mask: int) -> int:
	var k := _rng.randi_range(0, _count(mask) - 1)
	var rest := mask
	while k > 0:
		rest &= rest - 1
		k -= 1
	return rest & -rest


static func _count(mask: int) -> int:
	var c := 0
	while mask != 0:
		mask &= mask - 1
		c += 1
	return c


func _fail(why: String) -> void:
	stuck = why
	colors = PackedInt32Array()
	order = PackedInt32Array()
