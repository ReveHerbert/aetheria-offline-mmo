extends RefCounted

# These are distant formations only. Add them after the island has been
# measured for camera clearance. Both ends share one surface and material.
static var _horizons := {}
const UP := Vector3.UP

static func build(isle, map_id:int) -> void:
	if map_id < 1 or map_id > 5:
		return
	if not _horizons.has(map_id):
		isle._begin(53731 + map_id * 211)
		for side:float in [1., -1.]:
			var sea := Vector3.RIGHT * side
			var across := Vector3.FORWARD * side
			match map_id:
				1: _gate(isle, sea, across, side)
				2: _orrery(isle, sea, across, side)
				3: _narrows(isle, sea, across, side)
				4: _choir(isle, sea, across, side)
				5: _inversion(isle, sea, across, side)
		_horizons[map_id] = isle._finish()
	var horizon:MeshInstance3D = isle._place("FarShore", _horizons[map_id])
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Sweep a scalloped section in a tilted plane. The beds run continuously
# around the curve, with the brightest shell exposed only at the two cuts.
static func _arc(isle, center:Vector3, u:Vector3, v:Vector3, span:Vector2,
		a:float, b:float, girth:float, pearl:float) -> void:
	var depth := u.cross(v)
	var grain:float = isle._range(.12, .91)
	var count := maxi(3, ceili((b - a) * 9.))
	var last := PackedVector3Array()
	for i in count + 1:
		var t := float(i) / count
		var angle := lerpf(a, b, t)
		var p := center + u * (span.x * cos(angle)) + v * (span.y * sin(angle))
		var tangent := (v * (span.y * cos(angle)) - u * (span.x * sin(angle))).normalized()
		var radial := tangent.cross(depth)
		var width := girth * (.95 + .07 * sin(angle * 17. + grain))
		var row := PackedVector3Array()
		for j in 10:
			var q := TAU * j / 10.
			var section := radial * cos(q) + depth * sin(q) * .81
			var chip := sin(3. * q + grain * 15.) * (.36 if i == 0 or i == count else .035)
			row.append(p + section * width * (1. + .17 * cos(4. * q)) + tangent * chip * width)
		if i == 0:
			var cut := row.duplicate()
			cut.reverse()
			isle._dye(grain, .97, .87, .83)
			isle._cap(cut, p + tangent * width * .23)
		else:
			isle._dye(grain, .80, pearl + .07 * cos(12. * angle))
			isle._join(last, row)
		if i == count:
			isle._dye(grain, .97, .88, .82)
			isle._cap(row, p - tangent * width * .18)
		last = row

static func _gate(isle, sea:Vector3, across:Vector3, side:float) -> void:
	# Two displaced breaches frame a sliver of open water. The fluted inner
	# lip shears away from the heavy outer shell before its broken apex.
	for k in 2:
		var origin := sea * (25. + 6. * k) + across * (1.9 * k - .74 * side) - UP * 1.88
		var span := Vector2(8.7 + 4.1 * k, 10.1 + 3.9 * k)
		var split := 1.52 + side * (.31 - .54 * k)
		var axis := across.rotated(UP, .13 - k * .21)
		for opening:Vector2 in [Vector2(-.04, split - .19), Vector2(split + .29, PI + .04)]:
			_arc(isle, origin, axis, UP, span, opening.x, opening.y, .84 + .24 * k, .56 - k * .29)
			_arc(isle, origin - sea * .37, axis, UP, span - Vector2.ONE * (1.11 + .29 * k),
				opening.x + .079, opening.y - .055, .16 + .10 * k, .88 - k * .22)
		for sign_x:float in [-1., 1.]:
			for j in 5:
				var heel := origin + axis * sign_x * (span.x + .64 * j) - sea * sin(j * 2.2)
				isle._rock(heel, 1.3 - .12 * j, 4.8 - .65 * j, axis * sign_x * .48, .24 - .05 * j)
		var remnant := Vector2(split - .051, split + .094)
		_arc(isle, origin + UP * .31 + sea * .51, axis, UP, span, remnant.x, remnant.y, .40, .73)

static func _orrery(isle, sea:Vector3, across:Vector3, side:float) -> void:
	var origin := sea * 34.6 + across * (.9 * side) + UP * 2.34
	# The outer orbit dives beneath the surface. The two inner ellipses
	# are circular in their own planes, seen at different inclinations.
	for k in 3:
		var radius := 12.7 - 3.44 * k
		var u := across.rotated(sea, side * (.28 if k == 0 else -.54 + 1.18 * (k - 1)))
		var incline:float = [1.32, -.74, .18][k]
		var v := sea.cross(u).rotated(u, incline)
		var pearl := .66 - .14 * k
		var shift := k * 1.83 + .23 * side
		for cut:Vector2 in [Vector2(.16, 1.91), Vector2(2.16, 4.78), Vector2(5.31, 6.25)]:
			_arc(isle, origin, u, v, Vector2.ONE * radius, cut.x + shift, cut.y + shift, .28 + .068 * k, pearl)
		# Chipped moonstones on the interrupted path, with no central crest.
		for j in 3:
			var phase := 4.87 + .16 * j + shift
			var path := (u * cos(phase) + v * sin(phase)) * radius
			isle._rock(origin + path - UP * .22, .39 - j * .096, .52 - .12 * j, sea * .12, .72)

# Mineral cleavage. A slanted shoulder ends in an asymmetric knife edge,
# with two pale planes meeting at a sharp keel. May also grow downwards.
static func _blade(isle, foot:Vector3, axis:Vector3, length:float,
		rake:float, width:float, pearl:float) -> void:
	var face := axis.cross(UP)
	var rib := UP * length + axis * rake
	var handed := signf(length)
	var grain:float = isle._range(.14, .8)
	var last := PackedVector3Array()
	for step:Vector2 in [Vector2(0., 1.), Vector2(.62, .83), Vector2(.84, .51)]:
		var row := PackedVector3Array()
		for i in 6:
			var q := TAU * i / 6.
			var offset := axis * cos(q) + face * (.59 * sin(q) * handed)
			var t := step.x + .125 * cos(q + .44) * step.x
			row.append(foot + rib * t + offset * width * step.y)
		if not last.is_empty():
			isle._dye(grain, .79, pearl * (.44 + .53 * step.x))
			isle._join(last, row)
		last = row
	var point := foot + rib + axis * (.36 * width)
	for i in 6:
		var gleam := .95 if i == 4 else pearl
		isle._dye(grain, .97, gleam, .74 if i == 4 and pearl > .57 else .0)
		isle._face(point, last[i], last[(i + 1) % 6])

static func _narrows(isle, sea:Vector3, across:Vector3, side:float) -> void:
	for bank:float in [-1., 1.]:
		for j in 9:
			var crest := 1. - absf((j - 3.) / 6.)
			var height := 4.4 + crest * 6.9 + 1.9 * sin(j * 1.92 + bank) + side * bank
			var p := sea * (24.7 + 3.3 * sin(.83 * j)) + across * bank * (2.9 + 1.86 * j) - UP * 2.28
			var lean := across.rotated(UP, .29 * cos(j * 1.67))
			var rake := (.44 * side + bank * .13) * height
			_blade(isle, p, lean, height, rake, 1.17, .73)
			_blade(isle, p - sea * .82 + across * .58, lean, height * .78, rake * .83, .49, .92)
			isle._rock(p - sea * 1.15, 1.23, height * .32, lean * rake * .38, .11)

static func _choir(isle, sea:Vector3, across:Vector3, side:float) -> void:
	# Stepped basalt growth along three terraces. A low saddle breaks
	# the rhythm in the middle, each lip surrounding a deep open socket.
	for tier in 3:
		for j in 17:
			var z := (j - 8.) * 1.89 + .67 * (tier % 2)
			var swell := sin(z * .19 + .18 * side)
			var rise := 2.54 + (3.4 + 2.72 * tier) * swell * swell + .87 * cos(1.13 * z)
			var p := sea * (23. + 2.74 * tier + 1.23 * cos(.29 * z)) + across * z - UP * 2.1
			var width:float = isle._range(.87, 1.18)
			var slant:float = isle._range(-.55, .55)
			var top := p + UP * rise + across * (.062 * z)
			var last := PackedVector3Array()
			for cut:Vector3 in [Vector3(1., 0., .04), Vector3(.94, .94, .19),
					Vector3(.83, 1., .50), Vector3(.49, .99, .78), Vector3(.43, .71, .0)]:
				var row := PackedVector3Array()
				for k in 7:
					var a := TAU * k / 7. + .24 * sin(z)
					var foot := (across * cos(a) + sea * sin(a)) * (width * cut.x)
					row.append(p.lerp(top, cut.y) + foot + UP * (slant * cos(a + .51) * cut.y))
				isle._dye(.4, .76, cut.z, .72 if cut.z > .7 else 0.)
				if not last.is_empty():
					isle._join(last, row)
				last = row
			isle._dye(.15, .12)
			isle._cap(last, p.lerp(top, .58))

static func _inversion(isle, sea:Vector3, across:Vector3, side:float) -> void:
	# Detached pieces of the old sea floor. The heaviest keel is off-axis
	# so the far water still reads through the opening beneath each raft.
	for mass:Vector3 in [Vector3(-9., 9.6, 5.2), Vector3(6., 7.1, 3.78),
			Vector3(14.8, 11.1, 4.8), Vector3(-1.5, 6.1, 1.42), Vector3(-17., 6., 2.03)]:
		var span := mass.z
		var center := sea * (27.7 + 1.72 * sin(mass.x)) + across * (mass.x * side) + UP * mass.y
		isle._rock(center - UP * (.28 * span), span, .53 * span, across * .37, .08)
		for j in 13:
			var a := TAU * j / 13.
			var spoke := across * cos(a) + sea * sin(a)
			var foot := center + spoke * (span * (.77 + .095 * sin(a * 4.)))
			var reach := span * (.42 + .33 * pow(cos(a * 2. + .57), 2.))
			isle._rock(foot - UP * (.16 * span), .32 * span, .37 * span, spoke * .39, .14)
			_blade(isle, foot, spoke, -reach, -.29 * span, .33 * span, .28)
		for j in 5:
			var t := (j - 2.) / 2.
			var root := center + across * t * span * .46 - sea * (.36 * span)
			var drip := span * (1.41 - .52 * absf(t) + .21 * sin(j * 4. + mass.x))
			_blade(isle, root, across, -drip, .21 * t * span, .23 * span, .49 + .19 * sin(j + .5))
