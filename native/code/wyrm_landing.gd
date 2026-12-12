extends Node3D

const SLATE = preload("res://art/slate.webp")
const ETCHING = preload("res://art/etching.webp")
# Clockwise in plan, with broken corners on the broad faces of the ashlar.
const EDGE := [Vector2(-.37,-.5),Vector2(.33,-.5),Vector2(.5,-.36),Vector2(.5,.38),
		Vector2(.37,.5),Vector2(-.39,.5),Vector2(-.5,.36),Vector2(-.5,-.34)]

var shapes: Dictionary
var finishes: Dictionary
var batches: Dictionary = {}

func _ready() -> void:
	# Joint2 is the polygon-clipped stone pavement. The bronze compass, lamps
	# and standards belong to separate meshes in the star court.
	var source: PackedScene = load("res://assets/stars.scn")
	var court := source.instantiate()
	var paving: MeshInstance3D = court.get_node("Joint0/Joint1/Joint2")
	paving.owner = null
	paving.get_parent().remove_child(paving)
	paving.name = "HarrowPavement"
	add_child(paving)
	court.free()

	shapes = {
		"ashlar":loft([Vector4(0.,-.5,.93,.91),Vector4(0.,-.40,1.,1.),
				Vector4(0.,.37,1.,1.),Vector4(-.004,.5,.95,.94)]),
		"stele":loft([Vector4(0.,-.5,.95,.98),Vector4(0.,-.42,1.,1.),
				Vector4(-.01,.14,.77,.71),Vector4(-.10,.32,.61,.49),Vector4(-.21,.5,.095,.15)]),
		"ice":loft([Vector4(0.,-.5,.81,.74),Vector4(-.04,-.30,1.,1.),
				Vector4(.05,.17,.74,.66),Vector4(.19,.46,.21,.23),Vector4(.22,.5,.045,.06)]),
	}
	finishes = {
		"gneiss":surface(Color("#535d69"),.07,.88,SLATE),
		"chisel":surface(Color("#788692"),.13,.69,SLATE),
		"iron":surface(Color("#485963"),.57,.54,ETCHING),
		"rime":surface(Color("#809dab"),.18,.43,SLATE),
		"lead":surface(Color("#434e59"),.28,.77,SLATE),
		"tidestone":surface(Color("#53645f"),.08,.56,SLATE),
	}
	staircase()
	parapets()
	threshold()
	tidal_foundations()
	for key in batches:
		var batch: Dictionary = batches[key]
		var stones := MultiMesh.new()
		stones.transform_format = MultiMesh.TRANSFORM_3D
		stones.mesh = shapes[batch.kind]
		stones.instance_count = batch.poses.size()
		for i in batch.poses.size(): stones.set_instance_transform(i,batch.poses[i])
		var piece := MultiMeshInstance3D.new()
		piece.multimesh = stones
		piece.material_override = finishes[batch.finish]
		add_child(piece)
	batches.clear()

func surface(tint: Color, metal: float, roughness: float, texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.metallic = metal
	material.roughness = roughness
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * .79
	return material

func triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for point in [a,b,c]:
		builder.set_normal(normal)
		builder.add_vertex(point)

func loft(tiers: Array) -> ArrayMesh:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for tier: Vector4 in tiers:
		var ring := PackedVector3Array()
		for corner: Vector2 in EDGE:
			ring.append(Vector3(tier.x + corner.x*tier.z,tier.y,corner.y*tier.w))
		if not previous.is_empty():
			for i in ring.size():
				var j := (i+1) % ring.size()
				triangle(builder,previous[i],previous[j],ring[j])
				triangle(builder,previous[i],ring[j],ring[i])
		previous = ring
	for i in range(1,previous.size()-1):
		triangle(builder,previous[0],previous[i],previous[i+1])
	return builder.commit()

func stone(kind: String, finish: String, at: Vector3, size: Vector3, angles := Vector3.ZERO) -> void:
	var key := kind + "/" + finish
	if not batches.has(key): batches[key] = {"kind":kind,"finish":finish,"poses":[]}
	batches[key].poses.append(Transform3D(Basis.from_euler(angles).scaled_local(size),at))

func staircase() -> void:
	# Stagger the joints of the broad treads. A low skew on the nosings carries
	# a worn silver edge through the steps when viewed from the combat camera.
	for row in 11:
		var height := .12 + .165*row
		var z := -6.03 - .54*row
		var left := -4.85
		for segment in 5:
			var right := -4.85 + (segment+1)*1.94
			if segment < 4: right += .33*sin(row*2.7+segment*2.11)
			var mid := (left+right)*.5
			var width := right-left
			stone("ashlar","gneiss",Vector3(mid,height*.5-.13,z),Vector3(width-.012,height+.26,.74))
			stone("ashlar","chisel",Vector3(mid,height-.034,z+.265),Vector3(width-.075,.073,.12))
			left = right
		for sign_value: float in [-1.,1.]:
			var side := Vector3(sign_value*5.03,height+.15,z)
			stone("ashlar","gneiss",side,Vector3(.66,.65,.73))
			stone("ashlar","chisel",side+Vector3.UP*.34,Vector3(.72,.12,.76))
			if row%3 == 0:
				stone("ashlar","rime",side+Vector3(sign_value*.18,.409,-.04),Vector3(.18,.041,.5))
	for side: float in [-1.,1.]:
		waystone(Vector3(side*5.12,0.,-5.73),side,1.)
		waystone(Vector3(side*5.12,1.42,-10.56),side,.78)

func waystone(foot: Vector3, side: float, scale3: float) -> void:
	var turn := Vector3(0.,PI if side > 0. else 0.,0.)
	stone("ashlar","gneiss",foot+Vector3.UP*.14,Vector3(1.43,.34,1.24)*scale3)
	stone("ashlar","chisel",foot+Vector3.UP*.34,Vector3(1.23,.17,1.1)*scale3)
	var root := foot + Vector3.UP*.39
	stone("stele","gneiss",root+Vector3.UP*1.10*scale3,Vector3(1.03,2.28,.82)*scale3,turn)
	stone("ashlar","iron",root+Vector3.UP*.30*scale3,Vector3(1.02,.16,.85)*scale3)
	# The splayed ice blades follow the stone rather than glowing like beacons.
	for shard in 3:
		var h := (1.42-.27*shard)*scale3
		var position3 := root+Vector3(side*(.34+.14*shard)*scale3,h*.51,-.14+.15*shard)
		stone("ice","rime",position3,Vector3(.21*scale3,h,.26*scale3),Vector3(.12*shard,side*.35*shard,-side*(.08+.11*shard)))
	for cut in 3:
		var base := root + Vector3(0.,(.59+.19*cut)*scale3,.396*scale3-.024*cut)
		for slope: float in [-1.,1.]:
			stone("ashlar","lead",base+Vector3(slope*.105*scale3,0.,0.),Vector3(.26,.047,.046)*scale3,Vector3(0.,0.,slope*.48))

func parapets() -> void:
	for side: float in [-1.,1.]:
		for i in 8:
			var x := 5.94 + i*1.24
			var z := -6.13 + .111*x
			var line := Vector3(side*x,0.,z)
			stone("ashlar","gneiss",line+Vector3.UP*.19,Vector3(1.32,.61,.77))
			stone("ashlar","chisel",line+Vector3.UP*.53,Vector3(1.30,.16,.82))
			if i in [2,6]:
				stone("stele","gneiss",line+Vector3.UP*1.12,Vector3(.61,1.23,.65))
				stone("ashlar","iron",line+Vector3.UP*.80,Vector3(.61,.10,.65))
		for z in [-2.9,-.6,1.7,4.0,6.3]:
			stone("ashlar","gneiss",Vector3(side*15.22,.04,z),Vector3(1.08,.54,2.35))
			stone("ashlar","chisel",Vector3(side*15.22,.35,z),Vector3(1.13,.13,2.35))

func threshold() -> void:
	# A broken transverse sill sits flush with the landward approach. Two
	# narrow iron cramps stitch each pair of headers across the old joint.
	for i in range(-7,8):
		var x := i*1.77
		var z := 4.82 + .047*sin(i*1.83)
		var skew := Vector3(0.,.019*sin(i*2.31),0.)
		stone("ashlar","gneiss",Vector3(x,-.049,z),Vector3(1.75,.14,.51),skew)
		if i % 2 == 0:
			for offset: float in [-.11,.11]:
				stone("ashlar","lead",Vector3(x+.88,.028,z+offset),Vector3(.41,.016,.045))

func tidal_foundations() -> void:
	# These are the clipped corners and the change of slope in the baked
	# pavement. Facing the exposed edges leaves its upper surface intact.
	var west := Vector3(-16.127,0.,7.608525)
	var nose := Vector3(-.072,0.,8.331)
	var east := Vector3(16.127,0.,7.602045)
	retaining_wall(Vector3(west.x,0.,-5.1204),west,2)
	retaining_wall(west,nose,3)
	retaining_wall(nose,east,3)
	retaining_wall(east,Vector3(east.x,0.,-5.10312),2)

func retaining_wall(start: Vector3, end: Vector3, piers: int) -> void:
	var along := start.direction_to(end)
	var out := Vector3(-along.z,0.,along.x)
	var rotation3 := Vector3(0.,atan2(-along.z,along.x),0.)
	var span := start.distance_to(end)
	# Courses grow heavier and project farther outward toward the water (-1.42 m).
	var top := -.034
	for row in 4:
		var height: float = [.19,.44,.50,.70][row]
		var width: float = [1.32,1.66,1.47,1.91][row]
		var projection: float = [.23,.13,.20,.32][row]
		var depth := .64 + .09*row
		var finish := "chisel" if row == 0 else "tidestone" if row >= 2 else "gneiss"
		var cursor := 0.
		var index := 0
		while cursor < span-.001:
			var length3 := width*(.55 if index==0 and row%2==1 else 1.)
			var next := minf(span,cursor+length3)
			if span-next < .40: next = span
			var mid := start+along*((cursor+next)*.5)+out*(projection-depth*.5)
			mid.y = top-height*.5
			stone("ashlar",finish,mid,Vector3(next-cursor+.048,height+.027,depth),rotation3)
			cursor = next
			index += 1
		top -= height
	for bay in piers:
		var shoulder := start+along*(span*(bay+.46)/piers)
		stone("ashlar","chisel",shoulder+out*.30+Vector3.DOWN*.20,Vector3(.83,.27,.68),rotation3)
		stone("ashlar","gneiss",shoulder+out*.32+Vector3.DOWN*.58,Vector3(.74,.57,.84),rotation3)
		stone("ashlar","tidestone",shoulder+out*.41+Vector3.DOWN*1.12,Vector3(.91,.57,1.03),rotation3)
		stone("ashlar","tidestone",shoulder+out*.49+Vector3.DOWN*1.61,Vector3(1.13,.49,1.19),rotation3)
