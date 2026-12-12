extends RefCounted

# Override only the material slots of a newly instanced mount or named
# creature. Fields, portraits and echoes may share the same packed mesh.
const SKIN = preload("res://code/deep_skin.gdshader")
const TYPES := {"mount1":1, "beastS":2, "beastD":3, "beastW":4, "beastJ":5, "vaelora":6}
static var library := {}

static func fit(figure: Node3D, asset: String, site: int = -1) -> void:
	if asset=="vaelora":
		preload("res://code/vaelora_storm.gd").new().fit(figure)
		return
	if not TYPES.has(asset):return
	var species:int = TYPES[asset]
	for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if not part.visible or not part.mesh or part.material_override:continue
		for i in part.mesh.get_surface_count():
			var source:=part.get_active_material(i) as StandardMaterial3D
			if not source or not source.albedo_texture or source.emission_enabled:continue
			var skin:=source.albedo_texture.resource_path.get_file()
			if skin not in ["scales.webp","membrane.webp"]:continue
			# The manta has a single stitched chart per fin, baked as hide.
			var fin:=skin=="membrane.webp" or (species==1 and part.mesh.get_aabb().size.x>1.5)
			var key:=Vector3i(species,int(fin),int(site==14))
			if not library.has(key):
				var art:=ShaderMaterial.new()
				art.shader=SKIN
				art.set_shader_parameter("species",species)
				art.set_shader_parameter("sail",fin)
				art.set_shader_parameter("lunar",site==14)
				art.set_shader_parameter("hide",source.albedo_texture)
				art.set_shader_parameter("fibers",preload("res://art/membrane.webp"))
				art.set_shader_parameter("graving",preload("res://art/etching.webp"))
				art.set_shader_parameter("chart",Vector2(source.uv1_scale.x,source.uv1_scale.y))
				library[key]=art
			part.set_surface_override_material(i,library[key])
