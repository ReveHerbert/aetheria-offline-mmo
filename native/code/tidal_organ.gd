extends Node3D

const VOICES := {"U":0, "K":1, "F":2, "X":3}
const BAY_CENTERS := [-6.55, -3.27, .01, 3.29]
const SHUTTERS := 5
const FULL_ORGAN := 4
# Keep the projecting lip and carved panel clear of the north walking edge.
const FRONT := Vector3(-1.63,0.,-6.64)

var meshes: Dictionary = {}
var finishes: Dictionary = {}
var batches: Dictionary = {}
var valves: Array[MultiMesh] = []
var active_bank := -1
var elapsed := 0.
var duration := 0.

func _ready() -> void:
	name = "TidalOrgan"
	var rod := CylinderMesh.new()
	rod.radial_segments = 20
	rod.rings = 0
	rod.height = 1.
	rod.top_radius = .5
	rod.bottom_radius = .5
	var toe := CylinderMesh.new()
	toe.radial_segments = 24
	toe.rings = 0
	toe.height = 1.
	toe.top_radius = .49
	toe.bottom_radius = .16
	meshes = {"ashlar":beveled_ashlar(), "rod":rod, "toe":toe, "pipe":flue_pipe()}
	finishes = {
		"basalt":metal(Color("#34434b"),.13,.77), "carving":metal(Color("#61717a"),.2,.66),
		"seam":metal(Color("#202d31"),.18,.81), "rim":metal(Color("#7f7768"),.37,.64),
		"oxide":metal(Color("#394e4c"),.29,.74), "salt":metal(Color("#81908d"),.18,.77),
	}
	var bronze := ShaderMaterial.new()
	bronze.shader = load("res://code/tidal_bronze.gdshader")
	var slate: Texture2D = load("res://art/slate.webp")
	bronze.set_shader_parameter("slate",slate)
	finishes["bronze"] = bronze
	var leaves: ShaderMaterial = bronze.duplicate()
	leaves.set_shader_parameter("surface_kind",2)
	finishes["shutter"] = leaves
	for variant in [["basalt",Color("#39464d")],["carving",Color("#626d6e")]]:
		var stone: ShaderMaterial = bronze.duplicate()
		stone.set_shader_parameter("surface_kind",1)
		stone.set_shader_parameter("stone_color",variant[1])
		finishes[variant[0]] = stone
	for bank in BAY_CENTERS.size():
		build_bank(bank)
	build_case()
	carved_apron()
	for key in batches:
		var batch: Dictionary = batches[key]
		install_batch(key, meshes[batch.shape], finishes[batch.finish], batch.poses, self)
	batches.clear()
	meshes.clear()
	finishes.clear()

static func metal(tint: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metallic
	material.roughness = roughness
	return material

static func install_batch(label: String, mesh: Mesh, finish: Material, poses: Array, parent: Node3D) -> MultiMesh:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = mesh
	group.instance_count = poses.size()
	for i in poses.size(): group.set_instance_transform(i, poses[i])
	var display := MultiMeshInstance3D.new()
	display.name = label
	display.multimesh = group
	display.material_override = finish
	parent.add_child(display)
	return group

func part(frame: Transform3D, shape: String, finish: String, at: Vector3, size: Vector3, roll := 0.) -> void:
	var basis := Basis(Vector3.BACK,roll).scaled_local(size)
	register(shape,finish,frame * Transform3D(basis,at))

func register(shape: String, finish: String, pose: Transform3D) -> void:
	var key := shape + "_" + finish
	if not batches.has(key): batches[key] = {"shape":shape, "finish":finish, "poses":[]}
	batches[key].poses.append(pose)

func beam(frame: Transform3D, finish: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
	var delta := b-a
	var axis := delta.normalized()
	var cross_axis := axis.cross(Vector3.BACK).normalized()
	var basis := Basis(cross_axis,axis,cross_axis.cross(axis))
	var size := Vector3(width,delta.length()+.018,depth)
	register("ashlar",finish,frame * Transform3D(basis.scaled_local(size),(a+b)*.5))

func build_bank(bank: int) -> void:
	var x: float = BAY_CENTERS[bank]
	# The instrument stands on the northern sill, behind the navigable paving.
	var frame := Transform3D(Basis.IDENTITY, Vector3(x,0.,FRONT.z))
	part(frame,"ashlar","oxide",Vector3(0,.83,-.06),Vector3(3.20,.95,.87))
	# The inner ranks climb into a single tall central tower. The outer ranks
	# descend toward the two smaller end towers.
	for j in 7:
		var note := j if bank<2 else 6-j
		var inner_rank := bank==1 or bank==2
		var tube_height := 1.53+.25*note if inner_rank else 2.46-.18*note
		var girth := .265+.016*note if inner_rank else .33-.012*note
		var px := (j-3)*.365
		var z := .045 + .065 * cos((j-3)*PI/6.)
		var foot := 3.56 if inner_rank else 1.83
		part(frame,"toe","bronze",Vector3(px,foot-.15,z),Vector3(girth*.96,.37,girth*.96))
		part(frame,"pipe","bronze",Vector3(px,foot,z),Vector3(girth,tube_height,girth))
		for band in [.055,.78,.985]:
			part(frame,"rod","rim",Vector3(px,foot+tube_height*band,z),Vector3(girth*1.055,.042,girth*1.055))
		# A recessed stopped cap and pull plug remain visible from the raised camera.
		part(frame,"rod","seam",Vector3(px,foot+tube_height-.037,z),Vector3(girth*.88,.035,girth*.88))
		part(frame,"rod","oxide",Vector3(px,foot+tube_height+.018,z),Vector3(girth*.25,.095,girth*.25))
		part(frame,"ashlar","salt",Vector3(px,foot+tube_height*.255,z+girth*.44),Vector3(girth*.56,.024,.044))
	# Salt-water erosion follows the masonry joints and the lower feet.
	for i in 6:
		var sx := -1.32+i*.49
		part(frame,"ashlar","salt",Vector3(sx,.255,.608),Vector3(.10+.04*(i%3),.028,.053),.07*(i%3-1))
	for side in [-1.,1.]:
		part(frame,"ashlar","rim",Vector3(side*1.36,.84,.48),Vector3(.082,.83,.11))
		for y in [.49,.85,1.20]:
			part(frame,"rod","rim",Vector3(side*1.37,y,.53),Vector3(.12,.068,.12))
	build_valve(frame,bank)

func build_case() -> void:
	var frame := Transform3D(Basis.IDENTITY,FRONT)
	# Individual coursed blocks support one continuous cornice and drip mould.
	for course in 2:
		for i in 12:
			var px := -6.17+i*1.12+.05*(course%2)
			part(frame,"ashlar","basalt",Vector3(px,-.53+.35*course,-.10),Vector3(1.11,.36,1.56))
	part(frame,"ashlar","carving",Vector3(0,.085,-.04),Vector3(13.45,.19,1.57))
	part(frame,"ashlar","basalt",Vector3(0,.245,-.04),Vector3(13.23,.20,1.38))
	part(frame,"ashlar","carving",Vector3(0,.35,.04),Vector3(13.26,.072,1.32))
	part(frame,"ashlar","basalt",Vector3(0,1.34,.005),Vector3(13.32,.19,1.16))
	part(frame,"ashlar","rim",Vector3(0,1.43,.04),Vector3(13.11,.045,1.11))
	part(frame,"ashlar","basalt",Vector3(0,2.25,-.145),Vector3(6.52,2.17,1.02))
	part(frame,"ashlar","carving",Vector3(0,3.37,-.01),Vector3(6.64,.18,1.18))
	part(frame,"ashlar","rim",Vector3(0,3.47,.05),Vector3(6.46,.046,1.04))
	# A deeper gallery gives the tubes a dark back and makes the open mouths
	# distinct. The outer bays share springers with the central lancet.
	for side in [-1.,1.]:
		part(frame,"ashlar","basalt",Vector3(side*4.92,1.92,-.43),Vector3(3.12,3.64,.28))
		part(frame,"ashlar","basalt",Vector3(side*1.55,3.70,-.47),Vector3(3.02,2.04,.35))
		pier(frame,side*6.58,3.05)
		pier(frame,side*3.28,3.95)
		arch(frame,side*4.93,1.66,3.03,4.62)
	arch(frame,0.,3.28,3.96,6.83)
	# Narrow frost-tipped finials terminate the springers and the central ridge.
	for spire in [[-6.58,3.36],[-3.28,4.30],[0.,6.86],[3.28,4.30],[6.58,3.36]]:
		var at := Vector3(spire[0],spire[1],-.37)
		part(frame,"ashlar","basalt",at,Vector3(.32,.68,.44))
		part(frame,"toe","carving",at+Vector3.UP*.43,Vector3(.29,.57,.29),PI)
		part(frame,"rod","salt",at+Vector3.UP*.74,Vector3(.057,.14,.057))

func pier(frame: Transform3D, x: float, height: float) -> void:
	part(frame,"ashlar","basalt",Vector3(x,height*.5,-.31),Vector3(.48,height,.80))
	# The clustered shafts carry three concentric orders of moulding.
	for shaft in 7:
		var angle := TAU*shaft/7.
		var at := Vector3(x+.197*sin(angle),height*.5,-.25+.263*cos(angle))
		part(frame,"rod","carving",at,Vector3(.135,height-.18,.135))
	for course in [[.15,.66,.23],[.35,.61,.12],[1.32,.56,.14],[height-.15,.64,.14],[height+.03,.75,.19]]:
		part(frame,"ashlar","carving",Vector3(x,course[0],-.25),Vector3(course[1],course[2],.87))

func arch(frame: Transform3D, center: float, span: float, spring: float, peak: float) -> void:
	for side in [-1.,1.]:
		var previous := Vector3(center+side*span,spring,-.36)
		for stone in 9:
			var t := (stone+1.)/9.
			var curve := .55*sin(t*PI*.5) + .45*t
			var point := Vector3(center+side*span*(1.-t),lerpf(spring,peak,curve),-.36)
			beam(frame,"basalt",previous,point,.35,.68)
			var outer := Vector3(side*.035,.11,.343)
			var inner := Vector3(-side*.04,-.10,.345)
			beam(frame,"carving",previous+outer,point+outer,.085,.12)
			beam(frame,"carving",previous+inner,point+inner,.065,.09)
			previous = point
	part(frame,"ashlar","carving",Vector3(center,peak-.015,-.36),Vector3(.30,.46,.74))

func carved_apron() -> void:
	# Three facets share one complete relief. The upper edge leans back so the
	# original carving reads in a raised camera without stretching its artwork.
	var cut := SurfaceTool.new()
	cut.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stops := [-3.12,-1.80,1.80,3.12]
	var frame := Transform3D(Basis.IDENTITY,FRONT)
	for i in 3:
		var left: float = stops[i]
		var right: float = stops[i+1]
		var bl := panel_point(left,-1.04)
		var br := panel_point(right,-1.04)
		var tl := panel_point(left,1.04)
		var tr := panel_point(right,1.04)
		var tangent := (br-bl).normalized()
		var normal := tangent.cross(tl-bl).normalized()
		for point in [bl,tl,tr,bl,tr,br]:
			cut.set_uv(Vector2((point.x+3.12)/6.24,(3.31-point.y)/2.08))
			cut.set_normal(normal)
			cut.set_tangent(Plane(tangent,-1.))
			cut.add_vertex(point)
		for edge in [[bl,br,-1.],[tl,tr,1.]]:
			var lip := Vector3(0,.058*edge[2],-.015)
			beam(frame,"carving",edge[0]+lip,edge[1]+lip,.15,.13)
			var fillet := lip+Vector3(0,.056*edge[2],.045)
			beam(frame,"rim",edge[0]+fillet,edge[1]+fillet,.033,.036)
	for sx in [-3.12,3.12]:
		var cheek := Vector3(signf(sx)*.061,0.,-.017)
		beam(frame,"carving",panel_point(sx,-1.09)+cheek,panel_point(sx,1.09)+cheek,.15,.17)
	cut.index()
	var relief := MeshInstance3D.new()
	relief.name = "CarvedFront"
	relief.mesh = cut.commit()
	relief.position = FRONT
	var face := StandardMaterial3D.new()
	face.albedo_texture = load("res://art/tidal_frieze.webp")
	face.normal_enabled = true
	face.normal_texture = load("res://art/tidal_frieze_normal.png")
	face.normal_scale = .57
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.metallic = .10
	face.roughness = .78
	face.metallic_specular = .28
	relief.material_override = face
	add_child(relief)

static func panel_point(x: float, dy: float) -> Vector3:
	return Vector3(x,2.27+dy,.747-.04*dy-.12*maxf(absf(x)-1.8,0.))

func build_valve(frame: Transform3D, bank: int) -> void:
	var hinge := Node3D.new()
	hinge.name = "WindChest%d" % (bank+1)
	hinge.transform = frame
	add_child(hinge)
	var poses := []
	for i in SHUTTERS: poses.append(slat_pose(i,.10))
	var group := install_batch("BronzeShutters",meshes.ashlar,finishes.shutter,poses,hinge)
	group.custom_aabb = AABB(Vector3(-1.35,.40,.42),Vector3(2.7,.90,.38))
	valves.append(group)

static func slat_pose(index: int, angle: float) -> Transform3D:
	var pivot := Vector3(0,.64+index*.15,.54)
	var rotation := Basis(Vector3.RIGHT,-angle)
	return Transform3D(rotation.scaled_local(Vector3(2.57,.164,.060)),pivot+rotation*Vector3(0,-.082,0))

func voice(code: String, seconds: float) -> void:
	silence()
	if seconds<=0. or (not VOICES.has(code) and code!="T"): return
	active_bank = FULL_ORGAN if code=="T" else VOICES[code]
	duration = seconds
	elapsed = 0.

func advance(dt: float) -> void:
	if active_bank<0: return
	elapsed += dt
	if elapsed >= duration:
		silence()
		return
	var opening := smoothstep(0.,.16,elapsed) * smoothstep(0.,.20,duration-elapsed)
	set_aperture(.10+1.12*opening)

func set_aperture(angle: float) -> void:
	for index in valves.size():
		if index != active_bank and active_bank != FULL_ORGAN: continue
		for i in SHUTTERS:
			valves[index].set_instance_transform(i,slat_pose(i,angle))

func silence() -> void:
	if active_bank>=0: set_aperture(.10)
	active_bank = -1

static func tube_point(i: int, y: float, inner := false) -> Vector3:
	var a := TAU*i/48.
	var radius := .427 if inner else .48+.02*cos(12.*a)
	return Vector3(sin(a)*radius,y,cos(a)*radius)

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var outward := (c-a).cross(b-a).normalized()
	for vertex in [a,b,c,a,c,d]:
		surface.set_normal(outward)
		surface.add_vertex(vertex)

static func beveled_ashlar() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := PackedVector2Array([Vector2(-.43,-.5),Vector2(.43,-.5),Vector2(.5,-.43),Vector2(.5,.43),
		Vector2(.43,.5),Vector2(-.43,.5),Vector2(-.5,.43),Vector2(-.5,-.43)])
	var rings := []
	for level in [[-.5,.91],[-.42,1.],[.42,1.],[.5,.91]]:
		var ring := PackedVector3Array()
		for corner in corners:
			ring.append(Vector3(corner.x*level[1],level[0],corner.y*level[1]))
		rings.append(ring)
	for i in corners.size():
		var j := (i+1)%corners.size()
		for tier in 3:
			quad(surface,rings[tier][i],rings[tier][j],rings[tier+1][j],rings[tier+1][i])
		for point in [Vector3.UP*.5,rings[3][i],rings[3][j]]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(point)
		for point in [Vector3.DOWN*.5,rings[0][j],rings[0][i]]:
			surface.set_normal(Vector3.DOWN)
			surface.add_vertex(point)
	surface.index()
	return surface.commit()

static func flue_pipe() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A real opening faces the player. A recessed inner wall stays dark behind
	# the lip, and the twelve flutes catch separate highlights along the rank.
	for i in 48:
		var j := i+1
		for section in [[0.,.115],[.115,.255],[.255,1.]]:
			if section[0]==.115 and (i < 5 or i >= 43): continue
			quad(surface,tube_point(i,section[0]),tube_point(i,section[1]),tube_point(j,section[1]),tube_point(j,section[0]))
		quad(surface,tube_point(j,.105,true),tube_point(j,1.,true),tube_point(i,1.,true),tube_point(i,.105,true))
		quad(surface,tube_point(i,1.),tube_point(i,1.,true),tube_point(j,1.,true),tube_point(j,1.))
		if i<5 or i>=43:
			quad(surface,tube_point(j,.115),tube_point(j,.115,true),tube_point(i,.115,true),tube_point(i,.115))
			quad(surface,tube_point(i,.255),tube_point(i,.255,true),tube_point(j,.255,true),tube_point(j,.255))
	surface.index()
	return surface.commit()
