extends Node3D

const SLATE = preload("res://art/slate.webp")
const ETCHING = preload("res://art/etching.webp")
var shapes: Dictionary
var surfaces: Dictionary
var batches: Dictionary = {}

func _ready() -> void:
	var block = BoxMesh.new()
	var pier = CylinderMesh.new()
	pier.radial_segments = 8
	pier.rings = 0
	pier.height = 1.
	pier.top_radius = .49
	pier.bottom_radius = .5
	var bezel = TorusMesh.new()
	bezel.inner_radius = .943
	bezel.outer_radius = 1.
	bezel.rings = 96
	bezel.ring_segments = 8
	var pearl = SphereMesh.new()
	pearl.radial_segments = 28
	pearl.rings = 14
	shapes = {"block":block, "pier":pier, "ring":bezel, "pearl":pearl}
	surfaces = {
		"basalt":surface(Color("#61676c"), .06, .83, SLATE),
		"cornice":surface(Color("#91a3ae"), .17, .54, SLATE),
		"brass":surface(Color("#a08b69"), .69, .35, ETCHING),
		"tarnish":surface(Color("#647870"), .63, .49, ETCHING),
		"nacre":surface(Color("#aac1b9"), .19, .37, ETCHING),
	}
	surfaces.nacre.emission_enabled = true
	surfaces.nacre.emission = Color("#536d70")
	surfaces.nacre.emission_energy_multiplier = .13
	build_court()
	build_arcade()
	build_instrument(Vector3(3.1, 3.3, -7.7))
	build_waterworks()
	for key in batches:
		var batch: Dictionary = batches[key]
		var mesh = MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = shapes[batch.kind]
		mesh.instance_count = batch.poses.size()
		for i in batch.poses.size():
			mesh.set_instance_transform(i, batch.poses[i])
		var stonework = MultiMeshInstance3D.new()
		stonework.multimesh = mesh
		stonework.material_override = surfaces[batch.surface]
		add_child(stonework)
	batches.clear()

func surface(tint: Color, metal: float, rough: float, texture: Texture2D) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metal
	material.roughness = rough
	material.albedo_texture = texture
	if texture:
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * .71
	return material

func stone(kind: String, finish: String, where: Vector3, extent: Vector3, angles := Vector3.ZERO) -> void:
	var key := kind + "/" + finish
	if not batches.has(key):
		batches[key] = {"kind":kind, "surface":finish, "poses":[]}
	var pose := Transform3D(Basis.from_euler(angles).scaled_local(extent), where)
	batches[key].poses.append(pose)

func build_court() -> void:
	stone("block","basalt",Vector3(0,-.87,.55),Vector3(31.8,1.58,15.95))
	stone("block","cornice",Vector3(0,-.23,.55),Vector3(32.20,.32,16.28))
	var pavement = PlaneMesh.new()
	pavement.size = Vector2(32.06,16.14)
	var stone_floor = MeshInstance3D.new()
	stone_floor.name = "VaultPavement"
	stone_floor.mesh = pavement
	stone_floor.position.z = .55
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://code/glass_paving.gdshader")
	mat.set_shader_parameter("stone",preload("res://art/paving.webp"))
	mat.set_shader_parameter("relief",preload("res://art/paving_normal.png"))
	mat.set_shader_parameter("grain",SLATE)
	stone_floor.material_override = mat
	add_child(stone_floor)
	# Water stairs lie beyond the navigable ledge at either end of the hall.
	for side in [-1,1]:
		for i in 5:
			stone("block","basalt",Vector3(side*(16.1+.36*i),-.14-.22*i,1.3),Vector3(.80,.45,4.4))
			stone("block","cornice",Vector3(side*(16.26+.36*i),-.058-.22*i,1.3),Vector3(.14,.14,4.48))

func build_arcade() -> void:
	for i in range(-4,5):
		var x := i * 4.18
		var foot := Vector3(x,0.,-7.63)
		var height := 4.4 if i != -2 else 1.65
		stone("block","basalt",foot+Vector3.UP*.13,Vector3(1.38,.36,1.46))
		stone("pier","cornice",foot+Vector3.UP*.42,Vector3(1.16,.27,1.19))
		stone("pier","basalt",foot+Vector3.UP*(.55+height*.5),Vector3(.88,height,1.02))
		stone("pier","brass",foot+Vector3.UP*(height+.46),Vector3(1.03,.095,1.09))
		stone("block","cornice",foot+Vector3.UP*(height+.63),Vector3(1.23,.31,1.29))
		for side in [-1,1]:
			stone("pier","cornice",foot+Vector3(side*.43,height*.5+.58,.18),Vector3(.20,height,.22))
	for bay in range(-4,4):
		var center := Vector3((bay+.5)*4.18,4.18,-7.63)
		for n in 14:
			if (bay==-3 and n<7) or (bay==-2 and n>5):
				continue
			var a := PI*(n+.5)/14.
			var radial := Vector3(cos(a),sin(a),0.)
			stone("block","basalt",center+radial*1.98,Vector3(.50,.50,1.04),Vector3(0,0,a+PI*.5))
			stone("block","cornice",center+radial*1.74+Vector3.BACK*.43,Vector3(.40,.11,.21),Vector3(0,0,a+PI*.5))
	# Low bollards carry soundings where the floor meets the open channel.
	for x in [-13.,-8.,8.,13.]:
		for z in [-6.15,8.35]:
			stone("pier","basalt",Vector3(x,.23,z),Vector3(.72,.49,.72))
			stone("pier","brass",Vector3(x,.52,z),Vector3(.52,.12,.52))
			stone("pearl","nacre",Vector3(x,.63,z),Vector3(.29,.30,.29))

func build_instrument(center: Vector3) -> void:
	# Three surveying rings suspend a nacre plumb bob above the vault intake.
	stone("block","basalt",center+Vector3(0,-3.02,0),Vector3(5.5,.57,1.85))
	for side in [-1,1]:
		stone("pier","brass",center+Vector3(side*2.35,-1.47,0),Vector3(.29,2.95,.36))
		stone("pearl","brass",center+Vector3(side*2.35,0,0),Vector3(.38,.38,.38))
		stone("pier","tarnish",center+Vector3(side*1.52,0,0),Vector3(.083,1.66,.083),Vector3(0,0,PI*.5))
		stone("pier","brass",center+Vector3(side*2.22,0,0),Vector3(.44,.19,.44),Vector3(0,0,PI*.5))
	for angles in [Vector3(1.30,0.,-.19),Vector3(.67,-.30,.72),Vector3(1.16,.32,1.05)]:
		stone("ring","brass",center,Vector3.ONE*2.43,angles)
	stone("ring","tarnish",center,Vector3.ONE*1.43,Vector3(.94,.21,-.56))
	stone("pier","brass",center+Vector3.UP*1.17,Vector3(.047,2.54,.047))
	stone("pearl","nacre",center,Vector3(.68,.81,.68))
	stone("ring","brass",center,Vector3(.39,.30,.39),Vector3(.36,0,-.14))
	for side in [-1,1]:
		stone("pier","brass",center+Vector3.UP*.38*side,Vector3(.18,.13,.18))
		stone("ring","tarnish",center,Vector3(.52,.46,.52),Vector3(1.09,side*.6,side*.45))
	var plate := Basis.from_euler(Vector3(1.30,0.,-.19))
	for i in 40:
		var angle := TAU*i/40.
		var pos := plate*Vector3(cos(angle)*2.34,0.,sin(angle)*2.34)
		stone("pearl","nacre" if i%5==0 else "tarnish",center+pos,Vector3.ONE*(.115 if i%5==0 else .058))

func build_waterworks() -> void:
	# Tide vanes, shuttered intake grilles and a second arcade at water level.
	for i in range(-3,4):
		var x := i*4.18
		var z := -10.65
		stone("block","basalt",Vector3(x,.79,z),Vector3(3.96,2.1,1.10))
		stone("block","cornice",Vector3(x,1.89,z),Vector3(4.09,.16,1.16))
		stone("pier","basalt",Vector3(x+1.91,3.55,z),Vector3(.68,3.34,.71))
		stone("pier","brass",Vector3(x+1.91,5.25,z),Vector3(.79,.18,.82))
		for slat in 9:
			stone("block","tarnish",Vector3(x+(slat-4)*.36,.63,z+.62),Vector3(.075,1.63,.085))
		for row in 2:
			stone("block","brass",Vector3(x,.22+row*.89,z+.7),Vector3(3.45,.06,.10))
	for side in [-1,1]:
		for z in [-3.6,2.6,6.1]:
			var wall := Vector3(side*15.46,0.,z)
			stone("block","basalt",wall+Vector3.UP*.38,Vector3(1.47,.76,1.83))
			stone("block","cornice",wall+Vector3.UP*.81,Vector3(1.52,.13,1.9))
			stone("pier","basalt",wall+Vector3.UP*1.72,Vector3(.94,1.73,1.02))
			stone("ring","brass",wall+Vector3.UP*2.7,Vector3.ONE*.60,Vector3(1.18,side*.4,.26))
			for j in 3:
				stone("block","tarnish",wall+Vector3(0,1.02+j*.27,.49),Vector3(.36,.055,.10))
	var lantern := OmniLight3D.new()
	add_child(lantern)
	lantern.position = Vector3(3.4,2.2,-6.5)
	lantern.light_color = Color("#d7c2a1")
	lantern.light_energy = 1.16
	lantern.light_volumetric_fog_energy = .41
	lantern.omni_range = 5.8
