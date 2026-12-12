extends Node3D

# The existing coping is half a meter wide. Its cap is 10.4 cm above the flags.
const COPING := .104
const FLOOR := -.018
const INK := Color("#122735")
const NACRE := Color("#82a199")
const WRACK := Color("#39463b")
static var foreshore: ArrayMesh

func _ready() -> void:
	name = "OssuaryTideline"
	if foreshore == null:
		foreshore = build_shore()
	var deposits := MeshInstance3D.new()
	deposits.name = "CopingColonies"
	deposits.mesh = foreshore
	add_child(deposits)

static func shoreline(x: float, inset: float) -> Vector3:
	var edge := -7.047 + .12 * absf(x + .072)
	return Vector3(x, COPING if inset < .25 else FLOOR, edge + inset)

static func build_shore() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88013
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.vertex_color_is_srgb = true
	wet.albedo_color = Color("#817d76")
	wet.roughness = .72
	wet.metallic_specular = .31
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(wet)
	# Larger beds grow down-current of the pier feet, with breaks at the two lamps.
	# Each pair specifies the center on the coping and the length along its face.
	for bed: Vector2 in [Vector2(-14.46,1.32), Vector2(-11.37,1.64), Vector2(-9.67,.58),
			Vector2(-6.72,2.03), Vector2(-4.63,.83), Vector2(-.41,1.47),
			Vector2(.93,.48), Vector2(4.74,.75), Vector2(6.44,1.54),
			Vector2(9.56,1.89), Vector2(11.55,.61), Vector2(14.95,1.27)]:
		colony(batch,rng,bed.x,bed.y)
	batch.index()
	return batch.commit()

static func colony(batch: SurfaceTool, rng: RandomNumberGenerator, center: float, length: float) -> void:
	var drift := rng.randf_range(-.8,.8)
	var count := ceili(length * 11.)
	for i in count:
		var t := (i + rng.randf_range(.13,.87)) / count
		var x := center + length * (t - .5)
		var inset := .04 + .06 * sin(t*TAU + center) + rng.randf_range(-.078,.093)
		if i % 3 == 1:
			inset = rng.randf_range(.31,.43)
		var anchor := shoreline(x,inset)
		var size := rng.randf_range(.145,.27) * (.76 + .24 * sin(t*PI))
		var azimuth := drift + rng.randf_range(-.92,.92)
		if i % 5 == 2:
			limpet(batch,anchor,size*.42,azimuth)
		else:
			mussel(batch,anchor,size,azimuth,rng.randf())
	if length < .7:
		return
	var root_x := center + rng.randf_range(-.28,.24) * length
	var root := shoreline(root_x,.08)
	for blade in rng.randi_range(3,6):
		var angle := clampf(drift + rng.randf_range(-.78,.78),-1.05,1.05)
		var reach := rng.randf_range(.53,.98)
		var tint := WRACK.lerp(Color("#817044"),rng.randf_range(.06,.74))
		frond(batch,root,angle,reach,rng.randf_range(0.,TAU),tint)

# Winding follows the visible upper face, including curls where the blade twists.
static func face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared() < .0000000001:
		return
	var reverse := normal.y < 0.
	if reverse:
		normal = -normal
	batch.set_normal(normal.normalized())
	batch.set_color(color)
	batch.add_vertex(a)
	batch.add_vertex(c if reverse else b)
	batch.add_vertex(b if reverse else c)

static func strip(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	face(batch,a,b,c,color)
	face(batch,a,c,d,color)

# Paired convex valves widen towards the blunt end. An offset ridge catches a
# narrow blue glint while the byssal end remains buried in the aggregate.
static func mussel(batch: SurfaceTool, origin: Vector3, size: float, angle: float, age: float) -> void:
	var along := Vector3(sin(angle),0.,cos(angle)) * size
	var across := Vector3(along.z,0.,-along.x)
	var blue := INK.lerp(Color("#334b61"),age)
	var previous := PackedVector3Array()
	for section: Vector2 in [Vector2(-.48,.032),Vector2(-.16,.174),
			Vector2(.22,.243),Vector2(.42,.181),Vector2(.51,.033)]:
		var radius := section.y
		var axis := origin + along * section.x + across * (section.x*section.x*.18)
		axis.y -= .015
		var ring := PackedVector3Array()
		for j in 5:
			var phase := j * PI * .25
			var p := axis + across * (cos(phase)*radius)
			p.y += size * radius * 1.73 * sin(phase)
			ring.append(p)
		if not previous.is_empty():
			for j in 4:
				var pigment := blue
				if j == 1:
					pigment = blue.lerp(NACRE,.16 + .21 * age)
				if section.x > .4:
					pigment = pigment.lerp(Color("#75827a"),.18)
				strip(batch,previous[j],previous[j+1],ring[j+1],ring[j],pigment)
		previous = ring

static func limpet(batch: SurfaceTool, origin: Vector3, radius: float, angle: float) -> void:
	var tip := origin + Vector3(.22*sin(angle),.74,.22*cos(angle))*radius
	var previous := Vector3.ZERO
	for i in 13:
		var phase := angle + i * PI / 6.
		var width := radius if i % 2 == 0 else radius * .86
		var rim := origin + Vector3(sin(phase),0.,.86*cos(phase))*width
		rim.y -= .012
		if i > 0:
			var tint := Color("#9d9881") if i % 2 == 0 else Color("#686b61")
			face(batch,previous,tip,rim,tint)
		previous = rim

# A folded midrib follows the cap, drops over the inner lip and trails on
# the flags. Different twist phases separate overlapping blades in a holdfast.
static func frond(batch: SurfaceTool, origin: Vector3, angle: float, reach: float, phase: float, tint: Color) -> void:
	var along := Vector3(sin(angle),0.,cos(angle))
	var across := Vector3(along.z,0.,-along.x)
	var previous := PackedVector3Array()
	for i in 10:
		var t := i / 9.
		var wave := phase + t * 8.
		var bend := .095 * sin(wave) * t
		var center := origin + along * (t*reach) + across * bend
		var lip := shoreline(center.x,.25).z
		var fall := smoothstep(-.025,.15,center.z-lip)
		center.y = lerpf(COPING,FLOOR,fall) + .008 + .026*sin(PI*t)
		var width := (.009 + .057 * sin(PI*pow(t,1.32))) * (.93+.16*cos(1.72*wave))
		var edge := across * width + Vector3.UP * (.52 * width * sin(wave))
		var ring := PackedVector3Array([center-edge, center+Vector3.UP*width*.31, center+edge])
		if i > 0:
			var color := tint.lerp(Color("#9b985b"),.19*t)
			strip(batch,previous[0],previous[1],ring[1],ring[0],color)
			strip(batch,previous[1],previous[2],ring[2],ring[1],color.darkened(.17))
		previous = ring
