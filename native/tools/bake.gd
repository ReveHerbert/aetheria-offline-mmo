extends SceneTree

var input_path = ProjectSettings.globalize_path("res://../work/native-bake/")
var textures: Dictionary = {}

func _initialize() -> void:
	for name in ["slate","dragonseal","scales","membrane","etching","wool"]:
		textures[name] = load("res://art/%s.webp" % name)
	textures.paving=load("res://art/paving.webp")
	for name in ["paving","scales","dragonseal","membrane"]:
		textures[name+"_normal"]=load("res://art/%s_normal.png"%name)
	for filename in DirAccess.get_files_at(input_path):
		if filename.ends_with(".json"):
			var data = JSON.parse_string(FileAccess.get_file_as_string(input_path.path_join(filename)))
			bake(data)
	quit()

func floats(data: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(data).to_float32_array()

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func surface(m: Dictionary, region: int) -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = false
	material.albedo_color = Color(m.rgb[0],m.rgb[1],m.rgb[2])
	material.roughness = m.rough
	material.metallic = m.metal
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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

func build_mesh(data: Dictionary) -> ArrayMesh:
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
		a[Mesh.ARRAY_INDEX]=sections[key]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(mesh.get_surface_count()-1,surface(data,key))
	return mesh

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
	for m in data.meshes:meshes.append(build_mesh(m))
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
