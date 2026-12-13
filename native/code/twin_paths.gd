extends RefCounted

## Planar navigation for the Twin Lights. Coordinates are (world x, world z).
## A 28 cm inset on each face keeps both feet inside the deck at the corners.
const _LIMIT := Vector2(24.72, 10.22)
const _BANK := Vector2(14.78, 2.98)
const _OUTER := Vector2(7.33, 10.67)
const _MIDDLE := Vector2(1.67, 0.0)
const _N := 16
const _GAPS := [
	Vector2(-24.72, -14.78), Vector2(-10.67, -7.33),
	Vector2(-1.67, 1.67), Vector2(7.33, 10.67), Vector2(14.78, 24.72)
]
static var _corners := PackedVector2Array()
static var _cost := PackedFloat64Array()
static var _hop := PackedInt32Array()

static func _channel(x: float) -> int:
	var ax := absf(x)
	if ax <= _MIDDLE.x: return 2
	if ax >= _BANK.x: return 0 if x < 0 else 4
	if ax >= _OUTER.x and ax <= _OUTER.y: return 1 if x < 0 else 3
	return -1

static func inside(p: Vector2) -> bool:
	return absf(p.x) <= _LIMIT.x and absf(p.y) <= _LIMIT.y and (
		absf(p.y) >= _BANK.y or _channel(p.x) >= 0)

static func clamp_point(p: Vector2) -> Vector2:
	p = p.clamp(-_LIMIT, _LIMIT)
	if absf(p.y) >= _BANK.y or _channel(p.x) >= 0: return p
	var ax := absf(p.x)
	var left := _MIDDLE.x if ax < _OUTER.x else _OUTER.y
	var right := _OUTER.x if ax < _OUTER.x else _BANK.x
	var edge := left if ax - left < right - ax else right
	if absf(edge - ax) < _BANK.y - absf(p.y):
		p.x = signf(p.x) * edge
	else:
		p.y = -_BANK.y if p.y < 0 else _BANK.y
	return p

## The part of a line inside the water band must fit a single crossing.
static func _clear(p: Vector2, q: Vector2) -> bool:
	if minf(p.y, q.y) >= _BANK.y or maxf(p.y, q.y) <= -_BANK.y: return true
	var a := p.x
	var b := q.x
	if absf(p.y) > _BANK.y:
		a += (q.x - p.x) * ((signf(p.y) * _BANK.y - p.y) / (q.y - p.y))
	if absf(q.y) > _BANK.y:
		b += (p.x - q.x) * ((signf(q.y) * _BANK.y - q.y) / (p.y - q.y))
	var c := _channel(a)
	return c >= 0 and c == _channel(b)

## Static visibility graph. A taut route can only bend at a water corner.
## Resolve corner-to-corner travel once, irrespective of how many units spawn.
static func _static_init() -> void:
	for side in [-_BANK.y, _BANK.y]:
		for i in 4:
			_corners.append(Vector2(_GAPS[i].y, side))
			_corners.append(Vector2(_GAPS[i + 1].x, side))
	for i in _N:
		for j in _N:
			var a := _corners[i]
			var b := _corners[j]
			_cost.append(a.distance_to(b) if _clear(a, b) else INF)
			_hop.append(j)
	for k in _N:
		for i in _N:
			var prefix := _cost[i * _N + k]
			if prefix == INF: continue
			for j in _N:
				var d := prefix + _cost[k * _N + j]
				var slot := i * _N + j
				if d < _cost[slot] - 0.00001:
					_cost[slot] = d
					_hop[slot] = _hop[i * _N + k]

## Fast path between opposite banks. A shortest crossing of a particular
## channel bends at its entrance, its exit or both. Starting on the left,
## a line falling short of the left entrance must bend there first.
## Otherwise it must hit the right exit. Mirror the rule heading west.
static func _cross(p: Vector2, q: Vector2) -> Vector2i:
	var best := INF
	var pair := Vector2i(-1, -1)
	var row := 0 if p.y < 0 else 8
	var east := p.x <= q.x
	var entry := p.x + (q.x - p.x) * ((absf(p.y) - _BANK.y) / absf(q.y - p.y))
	var from_p := (absf(p.y) - _BANK.y) / (absf(p.y) + _BANK.y)
	var to_q := (2.0 * _BANK.y) / (absf(q.y) + _BANK.y)
	for lane in 5:
		var gap: Vector2 = _GAPS[lane]
		var left := lane * 2 - 1
		var right := lane * 2
		var i: int
		var j: int
		if (east and entry < gap.x) or (not east and entry > gap.y):
			i = row + (left if east else right)
			var x := _corners[i].x
			var exit := x + (q.x - x) * to_q
			j = i
			if exit < gap.x: j = 8 - row + left
			elif exit > gap.y: j = 8 - row + right
		else:
			j = 8 - row + (right if east else left)
			var at := p.x + (_corners[j].x - p.x) * from_p
			i = j
			if at < gap.x: i = row + left
			elif at > gap.y: i = row + right
		var d := p.distance_to(_corners[i]) + _cost[i * _N + j] + q.distance_to(_corners[j])
		if d < best:
			best = d
			pair = Vector2i(i, j)
	return pair

## Connect the moving endpoints to the fixed graph. No stale moving targets.
static func _join(p: Vector2, q: Vector2) -> Vector2i:
	var in_p := absf(p.y) < _BANK.y
	var in_q := absf(q.y) < _BANK.y
	if not in_p and not in_q: return _cross(p, q)
	# Inside a crossing, only its two corners facing the other endpoint
	# can be first turns. Reversing along the bank would be a detour.
	var p_side := 2 * _channel(p.x) - (1 if q.x < p.x else 0)
	var q_side := 2 * _channel(q.x) - (1 if p.x < q.x else 0)
	var exits := PackedInt32Array()
	var lengths := PackedFloat64Array()
	for j in _N:
		if in_q and j % 8 != q_side: continue
		var b := _corners[j]
		if in_q or (q != b and _clear(q, b)):
			exits.append(j)
			lengths.append(b.distance_to(q))
	var best := INF
	var pair := Vector2i(-1, -1)
	for i in _N:
		if in_p and i % 8 != p_side: continue
		var a := _corners[i]
		if not in_p and (p == a or not _clear(p, a)): continue
		var start := p.distance_to(a)
		if start >= best: continue
		var row := i * _N
		for k in exits.size():
			var j := exits[k]
			var d := start + _cost[row + j] + lengths[k]
			if d < best:
				best = d
				pair = Vector2i(i, j)
	return pair

static func path(p: Vector2, goal: Vector2) -> PackedVector2Array:
	p = clamp_point(p)
	var q := clamp_point(goal)
	var result := PackedVector2Array()
	if p == q: return result
	if not _clear(p, q):
		var pair := _join(p, q)
		var i := pair.x
		while i != pair.y:
			result.append(_corners[i])
			i = _hop[i * _N + pair.y]
		result.append(_corners[i])
	result.append(q)
	# Discard redundant collinear vertices on a bank or a crossing edge.
	var anchor := p
	var n := 0
	while n + 1 < result.size():
		if _clear(anchor, result[n + 1]):
			result.remove_at(n)
		else:
			anchor = result[n]
			n += 1
	return result

static func advance(p: Vector2, goal: Vector2, meters: float) -> Vector2:
	p = clamp_point(p)
	if meters <= 0.0: return p
	var q := clamp_point(goal)
	if _clear(p, q): return p.move_toward(q, meters)
	var pair := _join(p, q)
	var i := pair.x
	while true:
		var corner := _corners[i]
		var distance := p.distance_to(corner)
		if meters <= distance: return p.move_toward(corner, meters)
		meters -= distance
		p = corner
		if i == pair.y: break
		i = _hop[i * _N + pair.y]
	return p.move_toward(q, meters)

## Swept keyboard / dash input. At first contact cancel just the normal
## component. All canal faces are aligned, so a slide cannot hit another canal.
static func drive(p: Vector2, delta: Vector2) -> Vector2:
	p = clamp_point(p)
	var q := (p + delta).clamp(-_LIMIT, _LIMIT)
	# Avoid classifying a cardinal dash as a diagonal due to sin(PI) drift.
	if absf(q.y - p.y) < 0.000001: q.y = p.y
	if absf(q.x - p.x) < 0.000001: q.x = p.x
	if _clear(p, q): return q
	var entry_x := p.x
	if absf(p.y) > _BANK.y:
		entry_x += (q.x - p.x) * ((signf(p.y) * _BANK.y - p.y) / (q.y - p.y))
	var c := _channel(entry_x)
	if c < 0:
		q.y = signf(p.y) * _BANK.y
	else:
		var gap: Vector2 = _GAPS[c]
		var end_x := q.x
		q.x = clampf(q.x, gap.x, gap.y)
		# A grazing dash can span both lips of a bridge. Stop at contact
		# if the straight chord to the slid endpoint would cut the first lip.
		if not _clear(p, q):
			q.y = p.y + (q.y - p.y) * ((q.x - p.x) / (end_x - p.x))
	return q
