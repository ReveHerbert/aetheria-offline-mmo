extends MeshInstance3D

const HALF_WIDTH := 16.127
const KEEL_X := -.072
const LEDGE_BOTTOM := -1.59
const GROUT_TOP := -.078
const TOP := 0.
const EDGE := .33
const JOINT := .67
const BED := 1.
const COURT_FLOOR := NodePath("Joint0/Joint1/Joint2")
const FINISH := preload("res://code/ossuary_paving.gdshader")

var chamber_index := 0
static var deck: ArrayMesh
static var deck_chamber := -1

func install(stage: Node3D, chamber: int) -> void:
	var original := stage.get_node_or_null(COURT_FLOOR) as MeshInstance3D
	if not is_instance_valid(original) or original.mesh == null:
		push_error("The Ossuary terrace is missing its original stone deck.")
		queue_free()
		return
	name = "OssuaryPaving"
	chamber_index = chamber
	stage.add_child(self)
	stage.get_parent().light_ossuary()
	original.hide()
	if chamber == 1:
		remove_compass(stage)

# The frost court shares its bronze batch with the wall fittings. Retain the
# full transforms and instance colors of every fitting outside the center dial.
static func remove_compass(stage: Node3D) -> void:
	for object in stage.find_children("*","MultiMeshInstance3D",true,false):
		var batch := object as MultiMeshInstance3D
		if not batch.has_meta("instance_buffer"):
			continue
		var source := batch.multimesh
		var original: PackedFloat32Array = batch.get_meta("instance_buffer")
		var stride := 16 if source.use_colors else 12
		var kept := PackedFloat32Array()
		for i in range(0, original.size(), stride):
			var x := original[i+3]
			var y := original[i+7]
			var z := original[i+11]
			if (absf(y-.009) < .0002 or absf(y-.014) < .0002) and x*x + z*z < 3.65*3.65:
				continue
			kept.append_array(original.slice(i,i+stride))
		if kept.size() == original.size():
			continue
		if kept.is_empty():
			batch.hide()
			continue
		var local_batch := MultiMesh.new()
		local_batch.transform_format = source.transform_format
		local_batch.use_colors = source.use_colors
		local_batch.mesh = source.mesh
		local_batch.instance_count = floori(float(kept.size())/stride)
		local_batch.buffer = kept
		local_batch.custom_aabb = source.custom_aabb
		batch.multimesh = local_batch

static func terrace_edge(x: float, north: bool) -> float:
	var offset := absf(x - KEEL_X)
	return -7.047 + .12*offset if north else 8.331 - .045*offset

static func footprint() -> PackedVector2Array:
	# These are the six limits of the baked reef and frost terraces.
	return PackedVector2Array([
		Vector2(-HALF_WIDTH,terrace_edge(-HALF_WIDTH,true)), Vector2(KEEL_X,terrace_edge(KEEL_X,true)),
		Vector2(HALF_WIDTH,terrace_edge(HALF_WIDTH,true)), Vector2(HALF_WIDTH,terrace_edge(HALF_WIDTH,false)),
		Vector2(KEEL_X,terrace_edge(KEEL_X,false)), Vector2(-HALF_WIDTH,terrace_edge(-HALF_WIDTH,false))])

func _ready() -> void:
	# The chamber seed fixes the stone cuts. Reuse just the last deck and
	# give every visit its own arcade, tideline and lighting.
	if deck == null or deck_chamber != chamber_index:
		deck = make_deck()
		deck_chamber = chamber_index
	mesh = deck
	add_child(preload("res://code/ossuary_arcade.gd").new())
	add_child(preload("res://code/ossuary_tideline.gd").new())

func make_deck() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 64871 + chamber_index*1583
	var outline := footprint()
	var centers := PackedVector2Array()
	for row in range(-5,6):
		for col in range(-7,8):
			var drift := .37*sin(row*.95 + chamber_index)
			var x := col*2.7 + float(posmod(row,2))*.98 + drift + random.randf_range(-.79,.79)
			var z := row*1.72 + random.randf_range(-.56,.56) + .12*x
			centers.append(Vector2(x,z))

	var flags := SurfaceTool.new()
	flags.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := ShaderMaterial.new()
	stone.shader = FINISH
	stone.set_shader_parameter("stone",load("res://art/ossuary_limestone.webp"))
	stone.set_shader_parameter("relief",load("res://art/ossuary_limestone_normal.png"))
	stone.set_shader_parameter("grain",load("res://art/slate.webp"))
	flags.set_material(stone)
	bedrock(flags,outline)
	for i in centers.size():
		var center := centers[i]
		var polygon := outline
		for neighbor in centers:
			var delta: Vector2 = neighbor - center
			if delta.length_squared() < .0001 or absf(delta.x) > 8.7 or absf(delta.y) > 6.7:
				continue
			polygon = bisect(polygon, (center + neighbor)*.5, Vector2(delta.x*.57,delta.y))
			if polygon.size() < 3:
				break
		if polygon.size() >= 3:
			lay_flag(flags,polygon,random)
	flags.index()
	flags.generate_tangents()
	return flags.commit()

# Clip each flag to the perpendicular bisectors of its nearest neighbors.
static func bisect(poly: PackedVector2Array, midpoint: Vector2, axis: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := poly[-1]
	var da := (a-midpoint).dot(axis)
	for b in poly:
		var db := (b-midpoint).dot(axis)
		if (da <= 0.) != (db <= 0.):
			out.append(a.lerp(b,da/(da-db)))
		if db <= 0.:
			out.append(b)
		a = b
		da = db
	return out

static func point(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x,y,p.y)

# UV2 carries stone-to-stone variation and the type of cut. Adjacent flags
# turn their grain independently, while sediment in the shader crosses joints.
static func vertex(s: SurfaceTool, p: Vector3, n: Vector3, uv_angle: float, tint: float, cut: float) -> void:
	s.set_normal(n)
	var uv := Vector2(p.x,p.z) if cut<=EDGE or absf(n.y)>.3 else Vector2(p.x+p.z,p.y)
	s.set_uv(uv.rotated(uv_angle)*.19 + Vector2(tint*4.,tint))
	s.set_uv2(Vector2(tint,cut))
	s.add_vertex(p)

static func triangle(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, angle: float, tint: float, cut: float) -> void:
	if (b-a).cross(c-a).length_squared() < .000000001:
		return
	vertex(s,a,n,angle,tint,cut)
	vertex(s,b,n,angle,tint,cut)
	vertex(s,c,n,angle,tint,cut)

static func bedrock(s: SurfaceTool, outline: PackedVector2Array) -> void:
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		triangle(s,Vector3.UP*GROUT_TOP,point(a,GROUT_TOP),point(b,GROUT_TOP),Vector3.UP,0.,.3,BED)
		var outward := Vector3(b.y-a.y,0.,a.x-b.x).normalized()
		triangle(s,point(a,GROUT_TOP),point(a,LEDGE_BOTTOM),point(b,GROUT_TOP),outward,0.,.3,BED)
		triangle(s,point(b,GROUT_TOP),point(a,LEDGE_BOTTOM),point(b,LEDGE_BOTTOM),outward,0.,.3,BED)

static func lay_flag(s: SurfaceTool, polygon: PackedVector2Array, random: RandomNumberGenerator) -> void:
	var center := Vector2.ZERO
	for p in polygon:
		center += p
	center /= polygon.size()
	var y := random.randf_range(-.020,-.012)
	var tint := random.randf_range(.17,.93)
	var angle := random.randf_range(-.42,.42) + (PI*.5 if random.randf() < .28 else 0.)
	var slope := Vector2(random.randf_range(-.002,.002),random.randf_range(-.002,.002))
	var top_normal := Vector3(-slope.x,1.,-slope.y).normalized()
	var corners := PackedVector2Array()
	for i in polygon.size():
		var p := polygon[i]
		var prev := polygon[posmod(i-1,polygon.size())]
		var next := polygon[(i+1)%polygon.size()]
		# Knock an occasional sharp corner off along two real fracture faces.
		var wear := minf(random.randf_range(.03,.16), minf(p.distance_to(prev),p.distance_to(next))*.19)
		if wear > .02 and random.randf() < .62:
			corners.append(p.move_toward(prev,wear))
			corners.append(p.move_toward(next,wear*.76))
		else:
			corners.append(p)
	# A piece broken from a long edge exposes a sloping shell-bearing fracture.
	# Its lower lip stays in the joint while the upper arris recedes into the slab.
	var split_edge := -1
	var longest := 1.35
	if tint>.45:
		for i in corners.size():
			var length := corners[i].distance_to(corners[(i+1)%corners.size()])
			if length>longest:
				longest=length
				split_edge=i
	var perimeter := PackedVector2Array()
	var setbacks := PackedFloat32Array()
	var dressed_edge := lerpf(.026,.052,tint)
	for i in corners.size():
		var p := corners[i]
		perimeter.append(p)
		setbacks.append(dressed_edge)
		if i==split_edge:
			var next := corners[(i+1)%corners.size()]
			var middle := lerpf(.34,.61,tint)
			var width := minf(.24,longest*.12)/longest
			for t: float in [middle-width,middle,middle+width*.73]:
				perimeter.append(p.lerp(next,t))
				setbacks.append(dressed_edge + (.07+.055*tint if t==middle else 0.))
	var crown := PackedVector3Array()
	var rim := PackedVector3Array()
	for i in perimeter.size():
		var p := perimeter[i]
		var top := p.move_toward(center,minf(setbacks[i],p.distance_to(center)*.22))
		crown.append(point(top,clampf(y+(top-center).dot(slope),-.024,-.012)))
		rim.append(point(p.move_toward(center,.012),y-.027))
	for i in perimeter.size():
		var j := (i+1)%perimeter.size()
		var a := crown[i]
		var b := crown[j]
		var c := rim[i]
		var d := rim[j]
		var delta := d-c
		var outward := Vector3(delta.z,0.,-delta.x).normalized()
		triangle(s,point(center,y),a,b,top_normal,angle,tint,TOP)
		triangle(s,a,c,b,(b-a).cross(c-a).normalized(),angle,tint,EDGE)
		triangle(s,b,c,d,(d-b).cross(c-b).normalized(),angle,tint,EDGE)
		var low_c := Vector3(c.x,GROUT_TOP-.002,c.z)
		var low_d := Vector3(d.x,GROUT_TOP-.002,d.z)
		triangle(s,c,low_c,d,outward,angle,tint,JOINT)
		triangle(s,d,low_c,low_d,outward,angle,tint,JOINT)
