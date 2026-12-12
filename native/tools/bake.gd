extends SceneTree

var input_path = ProjectSettings.globalize_path("res://../work/native-bake/")
var textures: Dictionary = {}
var chitin_surfaces: Dictionary = {}
var velis_surfaces: Dictionary = {}
var wizard_surfaces: Dictionary = {}

func _initialize() -> void:
	for name in ["slate","dragonseal","scales","membrane","etching","wool"]:
		textures[name] = load("res://art/%s.webp" % name)
	textures.paving=load("res://art/paving.webp")
	for name in ["paving","scales","dragonseal","membrane"]:
		textures[name+"_normal"]=load("res://art/%s_normal.png"%name)
	var assets = PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			for asset in arg.trim_prefix("--only=").split(",",false):
				assets.append(asset+".json")
	if assets.is_empty():
		assets=DirAccess.get_files_at(input_path)
	for filename in assets:
		if not filename.ends_with(".json"):continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(input_path.path_join(filename)))
		if not data is Dictionary:
			push_error("Missing or unreadable bake source: "+filename)
			quit(1)
			return
		bake(data)
	quit()

func floats(data: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(data).to_float32_array()

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func surface(m: Dictionary, region: int, reef_warden: bool) -> Material:
	if str(m.role).begins_with("wizard_"):
		var key: String = "%s_%d_%d"%[m.role,region,int(m.get("vestment",-1)) if region==3 else -1]
		if not wizard_surfaces.has(key):
			if m.role=="wizard_visage":
				var face:=ShaderMaterial.new()
				face.shader=preload("res://code/wizard_visage.gdshader")
				face.set_shader_parameter("face_atlas",load("res://art/wizard_visages.webp"))
				wizard_surfaces[key]=face
			elif m.role in ["wizard_hair","wizard_wool"]:
				var headwork:=ShaderMaterial.new()
				headwork.shader=preload("res://code/wizard_headwork.gdshader")
				headwork.set_shader_parameter("kind",0 if m.role=="wizard_hair" else 1)
				headwork.set_shader_parameter("weave",textures.wool)
				wizard_surfaces[key]=headwork
			elif m.role=="wizard_regalia":
				var fabric:=ShaderMaterial.new()
				fabric.shader=preload("res://code/wizard_regalia.gdshader")
				fabric.set_shader_parameter("weave",textures.wool)
				if region==3:
					fabric.set_shader_parameter("brocade",load("res://art/vestment_%d.webp"%int(m.vestment)))
				fabric.set_shader_parameter("surface_kind",region)
				wizard_surfaces[key]=fabric
			else:
				var surface_mat:=StandardMaterial3D.new()
				surface_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				surface_mat.vertex_color_use_as_albedo=true
				surface_mat.roughness=m.rough
				surface_mat.metallic=m.metal
				surface_mat.metallic_specular=.22 if m.role=="wizard_skin" else .45
				wizard_surfaces[key]=surface_mat
		return wizard_surfaces[key]
	if str(m.role).begins_with("velis_"):
		return velis_surface(m.role)
	if m.role=="cast_bronze":
		var bronze=ShaderMaterial.new()
		bronze.shader=preload("res://code/cast_bronze.gdshader")
		return bronze
	if m.role=="crypt_paving":
		var stone=ShaderMaterial.new()
		stone.shader=preload("res://code/crypt_paving.gdshader")
		stone.set_shader_parameter("stone",textures.paving)
		stone.set_shader_parameter("relief",textures.paving_normal)
		stone.set_shader_parameter("grain",textures.slate)
		return stone
	var material = StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = false
	material.albedo_color = Color(m.rgb[0],m.rgb[1],m.rgb[2])
	material.roughness = m.rough
	material.metallic = m.metal
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# The Bell Diver's pigment is already linear RGB from Three.Color. Its shell,
	# soft joints, crusher and worn calcite need four different highlights.
	if (region>=5 and region<=8) or (reef_warden and region in [9,10]):
		var surface_key := region + 10 if reef_warden else region
		if not chitin_surfaces.has(surface_key):
			var tissue=region-5 if region<=8 else 0
			var hide=ShaderMaterial.new()
			hide.shader=preload("res://code/bell_chitin.gdshader")
			hide.set_shader_parameter("hide",load("res://art/bell_chitin.png"))
			hide.set_shader_parameter("pigment",[Vector3(1.12,1.36,1.39),Vector3(.74,.67,.56),Vector3(1.68,1.18,.92),Vector3(1.7,1.56,1.22)][tissue])
			hide.set_shader_parameter("rough",[.43,.68,.39,.61][tissue])
			hide.set_shader_parameter("deposit",.8 if region==8 else 0.0)
			if reef_warden:
				hide.set_shader_parameter("warden_tissue",region)
			chitin_surfaces[surface_key]=hide
		return chitin_surfaces[surface_key]
	var skin = ["scales","membrane","etching","wool",""][region] if region>=0 else ""
	if skin!="":
		material.albedo_texture=textures[skin]
		material.albedo_color=Color(1.9,1.9,1.9)
		material.uv1_scale=Vector3(.88,.88,1) if region==0 else Vector3(.66,.66,1)
		material.roughness=[.48,.67,.39,.91][region]
		material.metallic=.55 if region==2 else .06
		if region in [0,1]:
			material.normal_enabled=true;material.normal_texture=textures[skin+"_normal"];material.normal_scale=.63
	elif m.role=="seal":
		material.albedo_texture=textures.dragonseal
		material.normal_enabled=true;material.normal_texture=textures.dragonseal_normal;material.normal_scale=.72
		material.roughness=.59
	elif m.role=="floor":
		material.albedo_texture=textures.paving;material.uv1_scale=Vector3(.68,.68,1)
		material.albedo_color=Color(1.7,1.7,1.7)
		material.normal_enabled=true;material.normal_texture=textures.paving_normal;material.normal_scale=.79
		material.roughness=.59;material.metallic=.115
	elif m.role=="stone":
		material.albedo_texture=textures.slate
	elif m.role=="light":
		material.emission_enabled=true
		material.emission=material.albedo_color
		material.emission_energy_multiplier=1.1
	return material

func velis_surface(role: String) -> Material:
	if velis_surfaces.has(role):
		return velis_surfaces[role]
	if role == "velis_glass":
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://code/velis_glass.gdshader")
		glass.set_shader_parameter("membrane",load("res://art/velis_bell.png"))
		velis_surfaces[role] = glass
	elif role == "velis_scute":
		var plate := ShaderMaterial.new()
		plate.shader = preload("res://code/velis_scute.gdshader")
		plate.set_shader_parameter("mother_of_pearl",load("res://art/velis_nacre.webp"))
		velis_surfaces[role] = plate
	elif role in ["velis_mesoglea","velis_flesh","velis_frill"]:
		var organ := ShaderMaterial.new()
		organ.shader = preload("res://code/velis_tissue.gdshader")
		organ.set_shader_parameter("membrane",load("res://art/velis_bell.png"))
		organ.set_shader_parameter("tissue_kind",["velis_mesoglea","velis_flesh","velis_frill"].find(role))
		velis_surfaces[role] = organ
	elif role == "velis_iris":
		var lens := ShaderMaterial.new()
		lens.shader = preload("res://code/velis_iris.gdshader")
		velis_surfaces[role] = lens
	else:
		var tissue := StandardMaterial3D.new()
		tissue.vertex_color_use_as_albedo = true
		tissue.cull_mode = BaseMaterial3D.CULL_DISABLED
		tissue.roughness = 0.46 if role == "velis_nacre" else 0.32
		tissue.metallic = 0.25 if role == "velis_nacre" else 0.015
		tissue.metallic_specular = 0.21 if role == "velis_nacre" else 0.16
		velis_surfaces[role] = tissue
	return velis_surfaces[role]

func build_mesh(data: Dictionary, reef_warden: bool) -> ArrayMesh:
	var mesh=ArrayMesh.new()
	var a:Array=[]; a.resize(Mesh.ARRAY_MAX)
	var raw=floats(data.pos)
	var norms=floats(data.normal)
	var vs=PackedVector3Array();var ns=PackedVector3Array()
	var count=raw.size()/3
	vs.resize(count);ns.resize(count)
	for i in count:
		vs[i]=Vector3(raw[3*i],raw[3*i+1],raw[3*i+2])
		ns[i]=Vector3(norms[3*i],norms[3*i+1],norms[3*i+2])
	a[Mesh.ARRAY_VERTEX]=vs;a[Mesh.ARRAY_NORMAL]=ns
	var tangents=PackedFloat32Array();tangents.resize(count*4)
	for i in count:
		var axis=Vector3.RIGHT if absf(ns[i].x)<.93 else Vector3.FORWARD
		var tangent=(axis-ns[i]*ns[i].dot(axis)).normalized()
		tangents[i*4]=tangent.x;tangents[i*4+1]=tangent.y;tangents[i*4+2]=tangent.z;tangents[i*4+3]=1
	a[Mesh.ARRAY_TANGENT]=tangents
	if data.has("uv"):
		var uv=floats(data.uv);var coords=PackedVector2Array();coords.resize(count)
		for i in count: coords[i]=Vector2(uv[i*2],1.0-uv[i*2+1])
		a[Mesh.ARRAY_TEX_UV]=coords
	if data.has("color"):
		var rgb=floats(data.color);var colors=PackedColorArray();colors.resize(count)
		for i in count: colors[i]=Color(rgb[3*i],rgb[3*i+1],rgb[3*i+2])
		a[Mesh.ARRAY_COLOR]=colors
	var indices:PackedInt32Array
	if data.has("index"):indices=Marshalls.base64_to_raw(data.index).to_int32_array()
	else:
		indices.resize(count)
		for i in count:indices[i]=i
	var regions= floats(data.regions) if data.has("regions") else PackedFloat32Array()
	var sections={}
	for i in range(0,indices.size(),3):
		var region=int(regions[indices[i]*2]) if not regions.is_empty() else -1
		if not sections.has(region):sections[region]=PackedInt32Array()
		sections[region].append(indices[i+2]);sections[region].append(indices[i+1]);sections[region].append(indices[i])
	for key in sections:
		var section: PackedInt32Array = sections[key]
		if sections.size() > 1:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,compact_surface(a,section))
		else:
			a[Mesh.ARRAY_INDEX]=section
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(mesh.get_surface_count()-1,surface(data,key,reef_warden))
	return mesh

func compact_surface(source: Array, indices: PackedInt32Array) -> Array:
	# Each Godot surface owns its vertex buffer. Keep the source index as the
	# identity so split normals, UV seams and shared vertices survive remapping.
	var remap := PackedInt32Array()
	remap.resize(source[Mesh.ARRAY_VERTEX].size())
	remap.fill(-1)
	var originals := PackedInt32Array()
	var local_indices := PackedInt32Array()
	local_indices.resize(indices.size())
	for i in indices.size():
		var original := indices[i]
		if remap[original] == -1:
			remap[original] = originals.size()
			originals.append(original)
		local_indices[i] = remap[original]
	var result: Array = []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_INDEX] = local_indices
	for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var attribute = source[channel]
		if attribute == null: continue
		var compact = attribute.slice(0,0)
		compact.resize(originals.size())
		for i in originals.size():
			compact[i] = attribute[originals[i]]
		result[channel] = compact
	var source_tangents: PackedFloat32Array = source[Mesh.ARRAY_TANGENT]
	var tangents := PackedFloat32Array()
	tangents.resize(originals.size()*4)
	for i in originals.size():
		for component in 4:
			tangents[i*4+component] = source_tangents[originals[i]*4+component]
	result[Mesh.ARRAY_TANGENT] = tangents
	return result

func batch(mesh:ArrayMesh,n:Dictionary) -> MultiMeshInstance3D:
	var list=MultiMesh.new();list.transform_format=MultiMesh.TRANSFORM_3D
	list.use_colors=n.has("colors");list.mesh=mesh
	var transforms=floats(n.transforms);list.instance_count=transforms.size()/16
	var colors=floats(n.colors) if list.use_colors else PackedFloat32Array()
	for i in list.instance_count:
		var j=i*16
		var b=Basis(Vector3(transforms[j],transforms[j+1],transforms[j+2]),Vector3(transforms[j+4],transforms[j+5],transforms[j+6]),Vector3(transforms[j+8],transforms[j+9],transforms[j+10]))
		list.set_instance_transform(i,Transform3D(b,Vector3(transforms[j+12],transforms[j+13],transforms[j+14])))
		if list.use_colors:list.set_instance_color(i,Color(colors[i*3],colors[i*3+1],colors[i*3+2]))
	var buffer=PackedFloat32Array()
	for i in list.instance_count:
		var j=i*16
		buffer.append_array(PackedFloat32Array([transforms[j],transforms[j+4],transforms[j+8],transforms[j+12],
			transforms[j+1],transforms[j+5],transforms[j+9],transforms[j+13],
			transforms[j+2],transforms[j+6],transforms[j+10],transforms[j+14]]))
		if list.use_colors:buffer.append_array(PackedFloat32Array([colors[i*3],colors[i*3+1],colors[i*3+2],1.0]))
	var obj=MultiMeshInstance3D.new();obj.multimesh=list
	obj.set_meta("instance_buffer",buffer);obj.set_meta("instance_total",list.instance_count)
	return obj

func bake(data:Dictionary) -> void:
	var meshes=[];var nodes=[];var root_node=Node3D.new();root_node.name=data.name
	for m in data.meshes:meshes.append(build_mesh(m,data.name=="beastC"))
	for n in data.nodes:
		var obj:Node3D
		if n.has("transforms"):obj=batch(meshes[n.mesh],n)
		elif n.has("mesh"):
			var mi=MeshInstance3D.new();mi.mesh=meshes[n.mesh];obj=mi
		elif n.has("lamp"):
			var lamp=OmniLight3D.new();lamp.light_energy=n.lamp.energy*.24;lamp.omni_range=n.lamp.range
			lamp.light_color=Color(n.lamp.rgb[0],n.lamp.rgb[1],n.lamp.rgb[2]).linear_to_srgb();obj=lamp
		else:obj=Node3D.new()
		obj.name="Muzzle" if n.has("socket") else "Joint%d" % nodes.size()
		obj.position=vec(n.pos);obj.quaternion=Quaternion(n.rot[0],n.rot[1],n.rot[2],n.rot[3]);obj.scale=vec(n.size)
		var parent=root_node if n.parent<0 else nodes[int(n.parent)]
		parent.add_child(obj);obj.owner=root_node;nodes.append(obj)
	if not data.clips.is_empty():
		var player=AnimationPlayer.new();player.name="Animator";root_node.add_child(player);player.owner=root_node
		var library=AnimationLibrary.new()
		for key in data.clips:
			var clip=data.clips[key];var animation=Animation.new();animation.length=clip.seconds
			animation.loop_mode=Animation.LOOP_LINEAR if key in ["idle","walk"] else Animation.LOOP_NONE
			for track in clip.tracks:
				var target=root_node.get_path_to(nodes[int(track.id)])
				var ti=animation.add_track(Animation.TYPE_POSITION_3D);animation.track_set_path(ti,target)
				var ri=animation.add_track(Animation.TYPE_ROTATION_3D);animation.track_set_path(ri,target)
				var si=animation.add_track(Animation.TYPE_SCALE_3D);animation.track_set_path(si,target)
				for k in track["keys"].size():
					var v=track["keys"][k];var t=float(k)*clip.seconds/(track["keys"].size()-1)
					animation.position_track_insert_key(ti,t,Vector3(v[0],v[1],v[2]))
					animation.rotation_track_insert_key(ri,t,Quaternion(v[3],v[4],v[5],v[6]).normalized())
					animation.scale_track_insert_key(si,t,Vector3(v[7],v[8],v[9]))
			library.add_animation(key,animation)
		player.add_animation_library("",library)
	var packed=PackedScene.new();packed.pack(root_node)
	var err=ResourceSaver.save(packed,"res://assets/%s.scn" % data.name,ResourceSaver.FLAG_COMPRESS)
	assert(err==OK);root_node.free();print("Baked ",data.name)
