extends Node3D

const BAY_CENTER := 2.67
const NORTH_WALL := -6.84
const FLUTES := 15
const SLICES := FLUTES * 6
const RINGS := 17
const HINGE := Vector3(0, .60, -.16)

static var reliquary: ArrayMesh
static var sea_stain: StandardMaterial3D

func _ready() -> void:
	name = "OssuaryReliquaries"
	if reliquary == null:
		reliquary = make_cabinet()
		sea_stain = reliquary.surface_get_material(0).duplicate()
		sea_stain.albedo_color = Color("#85908c")
		sea_stain.roughness = .72
	for side: float in [-1.,1.]:
		var bay := MeshInstance3D.new()
		bay.name = "WestShell" if side < 0. else "EastShell"
		bay.mesh = reliquary
		bay.position = Vector3(side * BAY_CENTER, 0, NORTH_WALL)
		bay.rotation.y = side * .105
		if side > 0.:
			bay.set_surface_override_material(0,sea_stain)
			bay.scale = Vector3(.956, .94, 1.)
			bay.rotate_y(.08)
		add_child(bay)

static func make_cabinet() -> ArrayMesh:
	var cabinet := ArrayMesh.new()
	var chalk := material(Color("#928777"), .015, .88)
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := surface(chalk)
	valve(shell, false, 0.)
	valve(shell, true, 1.)
	shell.index()
	shell.commit(cabinet)

	var masonry := surface(material(Color("#585b58"), .015, .94))
	plinth(masonry)
	masonry.index()
	masonry.commit(cabinet)

	var pewter := surface(material(Color("#596363"), .60, .65))
	var bronze := surface(material(Color("#907e65"), .56, .68))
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
		# A narrow retaining strap turns over the cap and bolts into the front face.
		var x: float = side * .87
		stay(bronze, Vector3(x,.548,.31), Vector3(x,.552,.482), .036, Color("#82745b"))
		stay(bronze, Vector3(x,.552,.482), Vector3(x,.387,.428), .036, Color("#50635a"))
		stay(bronze, Vector3(x,.399,.417), Vector3(x,.399,.459), .047, Color("#968367"))
	stay(pewter, Vector3(-.57, .61, -.11), Vector3(.57, .61, -.11), .058, Color("#58605c"))
	pewter.index()
	pewter.commit(cabinet)
	bronze.index()
	bronze.commit(cabinet)

	return cabinet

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

# A growth front crosses several ribs before dying away on a flank.
static func growth_line(u: float, r: float, age: float) -> float:
	var line := r + .042 * sin(7.4*u + age*1.6) + .015 * sin(17.*u + 2.9*age)
	var first := (1.-smoothstep(.012,.065,absf(line-.54))) * smoothstep(.10,.43,u)
	var second := (1.-smoothstep(.014,.064,absf(line-.81))) * (1.-smoothstep(.56,.94,u))
	return first + second

static func rib_phase(u: float, r: float, age: float) -> float:
	return TAU * FLUTES * u + .69*sin(7.*u + age*1.8) + .67*r*sin(14.*u + age)

static func valve_point(u: float, r: float, lower: bool, age: float) -> Vector3:
	var angle := (u - .5) * 2.71
	var rib := pow(.5 + .5 * cos(rib_phase(u,r,age)), 1.85)
	var split := (.73 if age < .5 else .32) + (.10 if lower else 0.)
	var chipped := maxf(0.,1. - absf(u-split)*15.) * (.12 if lower else .20)
	chipped += .083 * smoothstep(.50,.83,u) * maxf(0.,cos(15.*u+age))
	var lip := .94 + .041 * rib + .025 * sin(11.*u + 2.6*age) - chipped
	var radius := r * lerpf(1., lip, r*r)
	var height := .77 + .17*sin(16.*u + age) + .13*cos(32.*u + 3.*age)
	var relief := (.075 if lower else .115) * pow(r,.70) * rib * height
	relief += .033*growth_line(u,r,age)
	var cup := sin(PI*r)
	if lower:
		return HINGE + Vector3(1.23*sin(angle)*radius,
				(.12+.19*r)*radius - .105*cup + relief*.60,
				.43*radius + .31*cos(angle)*radius)
	return HINGE + Vector3(1.39*sin(angle)*radius*(1.+.046*cos(5.*u+age)),
			(.43+1.58*cos(angle))*radius,
			-.34*radius - .28*cup*cos(angle) + relief)

static func shell_tint(u: float, r: float, lower: bool, age: float) -> Color:
	var flute := .5 + .5*cos(rib_phase(u,r,age))
	var mineral := .5 + .29*sin(15.*u + 8.5*r + 3.*age) + .21*cos(22.*u - 12.*r + age)
	var ribs := .5 + .5*sin(26.*u + 1.2*age)
	var growth := growth_line(u,r,age)
	# Sediment beds in sheltered valleys and at the hinge; raised crests shed their dark outer layer.
	var bare := smoothstep(.29,.92,flute)*(.37+.57*smoothstep(.12,.79,r)) + .16*mineral
	var sediment := Color("#343c39").lerp(Color("#766b55"), .13+.62*mineral)
	var chalk := Color("#a49d83").lerp(Color("#ddd9bf"), .24+.65*ribs)
	var tint := sediment.lerp(chalk,clampf(bare,0.,1.))
	tint = tint.lerp(Color("#626551"),growth*(.62-.28*flute))
	tint = tint.lerp(Color("#dee0c9"),smoothstep(.81,1.,r)*smoothstep(.65,.97,flute)*.38)
	if lower:
		tint = tint.lerp(Color("#6c6958"),.20+.22*(1.-r))
	return tint

static func valve(batch: SurfaceTool, lower: bool, age: float) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for ring in RINGS + 1:
		var r := lerpf(.045, 1., float(ring) / RINGS)
		for i in SLICES + 1:
			var u := float(i) / SLICES
			var point := valve_point(u, r, lower, age)
			var du := valve_point(u + .0007, r, lower, age) - valve_point(u - .0007, r, lower, age)
			var dr := valve_point(u, r + .001, lower, age) - valve_point(u, r - .001, lower, age)
			var normal := du.cross(dr).normalized()
			if lower: normal = -normal
			var tint := shell_tint(u,r,lower,age)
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
				outward, colors[a].lerp(Color("#d1c7ac"), .35))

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
