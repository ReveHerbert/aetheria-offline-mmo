extends RefCounted

# Draw straight into the island's current surface. No new nodes, materials,
# lights or collision shapes. The first 1.70 m describe the actual obstruction.
const Y := Vector3.UP

static func build(isle, map_id:int, index:int, radius:float) -> void:
	if map_id < 1 or map_id > 5:
		isle._scree(radius, 1. if index % 2 == 0 else -1.)
		return
	var angle:float = [
		[], [1.32, 1.32 + PI], [.37, -.76, -.76 + PI],
		[.47, 2.15, .47 + PI, 2.15 + PI], [.17, 1.37, .17 + PI],
		[.81, .26, .26 + PI, -1.02, -1.02 + PI]
	][map_id][index]
	var x := _dir(angle)
	var z := x.cross(Y)
	_bed(isle, map_id, radius, angle)
	match map_id:
		1: _shell(isle, radius, x, z)
		2: _orbits(isle, radius, x, z, index == 0)
		3: _glass(isle, radius, x, z)
		4: _choir(isle, radius, angle)
		5: _inversion(isle, radius, angle)

static func _dir(t:float) -> Vector3:
	return Vector3(cos(t), 0., sin(t))

# Erosion follows the same fault around the stone, from a wet foot through
# a dark channel to a very thin exposed edge. The sides vary with the court.
static func _bed(isle, kind:int, r:float, angle:float) -> void:
	var n:int = [0, 32, 28, 24, 36, 28][kind]
	var waves:int = [0, 4, 3, 2, 6, 5][kind]
	var salt:float = [0., .45, .16, .36, .05, .18][kind]
	var last := PackedVector3Array()
	var lift := [-.09, .11, .38, 1.12, 1.16, 1.19, 1.74, 1.83, 1.85]
	var flare := [.031, .028, .009, .026, .006, .012, .023, -.056, -.29]
	var grain:float = isle._range(.21, .77)
	for k in lift.size():
		var row := PackedVector3Array()
		for i in n:
			var a := TAU * i / n
			var cut := .5 + .31 * sin(waves*a+.21) + .19 * cos(13.*a+.82)
			var tide := .14 * sin(a*2.+.73) + .09 * cos(a*3.+grain) + .032 * sin(a*7.)
			var h:float = lift[k]
			if k == 1: h += cut * .09
			elif k >= 2 and k <= 5: h += tide * (.39 if k == 2 else 1.)
			elif k >= 6: h += cut * .068
			var width:float = 1.006 + flare[k] + .011 * cut
			row.append(_dir(a + angle) * (width * r) + Y * h)
		if k > 0:
			var shade:float = [.0, .34, .71, .58, .92, .16, .72, .87, .43][k]
			var pearl:float = salt * (.48 if k < 6 else .84)
			if k == 4: pearl = .78
			for j in n:
				var b := (j + 1) % n
				var vein := j % 6 == 2
				isle._dye(grain+.16*sin(j*3.1), shade, pearl + (.09 if vein else 0.),
					.71 if k == 4 and j % 9 < 3 else 0.)
				isle._face(last[j], last[b], row[j])
				isle._face(row[j], last[b], row[b])
		last = row
	isle._dye(grain, .24, .04)
	isle._cap(last, Y*1.79)

# Broken vault. The ribs turn back into the stone at two different depths.
static func _shell(isle, r:float, x:Vector3, z:Vector3) -> void:
	for side:float in [-1., 1.]:
		for seam in 2:
			var last := PackedVector3Array()
			var lip := PackedVector3Array()
			for i in 16:
				var u := i/15.
				var a := -.13 + (1.68 + side*.16 - seam*.24)*u
				var center := Y*(1.73 + (.755-.11*seam)*sin(a)) + x*(side*r*(.735-.12*seam)*cos(a))
				center += z*((.51*seam-.20)*r+.04*sin(3.*a))
				var out := x*(side*cos(a)) + Y*sin(a)
				var tangent := Y*cos(a) - x*(side*sin(a))
				var size := (.214-.082*seam)*(1.-.55*u)
				var row := PackedVector3Array()
				for j in 12:
					var w := j*TAU/12.
					var shell := out*cos(w) + side*z*sin(w)*1.48
					var drift := .012*sin(4.*w+u*5.) + .037*sin(3.*w+.8)*pow(u, 13.)
					row.append(center + shell*size*(1.+.105*cos(w*4.)) + tangent*drift)
				if i > 0:
					isle._dye(.62+.1*side, .84, .39+.14*seam+.22*u)
					isle._join(last, row)
				lip.append(row[6])
				last = row
				if i == 15:
					isle._dye(.43, .97, .91, .71)
					isle._cap(row, center-tangent*.053)
			isle._filament(lip, .014, .84, .73)

# Nested, inclined tracks hold a dark open space between them. The thin
# inner track touches only two saddles. Chips are set in the outer cut.
static func _orbits(isle, r:float, x:Vector3, z:Vector3, center_stone:bool) -> void:
	var p := Y*2.013
	for k in 2:
		var tilt := .48 if k == 0 else -.88
		var v := z*cos(tilt) + Y*sin(tilt)
		var normal := x.cross(v)
		var orbit := r*(.858-.247*k)
		for arc:Vector2 in [Vector2(-1.54, .71), Vector2(.97, 3.32), Vector2(3.43, 4.52)]:
			var last := PackedVector3Array()
			var inner := PackedVector3Array()
			var steps := ceili((arc.y-arc.x)*7.)
			for i in steps+1:
				var a := lerpf(arc.x, arc.y, float(i)/steps) + k*.42
				var spoke := x*cos(a)+v*sin(a)
				var pivot := p+spoke*orbit
				var row := PackedVector3Array()
				for j in 8:
					var w := j*TAU/8.+PI/8.
					row.append(pivot+(spoke*cos(w)*.072 + normal*sin(w)*.042)*(1.-.34*k))
				if i == 0:
					var cap := row.duplicate()
					cap.reverse()
					isle._dye(.32, .91, .82, .72)
					isle._cap(cap, pivot)
				else:
					isle._dye(.37, .76, .64-.26*k)
					isle._join(last, row)
				last = row
				inner.append(row[3])
				if i == steps: isle._cap(row, pivot)
			if k == 0: isle._filament(inner, .012, .92, .72)
	for a:float in [.19, .85, 2.64]:
		var moon := p + (x*cos(a) + (z*cos(.48)+Y*sin(.48))*sin(a))*r*.858
		isle._rock(moon-Y*.079, .099, .155, x*.021, .71)
	if center_stone: isle._rock(Y*1.75, .21, .49, -.115*x, .43)

# Cleavage planes and faults continue across each shard. A short secondary
# blade separates from the keel on the opposite side of the foremost ridge.
static func _glass(isle, r:float, x:Vector3, z:Vector3) -> void:
	for k in 5:
		var ray := x.rotated(Y, k*2.36)
		var across := ray.cross(Y)
		var root := Y*1.61 + (Vector3.ZERO if k == 0 else ray*r*.52)
		var length:float = [.976, .72, .58, .49, .63][k]
		var tip := root + Y*length + ray*r*(.52 if k == 0 else .38)
		var last := PackedVector3Array()
		var ridge := PackedVector3Array()
		for t:float in [0., .42, .453, .64]:
			var row := PackedVector3Array()
			for j in 6:
				var a := j*TAU/6.
				var f := t*(1.+.27*cos(a+.33))
				var wide := ray*cos(a)*.74 + across*sin(a)
				var width := (.48 if k == 0 else .305)*(1.-.44*f)
				row.append(root.lerp(tip, f)+wide*r*width+z*.035*sin(PI*f))
			if t > 0.:
				for j in 6:
					var b := (j+1)%6
					isle._dye(.31, .76, .24+.103*j, .74 if t == .453 and j >= 3 else 0.)
					isle._face(last[j], last[b], row[j])
					isle._face(row[j], last[b], row[b])
			last = row
			ridge.append(row[5])
		for j in 6:
			isle._dye(.16+.09*j, .84, .29+.117*j)
			isle._face(tip, last[j], last[(j+1)%6])
		ridge.append(tip)
		if k < 3: isle._filament(ridge, .012, .86, .73)

# Real bores with slant cuts, shadowed throats and a chipped hexagonal lip.
static func _choir(isle, r:float, angle:float) -> void:
	for k in 7:
		var ray := _dir(angle+k*TAU/6.)
		var origin := Vector3.ZERO if k == 6 else ray*r*.638
		var h:float = [2.26, 2.06, 2.39, 2.17, 2.31, 2.07, 2.535][k]
		var width := (.325 if k == 6 else .307)*r
		var last := PackedVector3Array()
		for i in 6:
			var row := PackedVector3Array()
			for j in 6:
				var a := j*TAU/6.+PI/6.
				var top := h+.073*sin(a+.81*k)+.017*cos(a*3.+.81)
				var y:float = [1.66, top-.068, top-.017, top, top-.034, 1.793][i]
				var scale:float = [1., 1., .94, .72, .61, .52][i]
				row.append(origin+_dir(a+angle)*width*scale+Y*y)
			if i > 0:
				var salt:float = [.0, .06, .27, .61, .28, .01][i]
				isle._dye(.18+.08*k, .086 if i == 5 else .7, salt, .7 if i == 3 and k%3 == 0 else 0.)
				isle._join(last, row)
			last = row
		isle._dye(.11, .01)
		isle._cap(last, origin+Y*1.79)

# A detached basalt shelf hangs over its inverted waterline. Needle points
# reach down into the gap, ending just clear of the seam on the lower bed.
static func _inversion(isle, r:float, angle:float) -> void:
	var last := PackedVector3Array()
	for i in 5:
		var row := PackedVector3Array()
		for j in 18:
			var a := TAU*j/18.
			var cut := .07*sin(3.*a)+.038*sin(7.*a+.17)
			var h:float = [2.06, 2.25, 2.272, 2.43, 2.49][i]
			var width:float = [.39, .78, .81, .951, .78][i]
			row.append(_dir(angle+a)*r*(width+.056*sin(5.*a+.4)) + Y*(h+cut*.86))
		if i == 0:
			var underside := row.duplicate()
			underside.reverse()
			isle._dye(.19, .23, .3)
			isle._cap(underside, Y*1.96)
		else:
			isle._dye(.46, .71, .76 if i == 2 else .09, .69 if i == 2 else 0.)
			isle._join(last, row)
		last = row
	isle._dye(.32, .47, .12)
	isle._cap(last, Y*2.34)
	for k in 11:
		var ray := _dir(angle+k*TAU/11.)
		var foot := ray*r*(.606+.114*sin(k*2.16))
		var ring := PackedVector3Array()
		for j in 5: ring.append(foot+Y*2.335+_dir(j*TAU/5.)*(.101+.038*cos(k*2.12)))
		ring.reverse()
		isle._dye(.31, .66, .32+.17*cos(k))
		isle._cap(ring, foot*.81+Y*(1.998+.063*sin(k*3.4)))
