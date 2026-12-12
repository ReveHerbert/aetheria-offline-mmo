extends Node3D

const ROWAN := preload("res://code/harbor_rowan.gdshader")
const WINTER := [Color("#615b53"), Color("#755d49"), Color("#816e5d"),
		Color("#92877a"), Color("#9b9d92"), Color("#87715e")]
const BARK := Color("#4c4744")
enum Part { BOUGHS, CROWN, LITTER, DRIFT }

# The tree belongs to the quay, so all homecomings share the same geometry.
static var batches: Array[ArrayMesh] = []
var rng := RandomNumberGenerator.new()
var wood := SurfaceTool.new()
var foliage := SurfaceTool.new()
var wood_count := 0
var leaf_count := 0

func _ready() -> void:
	if batches.is_empty():
		rng.seed = 711382
		wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
		grow()
		finish(wood, Part.BOUGHS)
		finish(foliage, Part.CROWN)
		foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
		scatter()
		finish(foliage, Part.LITTER)
		foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
		ash()
		finish(foliage, Part.DRIFT)
	for part in batches.size():
		var instance := MeshInstance3D.new()
		instance.mesh = batches[part]
		if part == Part.DRIFT:
			instance.extra_cull_margin = 13.
		if part >= Part.LITTER:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)

func finish(surface: SurfaceTool, part: Part) -> void:
	var material := ShaderMaterial.new()
	if part == Part.DRIFT:
		material.shader = preload("res://code/harbor_ash.gdshader")
	else:
		material.shader = ROWAN
		material.set_shader_parameter("part", part)
		material.set_shader_parameter("grain", preload("res://art/slate.webp"))
	surface.set_material(material)
	batches.append(surface.commit())
	surface.clear()
	leaf_count = 0

func husk() -> Color:
	return WINTER[rng.randi_range(0, WINTER.size() - 1)]

func grow() -> void:
	# The main stem leans through a gap in the west arcade, then divides
	# into a high crown and a lower, wind-combed branch above the stones.
	limb([Vector3(-10.7,-1.7,-4.5), Vector3(-10.7,.45,-4.5), Vector3(-10.9,1.1,-4.12),
		Vector3(-10.6,1.84,-3.96), Vector3(-10.68,2.4,-3.6), Vector3(-10.22,2.97,-3.5),
		Vector3(-10.37,3.8,-3.46), Vector3(-9.92,4.27,-3.78), Vector3(-9.75,4.94,-3.72)],
		[.54,.48,.37,.31,.294,.237,.18,.13,.06], 20)
	limb([Vector3(-10.72,2.31,-3.7), Vector3(-10.08,2.71,-3.32), Vector3(-9.39,2.73,-3.05),
		Vector3(-8.88,3.01,-2.87), Vector3(-8.14,2.94,-2.82), Vector3(-7.3,3.34,-2.92),
		Vector3(-6.62,3.32,-2.67)], [.22,.18,.135,.108,.086,.061,.025], 12)
	limb([Vector3(-10.63,1.73,-4.), Vector3(-11.11,2.36,-3.48), Vector3(-11.53,2.7,-3.31),
		Vector3(-11.87,3.3,-2.86), Vector3(-11.72,3.93,-2.44)], [.21,.163,.125,.095,.035], 12)
	limb([Vector3(-10.37,3.66,-3.54), Vector3(-9.47,3.96,-3.36), Vector3(-8.89,4.46,-3.44),
		Vector3(-8.3,4.69,-3.66)], [.13,.105,.069,.031], 10)
	# Deliberate openings between sprays let the sky and broken arches show.
	fan(Vector3(-11.72,3.93,-2.44), Vector3(-.2,.53,.44), .97)
	fan(Vector3(-11.53,2.7,-3.31), Vector3(-.96,.1,.76), .84)
	fan(Vector3(-11.11,2.36,-3.48), Vector3(.35,.68,1.26), .89)
	fan(Vector3(-10.22,2.97,-3.5), Vector3(.54,.57,1.28), 1.04)
	fan(Vector3(-9.75,4.94,-3.72), Vector3(.65,.48,.22), 1.12)
	fan(Vector3(-10.37,3.8,-3.46), Vector3(-1.22,1.,-.51), 1.18)
	fan(Vector3(-8.3,4.69,-3.66), Vector3(1.,.15,.42), 1.16)
	fan(Vector3(-8.89,4.46,-3.44), Vector3(.42,.24,1.24), 1.02)
	fan(Vector3(-9.39,2.73,-3.05), Vector3(.56,.23,.91), .8)
	fan(Vector3(-8.14,2.94,-2.82), Vector3(.84,.24,1.04), .88)
	fan(Vector3(-7.3,3.34,-2.92), Vector3(.24,.56,-.88), .89)
	fan(Vector3(-6.62,3.32,-2.67), Vector3(.81,-.12,.34), .81)

func limb(points: Array, widths: Array, sides: int) -> void:
	var across := Vector3.BACK
	var length := 0.
	var rings := points.size()
	var base := wood_count
	wood_count += rings * (sides+1)
	for i in rings:
		var p: Vector3 = points[i]
		var tangent: Vector3 = (points[mini(i+1, rings-1)] - points[maxi(i-1, 0)]).normalized()
		if absf(across.dot(tangent)) > .95:
			across = Vector3.UP if absf(tangent.y) < .9 else Vector3.RIGHT
		across = across.slide(tangent).normalized()
		if i > 0:
			length += p.distance_to(points[i-1])
		for j in sides + 1:
			var u := float(j) / sides
			var angle := u * TAU + length * .31
			var radial := across.rotated(tangent, angle)
			var ridge := .09*sin(angle*5. + length*.83) + .05*sin(angle*9. - length*.53)
			wood.set_normal(radial)
			wood.set_uv(Vector2(u * TAU * widths[0], length))
			wood.set_color(BARK * (1. + ridge * 2.3))
			wood.add_vertex(p + radial * widths[i] * (1. + ridge))
			if i > 0 and j < sides:
				var k := base + i*(sides+1) + j
				quad(wood, k-sides-1, k, k+1, k-sides)

func quad(surface: SurfaceTool, a: int, b: int, c: int, d: int) -> void:
	surface.add_index(a)
	surface.add_index(b)
	surface.add_index(c)
	surface.add_index(a)
	surface.add_index(c)
	surface.add_index(d)

func fan(origin: Vector3, growth: Vector3, radius: float) -> void:
	var elbow := origin + growth * .51 + Vector3(.08,-.09,.05)
	var center := origin + growth
	limb([origin, elbow, center], [.058*radius, .041*radius, .023*radius], 7)
	var phase := rng.randf_range(0., TAU)
	for i in 11:
		var angle := i * 2.4 + phase
		var reach := radius * rng.randf_range(.45, 1.12)
		var tip := center + Vector3(cos(angle)+.28, rng.randf_range(-.47,.57), sin(angle)*.81) * reach
		var start := elbow.lerp(center, rng.randf_range(.2, 1.))
		var joint := start.lerp(tip, .54) + Vector3(.01,.12,.04)
		limb([start, joint, tip], [.021,.012,.003], 5)
		# Winter leaves bare whorls of snapped and tapering twigs, with a
		# handful of dried pinnate leaves caught on the leeward side.
		var hue := husk()
		for j in 4:
			var turn := angle + j*2.4
			var sprig := Vector3(cos(turn) + .64, rng.randf_range(-.59,1.1), sin(turn))
			sprig = sprig.normalized() * rng.randf_range(.19,.51)
			var bud := joint.lerp(tip, float(j)/3.)
			var fork := bud + sprig*.57 + Vector3(.06,.018,.02)
			limb([bud, fork, bud+sprig], [.011,.007,.0016], 4)
			if rng.randf() > .15:
				continue
			var side := sprig.cross(Vector3.UP).normalized().rotated(sprig.normalized(), rng.randf_range(-.86,.86))
			var tint := hue.lerp(husk(), .31)
			for pair in 3:
				var stem := bud.lerp(fork,.4) if pair == 0 else fork.lerp(bud+sprig,.35*(pair-1))
				for sign_dir in [-1, 1]:
					var axis: Vector3 = (side*sign_dir*.75 + sprig.normalized()*.58).normalized()
					var blade := axis * rng.randf_range(.103,.187)
					leaf(stem, blade, axis.cross(Vector3.UP).normalized(), tint)
			leaf(bud + sprig, sprig*.4, side, tint)

func leaf(base: Vector3, blade: Vector3, side: Vector3, tint: Color) -> void:
	var width := blade.length() * rng.randf_range(.164,.242)
	var n := side.cross(blade).normalized()
	if n.y < 0.:
		n = -n
	var curl := rng.randf_range(.22,.62)
	var shade := rng.randf_range(.58,1.13)
	var start := leaf_count
	leaf_count += 8
	for j in 8:
		var x := 0. if j == 0 else (1. if j == 7 else (.34 if j <= 3 else .74))
		var y := 0. if j == 0 or j == 7 else float((j-1)%3 - 1)
		var fold := n * width * curl * (absf(y) + x*x)
		var offset := blade*x + side*width*y*(.65 if x>.7 else 1.) + fold
		foliage.set_normal((n-side*y*curl).normalized())
		foliage.set_uv(Vector2(x,y))
		foliage.set_color(tint * (shade*(.69+.38*x)))
		foliage.add_vertex(base + offset)
	# The two creased halves meet at a single pointed tip.
	quad(foliage, start, start+1, start+2, start+3)
	quad(foliage, start+1, start+4, start+5, start+2)
	quad(foliage, start+2, start+5, start+6, start+3)
	quad(foliage, start+7, start+6, start+5, start+4)

func scatter() -> void:
	for i in 72:
		var x := rng.randf_range(-13.8, 2.1)
		var north := -4.719 + absf(x-.336)*.17
		var z := rng.randf_range(north+.2, 8.)
		if i < 27:
			z = north + rng.randf_range(.09,1.68)
		elif i < 53:
			z = 8.29 - rng.randf_range(.08,1.04)
		elif x > -4.:
			x -= 5.
		for j in rng.randi_range(1, 5):
			var p := Vector3(x+rng.randfn(0.,.31), rng.randf_range(.005,.012), z+rng.randfn(0.,.18))
			if p.z < -4.59 + absf(p.x-.336)*.17 or p.z > 8.34:
				continue
			var axis := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0.,TAU))
			leaf(p, axis*rng.randf_range(.067,.153), axis.cross(Vector3.UP), husk().darkened(.18))

func ash() -> void:
	# All loose flakes ride a common crosswind, each on its own cycle.
	for i in 650:
		var p := Vector3(rng.randf_range(-21.,16.), 0., rng.randf_range(-7.,9.))
		var seed_pair := Vector2(rng.randf(), rng.randf())
		for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(1,-1)]:
			foliage.set_uv(corner)
			foliage.set_uv2(seed_pair)
			foliage.add_vertex(p)
