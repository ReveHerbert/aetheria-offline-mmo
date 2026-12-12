extends "res://code/astral_regalia.gd"

const SLOTS := ["outfit","staff","mount"]
const STYLES := ["Original","Moonwake","Deep Current"]
const FABRIC = preload("res://code/wizard_regalia.gdshader")
const THREADS := [
	["Original vestments","Original staff","Original tack"],
	["Silver tidework on indigo silk","A crescent in hammered silver","Pearl cuffs and moonlit streamers"],
	["Sea-green brocade and old gold","Sea glass bound in bronze","Verdigris and woven kelp silk"],
]
static var mantles := {}

static func sanitize(value: Variant) -> Dictionary:
	var result := {}
	for slot in SLOTS:
		var style: Variant = value.get(slot) if value is Dictionary else null
		result[slot] = style if style is int and style>=0 and style<STYLES.size() else 0
	return result

# Dress a fresh instance. Party members and other clients of the source
# meshes keep their own materials, animation tracks and original regalia.
static func dress_wizard(figure: Node3D, id: int, choices: Dictionary) -> void:
	var style: int = choices.outfit
	if style > 0:
		var key := Vector2i(id,style)
		if not mantles.has(key):
			var tailor := new()
			mantles[key] = tailor._cut(id,style)
		figure.get_node(BODY).get_node("StarMantle").mesh = mantles[key]
		var dyes := {}
		for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			for i in part.mesh.get_surface_count():
				var source := part.get_active_material(i) as ShaderMaterial
				if source==null or source.shader!=FABRIC or source.get_shader_parameter("surface_kind")!=3:continue
				if not dyes.has(source):
					var dyed := source.duplicate() as ShaderMaterial
					dyed.set_shader_parameter("raiment",style)
					dyes[source]=dyed
				part.set_surface_override_material(i,dyes[source])
	preload("res://code/staff_styles.gd").apply(figure,choices.staff)

static func dress_mount(figure: Node3D, species: int, choices: Dictionary) -> void:
	_dress_animal(figure,species,choices)
	preload("res://code/tack_crest.gd").dress(figure,species,choices.mount)

static func _dress_animal(figure: Node3D, species: int, choices: Dictionary) -> void:
	if species>=5:
		preload("res://code/legend_mount.gd").dress(figure,species,choices.mount)
		return
	if species==0:
		preload("res://code/drowned_king.gd").saddle(figure,choices.mount)
		return
	if species==2:
		preload("res://code/obsidian_drake.gd").dress(figure,choices.mount)
		return
	if species==3:
		preload("res://code/glass_whale.gd").dress(figure,choices.mount)
		return
	if species==4:
		preload("res://code/undertow_hart.gd").dress(figure,choices.mount)
		return
	preload("res://code/mount_styles.gd").apply(figure,species,choices.mount)

func _cut(id: int, style: int) -> ArrayMesh:
	look=id
	cloth=Color("#234977") if style==1 else Color("#104342")
	gold=Color("#bdcedd") if style==1 else Color("#b09e72")
	stone=Color("#92cbff") if style==1 else Color("#49ceaf")
	finish=ShaderMaterial.new()
	finish.shader=preload("res://code/astral_regalia.gdshader")
	finish.set_shader_parameter("velvet",load("res://art/vestment_%d.webp"%(1 if style==1 else 4)))
	finish.set_shader_parameter("etching",preload("res://art/etching.webp"))
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mantle()
	# Silver lappets fan out like a shell, while the older bronze pattern
	# trails in two tapering rows down the back of the mantle.
	for side in [-1.,1.]:
		for i in 7:
			var a: float = side*(1.17+.265*i)
			var root := _shoulder(a,.71,.041)
			var foot := _shoulder(a,1.,.023)
			var fall: float = (.066+.062*cos(i*.92)) if style==1 else (.04+.031*i)
			foot.y-=fall
			var out := Vector3(sin(a),0,cos(a))
			var span := Vector3(cos(a),0,-sin(a))*(.044 if style==1 else .024)
			_leaf(root,foot,span,out*.031,gold)
			_leaf(root+out*.019,foot.lerp(root,.18)+out*.023,span*.58,out*.021,stone,true)
	surface.index()
	surface.generate_normals()
	surface.set_material(finish)
	return surface.commit()

