extends Node3D

const BAY_CENTER := 2.67
const NORTH_WALL := -6.84
const FLUTES := 15
const SLICES := FLUTES * 6
const RINGS := 17
const HINGE := Vector3(0, .60, -.16)

func _ready() -> void:
	name = "OssuaryReliquaries"
	var cabinet := ArrayMesh.new()
	var chalk := material(Color("#687674"), .035, .79)
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := surface(chalk)
	valve(shell, false)
	valve(shell, true)
	shell.index()
	shell.commit(cabinet)

	var masonry := surface(material(Color("#38444b"), .025, .94))
	plinth(masonry)
	masonry.index()
	masonry.commit(cabinet)

	var pewter := surface(material(Color("#596363"), .60, .65))
	var bronze := surface(material(Color("#6d6050"), .58, .62))
	for side in [-1., 1.]:
		# Three-point stays bear on the back of the upright valve. The lip
		# of the lower valve sits between the two shoes above the plinth.
		var foot := Vector3(side * .79, .58, -.35)
		var shoulder := Vector3(side * .86, 1.16, -.56)
		var rim := Vector3(side * .98, 1.28, -.39)
		stay(pewter, foot, shoulder, .08, Color("#475653"))
		stay(pewter, shoulder, rim, .07, Color("#737974"))
		stay(pewter, Vector3(side * .91, .55, .28), Vector3(side * .91, .69, .17), .08, Color("#646e69"))
		stay(bronze, Vector3(side * .91, .57, .34), Vector3(side * .91, .60, .34), .098, Color("#8f8067"))
		stay(bronze, Vector3(side * .41, .61, -.11), Vector3(side * .57, .61, -.11), .084, Color("#80705c"))
	stay(pewter, Vector3(-.57, .61, -.11), Vector3(.57, .61, -.11), .058, Color("#58605c"))
	pewter.index()
	pewter.commit(cabinet)
	bronze.index()
	bronze.commit(cabinet)

	for side in [-1., 1.]:
		var bay := MeshInstance3D.new()
		bay.name = "WestShell" if side < 0. else "EastShell"
		bay.mesh = cabinet
		bay.position = Vector3(side * BAY_CENTER, 0, NORTH_WALL)
		bay.rotation.y = side * .105
		add_child(bay)

static func material(base: Color, metalness: float, surface_roughness: float) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = base
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.metallic = metalness
	finish.metallic_specular = .20
	finish.roughness = surface_roughness
	return finish

static func surface(finish: Material) -> SurfaceTool:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(finish)
	return batch

static func valve_point(u: float, r: float, lower: bool) -> Vector3:
	var angle := (u - .5) * 2.71
	var rib := pow(.5 + .5 * cos(TAU * FLUTES * u + .26 * sin(11.0 * u + 2.0 * r)), 1.65)
	# One lobe has fractured along a growth line; the remaining free edge
	# still follows the slow asymmetry of the hinge, including on the silhouette.
	var chip := maxf(0., 1. - absf(u - .71) * 21.) * (.055 if lower else .115)
	var lip := .955 + .043 * rib + .018 * sin(11. * u) - chip
	var radius := r * lerpf(1., lip, r * r)
	var flute := (.077 if lower else .126) * pow(r, .65) * rib
	var rings := .011 * cos(TAU * (r * 7. + .09 * sin(6. * u))) * r
	if lower:
		return HINGE + Vector3(1.23 * sin(angle) * radius,
				(.12 + .19 * r) * radius - .092 * sin(PI * r) + flute * .57 + rings,
				.43 * radius + .30 * cos(angle) * radius)
	return HINGE + Vector3(1.39 * sin(angle) * radius * (1. + .035 * cos(5. * u)),
			(.43 + 1.58 * cos(angle)) * radius,
			-.34 * radius - .26 * sin(PI * r) * cos(angle) + flute + rings)

static func valve(batch: SurfaceTool, lower: bool) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for ring in RINGS + 1:
		var r := lerpf(.045, 1., float(ring) / RINGS)
		for i in SLICES + 1:
			var u := float(i) / SLICES
			var point := valve_point(u, r, lower)
			var du := valve_point(u + .0007, r, lower) - valve_point(u - .0007, r, lower)
			var dr := valve_point(u, r + .001, lower) - valve_point(u, r - .001, lower)
			var normal := du.cross(dr).normalized()
			if lower: normal = -normal
			var band := .5 + .5 * cos(TAU * FLUTES * u + .26 * sin(11. * u + 2. * r))
			var grain := .04 * sin(97. * u + 39. * r) + .05 * sin(43. * r + 8. * u)
			var tint := Color("#4b605f").lerp(Color("#c5c6b5"), clampf(.05 + band * .55 + r * .29 + grain, 0., 1.))
			if lower: tint = tint.lerp(Color("#71807e"), .22)
			points.append(point)
			normals.append(normal)
			colors.append(tint)
	for ring in RINGS:
		for i in SLICES:
			var a := ring * (SLICES + 1) + i
			var b := a + 1
			var c := b + SLICES + 1
			var d := a + SLICES + 1
			var order := [a, b, c, a, c, d] if lower else [a, c, b, a, d, c]
			for j: int in order:
				batch.set_color(colors[j])
				batch.set_normal(normals[j])
				batch.add_vertex(points[j])
	# A broken, layered rim gives the thin fossil real depth at grazing angles.
	for i in SLICES:
		var a := RINGS * (SLICES + 1) + i
		var offset := Vector3.DOWN * .038 if lower else Vector3.FORWARD * .048
		var outward := (points[a] - HINGE).normalized()
		quad(batch, points[a], points[a + 1], points[a + 1] + offset, points[a] + offset,
				outward, Color("#c2bbab") if i % 6 < 3 else Color("#9c9b8b"))

static func plinth(batch: SurfaceTool) -> void:
	# Eight-sided sandstone blocks with projecting caps and a recessed mortar course.
	var courses := [
		Vector3(1.47, -.065, .54), Vector3(1.47, .105, .54), Vector3(1.39, .16, .49),
		Vector3(1.28, .17, .41), Vector3(1.28, .305, .41), Vector3(1.24, .318, .398),
		Vector3(1.28, .335, .41), Vector3(1.28, .46, .41), Vector3(1.41, .49, .49),
		Vector3(1.43, .535, .50), Vector3(1.39, .58, .48)]
	var previous := PackedVector3Array()
	for k in courses.size():
		var p: Vector3 = courses[k]
		var cut := .16
		var row := PackedVector3Array()
		for v in [Vector2(-p.x + cut, -p.z), Vector2(p.x - cut, -p.z), Vector2(p.x, -p.z + cut),
				Vector2(p.x, p.z - cut), Vector2(p.x - cut, p.z), Vector2(-p.x + cut, p.z),
				Vector2(-p.x, p.z - cut), Vector2(-p.x, -p.z + cut)]:
			row.append(Vector3(v.x, p.y, v.y))
		if k > 0:
			for i in row.size():
				var j := (i + 1) % row.size()
				var center := (row[i] + row[j]) * .5
				var outward := Vector3(center.x, .2, center.z)
				var tint := Color("#536166").lightened(.068 * float((i + k) % 3))
				if k == 5: tint = Color("#353e41")
				quad(batch, previous[i], previous[j], row[j], row[i], outward, tint)
		if k == courses.size() - 1:
			for i in row.size():
				face(batch, Vector3(0, p.y, 0), row[i], row[(i + 1) % row.size()], Vector3.UP, Color("#6a7475"))
		previous = row

static func stay(batch: SurfaceTool, from: Vector3, to: Vector3, radius: float, tint: Color) -> void:
	var axis := (to - from).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y) < .9 else Vector3.RIGHT).normalized()
	var back := axis.cross(side)
	for i in 8:
		var a := TAU * i / 8.
		var b := TAU * (i + 1) / 8.
		var p := (side * cos(a) + back * sin(a)) * radius
		var q := (side * cos(b) + back * sin(b)) * radius
		quad(batch, from + p, from + q, to + q, to + p, p + q, tint)
		face(batch, to, to + p, to + q, axis, tint)

static func quad(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tint: Color) -> void:
	face(batch, a, b, c, outward, tint)
	face(batch, a, c, d, outward, tint)

static func face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, tint: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var points := [a, b, c]
	if normal.dot(outward) < 0.:
		normal = -normal
		points = [a, c, b]
	for point in points:
		batch.set_normal(normal)
		batch.set_color(tint)
		batch.add_vertex(point)
