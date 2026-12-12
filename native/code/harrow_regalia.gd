extends RefCounted

const FINISH = preload("res://code/watchfire_finish.gdshader")
const THROAT_AXIS := Vector3(0., .80, .60)
const THROAT_FRONT := Vector3(0., -.60, .80)
const HORN_ROOT := Vector3(.185, 1.868, 1.16)
const HORN_ELBOW := Vector3(.405, 2.079, .75)
const HORN_TIP := Vector3(.463, 2.287, .459)
static var armor: ArrayMesh

static func fit(boss: Dictionary) -> void:
	# beastD's eyes, horns and fixed jaw are baked on the breathing torso.
	# The wings and legs have their own tracks below this joint.
	var body: Node3D = boss.figure.get_node("Joint0/Joint1")
	if armor == null:
		armor = forge()
	var piece := MeshInstance3D.new()
	piece.name = "HarrowRegalia"
	piece.mesh = armor
	body.add_child(piece)
	boss.pick_meshes.append(piece)
	var bounds: AABB = piece.global_transform * piece.get_aabb()
	boss.plate_height = maxf(boss.plate_height,bounds.end.y-boss.node.global_position.y)

static func forge() -> ArrayMesh:
	var bronze := surface(Color("#726657"), .64, .54)
	var edge := surface(Color("#b19d7f"), .70, .41)
	var bone := keratin_surface()
	var scale := surface(Color("#4b4842"), .56, .64)
	# Four articulated-looking lames climb the ventral curve. Interrupting
	# each forged edge at the seams leaves the old scales between plates.
	var stations := [
		[Vector3(0,1.175,.664), .433, .425],
		[Vector3(0,1.286,.759), .365, .350],
		[Vector3(0,1.398,.836), .312, .308],
		[Vector3(0,1.499,.913), .286, .282],
	]
	for row in stations.size():
		var station: Array = stations[row]
		for panel in range(-2,3):
			for facet in 8:
				var a := float(panel)*1.01 + lerpf(-.492,.492,facet/8.)
				var b := float(panel)*1.01 + lerpf(-.492,.492,(facet+1)/8.)
				var last_p := Vector3.ZERO
				var last_q := Vector3.ZERO
				for level in 4:
					var p := plate_point(station,a,facet/8.,level)
					var q := plate_point(station,b,(facet+1)/8.,level)
					if level > 0:
						var batch := edge if level == 1 else bronze if level == 2 else scale
						var outward := Vector3.RIGHT*sin((a+b)*.5) + THROAT_FRONT*cos((a+b)*.5)
						quad(batch,last_p,last_q,q,p,outward)
					last_p = p
					last_q = q
			# Several off-axis burn gouges interrupt the bronze without an emissive glow.
			if (row + panel + 4) % 3 != 0:
				var bearing := float(panel)*1.01 + .16
				var outward := Vector3.RIGHT*sin(bearing) + THROAT_FRONT*cos(bearing)
				var cut := plate_point(station,bearing,.66,2) + outward*.003
				var tangent := Vector3.RIGHT*cos(bearing) - THROAT_FRONT*sin(bearing)
				triangle(scale,cut-tangent*.053-THROAT_AXIS*.028,cut+tangent*.026+THROAT_AXIS*.014,
						cut+tangent*.052+THROAT_AXIS*.012,outward)

	for side in [-1.,1.]:
		var mirror := Vector3(side,1,1)
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		# Short, uneven growth terraces sit just above the original horn.
		for ring in 15:
			var t := ring / 14.
			var bow := Vector3(.009,.011,-.008)*sin(t*PI)
			path.append((HORN_ROOT.lerp(HORN_ELBOW,t)+bow)*mirror)
			radii.append(lerpf(.139,.086,t) + (.0042 if ring in [1,4,8] else 0.))
		var reach := 1. if side < 0. else .70
		for ring in range(1,9):
			var t := ring/8.*reach
			path.append((HORN_ELBOW.lerp(HORN_TIP,t)+Vector3(.013,.009,.003)*sin(PI*t))*mirror)
			radii.append(lerpf(.086,.045,t))
		if side < 0.:
			# The projection turns out, then curls back toward the brow.
			for ring in range(1,13):
				var t := ring/12.
				var tip := HORN_TIP.bezier_interpolate(Vector3(.488,2.38,.323),
						Vector3(.689,2.52,.218),Vector3(.595,2.62,.313),t)
				path.append(tip*mirror)
				radii.append(lerpf(.045,.002,pow(t,1.3)))
		horn_sleeve(path,radii,side,bone)

	var mesh := ArrayMesh.new()
	for batch in [bronze,edge,bone,scale]:
		batch.commit(mesh)
	return mesh

static func plate_point(station: Array, angle: float, across: float, level: int) -> Vector3:
	var cusp := 1. - absf(2.*across-1.)
	var height: float = [-.096-.042*cusp,-.085-.04*cusp,.030,.057][level]
	var lip: float = [.023,.033,.014,-.008][level]
	return station[0] + Vector3.RIGHT*(sin(angle)*(station[1]+lip)) + THROAT_FRONT*(cos(angle)*(station[2]+lip)) + THROAT_AXIS*height

static func keratin_surface() -> SurfaceTool:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .86
	material.metallic_specular = .14
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	return batch

static func horn_sleeve(path: PackedVector3Array, radii: PackedFloat32Array, side: float, bone: SurfaceTool) -> void:
	var previous := PackedVector3Array()
	var sides := 18
	for i in path.size():
		var t := i/float(path.size()-1)
		var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var lateral := Vector3.RIGHT.slide(tangent).normalized()
		var vertical := tangent.cross(lateral)
		var ring := PackedVector3Array()
		for j in sides:
			var angle := TAU*j/sides + side*.24*sin(t*2.7)
			var radial := lateral*cos(angle) + vertical*sin(angle)*.86
			var nick := .017*cos(j*2.7) if side > 0. and i == path.size()-1 else 0.
			var flute := 1. + .055*cos(5*angle+.32*t) + .046*cos(3*angle-.70*t)
			ring.append(path[i] + radial*radii[i]*flute + tangent*nick)
		if i > 0:
			for j in sides:
				var k := (j+1)%sides
				var pigment := Color("#40372e").lerp(Color("#685f52"),smoothstep(.05,.67,t))
				pigment = pigment.lerp(Color("#4b4842"),smoothstep(.66,1.,t))
				pigment = pigment.darkened(.13 + .10*cos(j*2.32+.34*t) + .018*cos(i*1.41))
				# One worn ridge on each horn catches light along a short oblique edge.
				if j == (4 if side < 0. else 12):
					var wear := smoothstep(.34,.55,t)*(1.-smoothstep(.70,.93,t))
					pigment = pigment.lerp(Color("#928c76"),wear*.78)
				bone.set_color(pigment)
				quad(bone,previous[j],previous[k],ring[k],ring[j],(ring[j]+ring[k])*.5-path[i])
				if i == path.size()-1:
					bone.set_color(Color("#463e33"))
					triangle(bone,ring[j],ring[k],path[i],tangent)
		previous = ring

static func surface(tint: Color, metal: float, finish: float) -> SurfaceTool:
	var material := ShaderMaterial.new()
	material.shader = FINISH
	material.set_shader_parameter("tint",tint)
	material.set_shader_parameter("metal",metal)
	material.set_shader_parameter("finish",finish)
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(material)
	return batch

static func quad(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	triangle(batch,a,b,c,outward)
	triangle(batch,a,c,d,outward)

static func triangle(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var points := [a,b,c]
	if normal.dot(outward) < 0.:
		normal = -normal
		points = [a,c,b]
	for point in points:
		batch.set_normal(normal)
		batch.add_vertex(point)
